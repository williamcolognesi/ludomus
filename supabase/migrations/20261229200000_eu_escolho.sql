-- US-J10, US-D02 · Eu escolho (1 de 3) e Eu escolho a ordem
--
-- salvar_missao       ganhou p_opcoes: 3 opções fazem a missão "Eu escolho"; nulo mantém; vazio volta a ser comum.
--                     As opções dividem habilidade, dificuldade, moedas e confirmação. Conta como 1 missão.
-- escolher_opcao      o jogador escolhe a opção do dia; dá para trocar até fazer
-- concluir_missao     pede a escolha antes
-- pedir_ajuda         um pedido aberto por opção; ao trocar de opção, o da outra continua com o Guardião
-- salvar_ordem_livre  o Guardião diz quem pode mudar a ordem de um período
-- mudar_ordem         o jogador arruma as missões do período, só para hoje, até fazer a primeira
-- meu_dia             "opcoes" e "escolha" em cada missão, "pode_ordenar" com os períodos, e a ordem do jogador
--
-- Erros: opcoes_invalidas, escolha_obrigatoria, escolha_invalida, ordem_nao_liberada, periodo_comecou, ordem_invalida, e os
--        de salvar_missao e concluir_missao.

create function public._opcoes_validas(p_opcoes text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_opcoes is not null and (cardinality(p_opcoes) = 0 or (
    cardinality(p_opcoes) = 3
    and not exists (select 1 from unnest(p_opcoes) o where o is null or char_length(trim(o)) not between 3 and 60)
    and (select count(distinct lower(trim(o))) from unnest(p_opcoes) o) = 3));
$$;
revoke execute on function public._opcoes_validas(text[]) from public, anon, authenticated;
grant execute on function public._opcoes_validas(text[]) to service_role;

alter table public.missoes add column opcoes text[] not null default '{}' check (public._opcoes_validas(opcoes));
comment on column public.missoes.opcoes is 'Eu escolho: as 3 opções. Vazio na missão comum.';
alter table public.missoes_dia add column escolha smallint check (escolha between 1 and 3);
comment on column public.missoes_dia.escolha is 'Eu escolho: a opção do dia. O título da ocorrência passa a ser o dela.';

-- O pedido de ajuda vale para a opção em que foi feito: um aberto por opção.
alter table public.pedidos_ajuda add column escolha smallint not null default 0 check (escolha between 0 and 3);
comment on column public.pedidos_ajuda.escolha is 'Eu escolho: a opção em que pediu ajuda. 0 na missão comum.';
drop index public.pedidos_ajuda_um_aberto_idx;
create unique index pedidos_ajuda_um_aberto_idx on public.pedidos_ajuda (ocorrencia_id, escolha) where respondido_em is null;

-- Quem pode mudar a ordem, por período.
create table public.ordem_livre (
  jogador_id uuid not null,
  periodo    public.periodo_dia not null,
  guilda_id  uuid not null,
  criado_em  timestamptz not null default now(),
  primary key (jogador_id, periodo),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index ordem_livre_guilda_idx on public.ordem_livre (guilda_id);
comment on table public.ordem_livre is 'Eu escolho a ordem: períodos em que o jogador pode arrumar as próprias missões.';

-- Uma linha por período: a de ontem é trocada pela de hoje.
create table public.ordem_do_dia (
  jogador_id  uuid not null,
  periodo     public.periodo_dia not null,
  guilda_id   uuid not null,
  data        date not null,
  ocorrencias uuid[] not null,
  primary key (jogador_id, periodo),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index ordem_do_dia_guilda_idx on public.ordem_do_dia (guilda_id);
comment on table public.ordem_do_dia is 'A ordem que o jogador escolheu. Vale só na data; missão que entra depois vai para o fim.';

revoke all on public.ordem_livre, public.ordem_do_dia from anon, authenticated;
grant select on public.ordem_livre, public.ordem_do_dia to authenticated;
grant select, insert, update, delete on public.ordem_livre, public.ordem_do_dia to service_role;
alter table public.ordem_livre enable row level security;
alter table public.ordem_do_dia enable row level security;
create policy ordem_livre_select on public.ordem_livre for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = (select public.meu_jogador_id()));
create policy ordem_do_dia_select on public.ordem_do_dia for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = (select public.meu_jogador_id()));

-- ---------------------------------------------------------------------------
-- Guardião
-- ---------------------------------------------------------------------------
drop function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean);
create function public.salvar_missao(
  p_guilda_id   uuid,
  p_titulo      text,
  p_icone       text,
  p_jogadores   uuid[],
  p_periodo     public.periodo_dia,
  p_repeticao   public.repeticao_missao,
  p_confirmacao public.confirmacao_missao default 'na_hora',
  p_habilidade  text default 'cuidado',
  p_dificuldade public.dificuldade_missao default 'facil',
  p_moedas      int default 5,
  p_horario     time default null,
  p_dias_semana smallint[] default null,
  p_data_unica  date default null,
  p_etapas      text[] default '{}',
  p_minutos     int default null,
  p_missao_id   uuid default null,
  p_so_neste_dia boolean default false,
  p_pedido      text default null,
  p_autonomia   boolean default null,
  p_opcoes      text[] default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid       uuid := public._exigir_guardiao_logado();
  v_id        uuid := p_missao_id;
  v_etapas    text[];
  v_dias      smallint[];
  v_data      date;
  v_jogadores uuid[];
  v_so_dia    boolean := coalesce(p_so_neste_dia, false);
  v_antes     public.missoes;
  -- Sem prova, não há o que pedir.
  v_pedido    text := case when p_confirmacao in ('foto', 'audio', 'frase') then nullif(trim(p_pedido), '') end;
  v_conferir  uuid[];
  v_autonomia boolean;
  v_ganhou    uuid[];
  v_opcoes    text[];
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  if v_id is not null then
    select * into v_antes from public.missoes
     where id = v_id and guilda_id = p_guilda_id and removida_em is null
       for update;
    if not found then
      perform public._erro('missao_nao_encontrada', 'Essa missão não existe mais.');
    end if;
    if public._uma_vez_concluida(v_id) then
      perform public._erro('missao_concluida', 'Essa missão já foi feita. Use "Usar de novo" para criar outra.');
    end if;
  end if;

  -- Eu escolho (1 de 3). Nulo mantém como estava; vazio volta a ser uma missão comum.
  v_opcoes := case when p_opcoes is null then coalesce(v_antes.opcoes, '{}')
                   else array(select coalesce(public._limpar_texto(x), '') from unnest(p_opcoes) with ordinality t(x, n) order by n) end;
  if v_opcoes <> '{}' then
    if not public._opcoes_validas(v_opcoes) then
      perform public._erro('opcoes_invalidas', 'Escreva 3 opções diferentes, de 3 a 60 letras cada.');
    end if;
    p_titulo := 'Eu escolho';
    p_icone := 'choice';
    p_etapas := '{}';
  end if;

  if p_titulo is null or char_length(trim(p_titulo)) not between 1 and 60 then
    perform public._erro('titulo_invalido', 'Dê um nome de até 60 letras para a missão.');
  end if;
  if p_icone is null or char_length(trim(p_icone)) not between 1 and 30 then
    perform public._erro('icone_invalido', 'Escolha um ícone para a missão.');
  end if;
  if p_habilidade is null or not exists (select 1 from public.habilidades where codigo = p_habilidade) then
    perform public._erro('habilidade_invalida', 'Escolha uma das habilidades.');
  end if;
  if p_periodo is null then
    perform public._erro('periodo_invalido', 'Escolha manhã, tarde ou noite.');
  end if;
  if p_moedas is null or p_moedas not between 0 and 1000 then
    perform public._erro('moedas_invalidas', 'As moedas vão de 0 a 1000.');
  end if;
  if p_minutos is not null and p_minutos not between 1 and 240 then
    perform public._erro('minutos_invalidos', 'O tempo estimado vai de 1 a 240 minutos.');
  end if;

  if char_length(v_pedido) > 80 then
    perform public._erro('pedido_invalido', 'O pedido para o jogador pode ter até 80 letras.');
  end if;

  if p_repeticao is null then
    perform public._erro('repeticao_invalida', 'Escolha quando a missão se repete.');
  elsif p_repeticao = 'dias_semana' then
    if p_dias_semana is null or cardinality(p_dias_semana) = 0
       or not (p_dias_semana <@ array[0, 1, 2, 3, 4, 5, 6]::smallint[]) then
      perform public._erro('repeticao_invalida', 'Escolha pelo menos um dia da semana.');
    end if;
    v_dias := (select array_agg(distinct d order by d) from unnest(p_dias_semana) d);
  elsif p_repeticao = 'uma_vez' then
    -- Data que já passou, só ao editar a missão sem prazo que ficou de antes, mantendo a data dela.
    if p_data_unica is null
       or (p_data_unica < public.hoje_sp()
           and not (coalesce(v_antes.data_unica = p_data_unica and not v_antes.so_neste_dia, false)
                    and not v_so_dia)) then
      perform public._erro('repeticao_invalida', 'Escolha uma data de hoje em diante.');
    end if;
    if p_data_unica > (public.hoje_sp() + interval '3 months')::date then
      perform public._erro('repeticao_invalida', 'Escolha uma data até 3 meses à frente.');
    end if;
    v_data := p_data_unica;
  end if;

  if v_so_dia and p_repeticao <> 'uma_vez' then
    perform public._erro('repeticao_invalida', '"Vale só neste dia" é só para missão de uma vez só.');
  end if;

  -- Sem dizer nada, fica como estava. Autonomia é de missão que vira hábito: a de uma vez só não tem.
  if p_autonomia and (p_repeticao = 'uma_vez' or v_opcoes <> '{}') then
    perform public._erro('autonomia_invalida', case when p_repeticao = 'uma_vez' then 'Autonomia é para missão que se repete.'
                                                    else 'Autonomia não vale para "Eu escolho".' end);
  end if;
  v_autonomia := p_repeticao <> 'uma_vez' and v_opcoes = '{}' and coalesce(p_autonomia, exists (
    select 1 from public.missoes_jogadores where missao_id = v_id and autonomia_desde is not null));

  v_etapas := (select coalesce(array_agg(trim(e) order by ord), '{}')
               from unnest(coalesce(p_etapas, '{}')) with ordinality as t(e, ord));
  if cardinality(coalesce(p_etapas, '{}')) > 6
     or exists (select 1 from unnest(coalesce(p_etapas, '{}')) e where e is null)
     or not public._etapas_validas(v_etapas) then
    perform public._erro('etapas_invalidas', 'Use até 6 etapas, cada uma com até 80 letras.');
  end if;

  v_jogadores := (select array_agg(distinct j) from unnest(p_jogadores) j where j is not null);
  if v_jogadores is null
     or (select count(*) from public.jogadores
          where id = any (v_jogadores) and guilda_id = p_guilda_id) <> cardinality(v_jogadores) then
    perform public._erro('jogadores_invalidos', 'Escolha jogadores desta guilda.');
  end if;

  -- Quem estava na missão e quem entra: o total de hoje pode mudar para os dois.
  v_conferir := v_jogadores || array(select jogador_id from public.missoes_jogadores where missao_id = v_id);

  if v_id is null then
    insert into public.missoes (guilda_id, titulo, icone, habilidade, dificuldade, moedas, confirmacao, periodo,
                                horario, repeticao, dias_semana, data_unica, so_neste_dia, etapas, minutos, pedido, opcoes, criado_por)
    values (p_guilda_id, trim(p_titulo), trim(p_icone), p_habilidade, p_dificuldade, p_moedas, p_confirmacao,
            p_periodo, p_horario, p_repeticao, v_dias, v_data, v_so_dia, v_etapas, p_minutos, v_pedido, v_opcoes, v_uid)
    returning id into v_id;
  else
    update public.missoes
       set titulo = trim(p_titulo), icone = trim(p_icone), habilidade = p_habilidade, dificuldade = p_dificuldade,
           moedas = p_moedas, confirmacao = p_confirmacao, periodo = p_periodo, horario = p_horario,
           repeticao = p_repeticao, dias_semana = v_dias, data_unica = v_data,
           so_neste_dia = v_so_dia, etapas = v_etapas,
           minutos = p_minutos, pedido = v_pedido, opcoes = v_opcoes, atualizado_por = v_uid, atualizado_em = now()
     where id = v_id;

    -- Daqui para frente: só as pendentes que ainda valem são refeitas (de todos os jogadores, inclusive quem saiu).
    -- A sem prazo que ficou de antes também, para nunca ficarem duas iguais.
    delete from public.missoes_dia o
     where o.missao_id = v_id and o.status = 'pendente' and not public._encerrada(o, public.hoje_sp());
    delete from public.missoes_jogadores where missao_id = v_id and jogador_id <> all (v_jogadores);
  end if;

  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select v_id, j, p_guilda_id from unnest(v_jogadores) j
  on conflict (missao_id, jogador_id) do nothing;

  if v_autonomia then
    -- Quem já tinha o selo mantém a data em que ganhou.
    with n as (
      update public.missoes_jogadores set autonomia_desde = public.hoje_sp()
       where missao_id = v_id and autonomia_desde is null returning jogador_id
    ) select array_agg(jogador_id order by jogador_id) into v_ganhou from n;
    perform public._criar_novidade(j, 'missao_sozinho',
              'Novo selo “Já sei fazer sozinho”: ' || trim(p_titulo) || '. Ela continua no seu dia e dá XP.', v_id)
       from unnest(v_ganhou) j;
  else
    update public.missoes_jogadores set autonomia_desde = null
     where missao_id = v_id and autonomia_desde is not null;
  end if;

  if p_repeticao = 'uma_vez' then
    -- Nasce já na data escolhida, mesmo em outra semana, sem esperar a rotina de domingo.
    perform public.gerar_ocorrencias(v_id, v_data, v_data, true);
  else
    perform public.gerar_ocorrencias(v_id, public.hoje_sp(), public._fim_janela());
  end if;

  perform public._conferir_estrela(j, public.hoje_sp()) from (select distinct unnest(v_conferir) as j order by j) x;
  perform public._conferir_chefe(j, public.inicio_semana(public.hoje_sp()))
     from (select distinct unnest(v_conferir) as j order by j) x;
  return v_id;
end;
$$;
revoke execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean, text[]) from public, anon;
grant execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean, text[]) to authenticated;

-- A lista inteira do período: quem não está nela deixa de poder. Vazia, desliga para todos.
create function public.salvar_ordem_livre(p_guilda_id uuid, p_periodo public.periodo_dia, p_jogadores uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_quem uuid[] := array(select distinct j from unnest(p_jogadores) j where j is not null);
begin
  perform public._exigir_guardiao_logado();
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if p_periodo is null then
    perform public._erro('periodo_invalido', 'Escolha manhã, tarde ou noite.');
  end if;
  if (select count(*) from public.jogadores where id = any (v_quem) and guilda_id = p_guilda_id) <> cardinality(v_quem) then
    perform public._erro('jogadores_invalidos', 'Escolha jogadores desta guilda.');
  end if;
  delete from public.ordem_livre where guilda_id = p_guilda_id and periodo = p_periodo and jogador_id <> all (v_quem);
  insert into public.ordem_livre (jogador_id, periodo, guilda_id)
  select j, p_periodo, p_guilda_id from unnest(v_quem) j on conflict do nothing;
end;
$$;

-- ---------------------------------------------------------------------------
-- Jogador
-- ---------------------------------------------------------------------------
create function public.escolher_opcao(p_ocorrencia_id uuid, p_opcao int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  o         public.missoes_dia;
  v_opcoes  text[];
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode escolher a missão.');
  end if;
  select * into o from public.missoes_dia where id = p_ocorrencia_id and jogador_id = v_jogador for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;
  if o.data > public.hoje_sp() then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status <> 'pendente' then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  -- Sem conferir se o dia acabou: a escolha feita sem internet pode chegar depois, junto com o "Terminei".
  select opcoes into v_opcoes from public.missoes where id = o.missao_id and removida_em is null;
  if p_opcao is null or p_opcao not between 1 and coalesce(cardinality(v_opcoes), 0) then
    perform public._erro('escolha_invalida', 'Escolha uma das 3 opções.');
  end if;
  update public.missoes_dia set escolha = p_opcao, titulo = v_opcoes[p_opcao] where id = o.id;
end;
$$;

create or replace function public.concluir_missao(
  p_ocorrencia_id uuid,
  p_frase         text default null,
  p_ha_segundos   int default 0,
  p_prova         text default null
)
returns public.status_ocorrencia
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  o         public.missoes_dia;
  v_frase   text := nullif(trim(p_frase), '');
  v_status  public.status_ocorrencia;
  -- Até 30 dias guardada no celular.
  v_feita   timestamptz := now() - make_interval(secs => least(greatest(coalesce(p_ha_segundos, 0), 0), 2592000));
  v_dia     date;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode marcar a missão como feita.');
  end if;

  select * into o from public.missoes_dia
   where id = p_ocorrencia_id and jogador_id = v_jogador
     for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;

  if exists (select 1 from public.missoes where id = o.missao_id and removida_em is not null) then
    perform public._erro('missao_removida', 'Essa missão saiu do app.');
  end if;

  -- O dia que vale é o que a criança fez, não o que a internet voltou. Refazer é sempre depois da devolução.
  if o.status = 'devolvida' then
    v_feita := greatest(v_feita, o.devolvido_em);
  end if;
  v_dia := (v_feita at time zone 'America/Sao_Paulo')::date;
  if o.data > v_dia then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status not in ('pendente', 'devolvida') then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  if public._encerrada(o, v_dia) then
    perform public._erro('missao_encerrada', 'O dia dessa missão já passou. Você não perdeu nada!');
  end if;

  if o.status = 'pendente' and o.escolha is null
     and exists (select 1 from public.missoes where id = o.missao_id and opcoes <> '{}') then
    perform public._erro('escolha_obrigatoria', 'Escolha primeiro qual das 3 você quer fazer.');
  end if;

  if o.confirmacao = 'frase' then
    if v_frase is null then
      perform public._erro('frase_obrigatoria', 'Escreva uma frase contando o que você fez.');
    end if;
    if char_length(v_frase) > 280 then
      perform public._erro('frase_invalida', 'A frase pode ter até 280 letras.');
    end if;
  else
    v_frase := null;
  end if;

  if o.confirmacao in ('foto', 'audio') then
    if p_prova is null then
      perform public._erro('prova_obrigatoria', case o.confirmacao when 'foto' then 'Mande uma foto de como ficou.'
                                                                   else 'Grave um áudio contando como foi.' end);
    end if;
    -- O arquivo desta missão, do tipo certo e recém-enviado (a limpeza apaga os que passam de 1 hora sem uso).
    if not exists (
      select 1 from storage.objects f
       where f.bucket_id = 'provas' and f.name = p_prova
         and f.name like o.guilda_id || '/' || o.id || '/%'
         and f.name like case o.confirmacao when 'foto' then '%.jpg' else '%.m4a' end
         and f.created_at > now() - interval '50 minutes'
         and (o.confirmacao = 'foto' or coalesce((f.metadata ->> 'size')::bigint, 0) <= 2097152)
    ) then
      perform public._erro('prova_nao_encontrada', 'A prova não chegou. Tente enviar de novo.');
    end if;
  end if;

  v_status := case when o.confirmacao = 'na_hora' then 'concluida' else 'aguardando' end;

  update public.missoes_dia
     set status = v_status, feita_em = v_feita, frase = coalesce(v_frase, frase),
         contou_em = coalesce(contou_em, v_dia),
         prova_caminho = case when o.confirmacao in ('foto', 'audio') then p_prova end,
         prova_enviada_em = case when o.confirmacao in ('foto', 'audio') then now() end
   where id = o.id;

  if v_status = 'concluida' then
    perform public._lancar_pontos(o.id, null);
  end if;
  if o.contou_em is null then
    perform public._conferir_estrela(o.jogador_id, v_dia);
    perform public._conferir_chefe(o.jogador_id, public.inicio_semana(v_dia));
  end if;

  return v_status;
end;
$$;

create or replace function public.pedir_ajuda(
  p_ocorrencia_id uuid,
  p_motivo        public.motivo_ajuda,
  p_etapa         int default null,
  p_recado        text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_hoje    date := public.hoje_sp();
  j         public.jogadores;
  o         public.missoes_dia;
  m         public.missoes;
  v_etapa   int;
  v_id      uuid;
  v_titulo  text;
  v_texto   text;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode pedir ajuda na missão.');
  end if;
  -- Trava a missão: dois toques viram um pedido só.
  select * into o from public.missoes_dia where id = p_ocorrencia_id and jogador_id = v_jogador for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;
  select * into m from public.missoes where id = o.missao_id;
  if m.removida_em is not null then
    perform public._erro('missao_removida', 'Essa missão saiu do app.');
  end if;
  if o.data > v_hoje then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status not in ('pendente', 'devolvida') then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  if public._encerrada(o, v_hoje) then
    perform public._erro('missao_encerrada', 'O dia dessa missão já passou. Você não perdeu nada!');
  end if;
  select * into j from public.jogadores where id = v_jogador;
  if p_motivo is null
     or (j.versao = 'kid' and p_motivo in ('nao_entendi', 'travei', 'falta_material'))
     or (j.versao = 'teen' and p_motivo in ('nao_sei_fazer', 'nao_acho', 'muito_dificil')) then
    perform public._erro('motivo_invalido', 'Escolha um dos motivos.');
  end if;
  if p_recado is not null and not exists (
    select 1 from storage.objects f
     where f.bucket_id = 'provas' and f.name = p_recado
       and f.name like o.guilda_id || '/ajuda/' || o.id || '/%.m4a'
       and f.created_at > now() - interval '50 minutes'
       and coalesce((f.metadata ->> 'size')::bigint, 0) <= 2097152
  ) then
    perform public._erro('recado_nao_encontrado', 'O recado não chegou. Tente de novo ou peça ajuda sem ele.');
  end if;
  if p_etapa between 1 and cardinality(m.etapas) then
    v_etapa := p_etapa;
  end if;

  -- Pedir de novo sem recado não apaga o que já foi gravado.
  insert into public.pedidos_ajuda as a (guilda_id, jogador_id, ocorrencia_id, escolha, etapa, motivo, recado_caminho, recado_enviado_em)
  values (o.guilda_id, v_jogador, o.id, coalesce(o.escolha, 0), v_etapa, p_motivo, p_recado, case when p_recado is not null then now() end)
  on conflict (ocorrencia_id, escolha) where respondido_em is null do update
     set etapa = excluded.etapa, motivo = excluded.motivo,
         recado_caminho = coalesce(excluded.recado_caminho, a.recado_caminho),
         recado_enviado_em = coalesce(excluded.recado_enviado_em, a.recado_enviado_em)
  returning id into v_id;

  v_titulo := j.nome || ' pediu ajuda em ' || o.titulo;
  v_texto := case when v_etapa is not null then 'Etapa ' || v_etapa || ', “' || trim(m.etapas[v_etapa]) || '”: ' else '' end
             || '“' || public.texto_do_motivo(p_motivo) || '”.';
  insert into public.alertas (guilda_id, jogador_id, categoria, precisa, titulo, texto, referencia_id)
  values (o.guilda_id, v_jogador, 'ajuda', true, v_titulo, v_texto, v_id)
  on conflict (categoria, referencia_id) where precisa and resolvido_em is null
  do update set texto = excluded.texto;
  return v_id;
end;
$$;

-- As missões de hoje do período, como no Meu dia.
create function public._do_periodo(p_jogador_id uuid, p_periodo public.periodo_dia)
returns setof public.missoes_dia
language sql
stable
security invoker
set search_path = ''
as $$
  select o.*
    from public.missoes_dia o
    join public.missoes m on m.id = o.missao_id
    cross join (select public.hoje_sp() as hoje) h
   where o.jogador_id = p_jogador_id and o.periodo = p_periodo
     and (m.removida_em is null or o.status in ('aguardando', 'concluida'))
     and (o.data = h.hoje
              or (o.data < h.hoje and o.uma_vez and not o.so_neste_dia
                  and (o.status in ('pendente', 'devolvida') or o.contou_em = h.hoje)));
$$;

-- "Mudar a ordem" aparece com o período liberado, duas missões ou mais, e some quando a primeira é feita.
create function public._pode_ordenar(p_jogador_id uuid, p_periodo public.periodo_dia)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (select 1 from public.ordem_livre where jogador_id = p_jogador_id and periodo = p_periodo)
     and (select count(*) > 1 and count(*) filter (where o.contou_em = public.hoje_sp()) = 0
            from public._do_periodo(p_jogador_id, p_periodo) o);
$$;

create function public.mudar_ordem(p_periodo public.periodo_dia, p_ocorrencias uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_ordem   uuid[];
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode mudar a ordem.');
  end if;
  if not exists (select 1 from public.ordem_livre where jogador_id = v_jogador and periodo = p_periodo) then
    perform public._erro('ordem_nao_liberada', 'Nesse período, a ordem é do seu Guardião.');
  end if;
  if exists (select 1 from public._do_periodo(v_jogador, p_periodo) o where o.contou_em = public.hoje_sp()) then
    perform public._erro('periodo_comecou', 'Você já começou esse período. Amanhã dá para mudar de novo.');
  end if;
  -- O que saiu do dia enquanto a tela estava aberta é ignorado; o que entrou vai para o fim.
  v_ordem := array(
    select x.id from unnest(p_ocorrencias) with ordinality x(id, n)
      join public._do_periodo(v_jogador, p_periodo) o on o.id = x.id
     group by x.id order by min(x.n));
  if cardinality(v_ordem) = 0 then
    perform public._erro('ordem_invalida', 'Essas missões não são desse período.');
  end if;
  insert into public.ordem_do_dia (jogador_id, periodo, guilda_id, data, ocorrencias)
  select j.id, p_periodo, j.guilda_id, public.hoje_sp(), v_ordem from public.jogadores j where j.id = v_jogador
  on conflict (jogador_id, periodo) do update set data = excluded.data, ocorrencias = excluded.ocorrencias;
end;
$$;

-- p_titulo: no Eu escolho, a dica só vale para a mesma opção.
drop function public._dica_do_guardiao(uuid, uuid);
create function public._dica_do_guardiao(p_missao_id uuid, p_jogador_id uuid, p_titulo text)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object('texto', d.recado_devolucao,
                            'de', public.guardiao_para_o_jogador(d.guilda_id, d.devolvido_por))
    from public.missoes_dia d
   where d.missao_id = p_missao_id and d.jogador_id = p_jogador_id and d.devolvido_em is not null
     and (p_titulo is null or d.titulo = p_titulo)
     and not exists (
       select 1 from public.missoes_dia a
        where a.missao_id = d.missao_id and a.jogador_id = d.jogador_id and a.status = 'concluida'
          and (p_titulo is null or a.titulo = p_titulo)
          and coalesce(a.aprovado_em, a.feita_em) > d.devolvido_em)
   order by d.devolvido_em desc
   limit 1;
$$;

create or replace function public.meu_dia()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'jogador',   jsonb_build_object('id', j.id, 'nome', j.nome, 'versao', j.versao),
    'data',      h.hoje,
    'estrelas',  public.saldo_estrelas(j.id),
    'moedas',    public.saldo_moedas(j.id),
    'novidades', (select count(*) from public.minhas_novidades() n where n.vista_em is null),
    'nivel',     (select to_jsonb(v) from public.nivel_do_heroi(j.id) v),
    'estrela',   (select jsonb_build_object('feitas', e.feitas, 'meta', e.meta, 'ganhou', e.ganhou)
                    from public.estrela_do_dia(j.id, h.hoje) e),
    'chefe',     (select jsonb_build_object('id', c.id, 'codigo', c.chefe, 'nome', c.nome,
                                            'habilidade', case j.versao when 'kid' then b.nome_kid else b.nome_teen end,
                                            'missoes', c.missoes, 'vida', c.vida, 'vida_total', c.vida_total,
                                            'vez', c.vez, 'bau_aberto', c.bau_aberto)
                    from public.chefe_da_semana(j.id, h.hoje) c
                    join public.habilidades b on b.codigo = c.habilidade),
    'agenda',    coalesce((
      select jsonb_agg(jsonb_build_object('id', a.id, 'tipo', a.tipo, 'titulo', a.titulo, 'data', a.data,
                                          'horario', a.horario, 'faltam_dias', a.data - h.hoje)
                       order by a.data, a.horario nulls last, a.criado_em, a.id)
        from public.agenda_jogadores aj join public.agenda_escolar a on a.id = aj.agenda_id
       where aj.jogador_id = j.id and a.data between h.hoje and h.hoje + 7), '[]'::jsonb),
    'pode_ordenar', (select coalesce(jsonb_agg(p order by p), '[]'::jsonb)
                       from unnest(enum_range(null::public.periodo_dia)) p where public._pode_ordenar(j.id, p)),
    'missoes',   coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', o.id, 'titulo', o.titulo, 'icone', o.icone, 'periodo', o.periodo, 'horario', o.horario,
               'confirmacao', o.confirmacao, 'status', o.status, 'xp', o.xp, 'moedas', o.moedas,
               'autonomia', o.autonomia,
               'etapas', m.etapas, 'minutos', m.minutos, 'pedido', m.pedido,
               'opcoes', case when o.status = 'pendente' then m.opcoes else '{}' end, 'escolha', o.escolha,
               'conta_para_chefe', public.conta_para_chefe(o),
               'ficou_de_antes', o.data < h.hoje, 'so_neste_dia', o.so_neste_dia,
               'recado', case when o.status = 'devolvida' then jsonb_build_object(
                 'texto', o.recado_devolucao,
                 'de', public.guardiao_para_o_jogador(o.guilda_id, o.devolvido_por)) end,
               'dica', case when o.status = 'pendente' and not o.uma_vez
                            then public._dica_do_guardiao(o.missao_id, o.jogador_id, case when m.opcoes <> '{}' then o.titulo end) end,
               'ajuda', case when o.status in ('pendente', 'devolvida') then (
                 select jsonb_build_object('etapa', a.etapa, 'esperando', a.respondido_em is null, 'resposta', a.resposta,
                                           'de', public.guardiao_para_o_jogador(a.guilda_id, a.respondido_por))
                   from public.pedidos_ajuda a where a.ocorrencia_id = o.id and a.escolha = coalesce(o.escolha, 0)
                  order by (a.respondido_em is null) desc, a.criado_em desc, a.id limit 1) end)
             order by o.periodo, array_position(d.ocorrencias, o.id) nulls last, o.horario nulls last, o.data, m.criado_em, m.id, o.id)
        from public.missoes_dia o
        join public.missoes m on m.id = o.missao_id
        left join public.ordem_do_dia d on d.jogador_id = o.jogador_id and d.periodo = o.periodo and d.data = h.hoje
       where o.jogador_id = j.id
         and (m.removida_em is null or o.status in ('aguardando', 'concluida'))
         and (o.data = h.hoje
              or (o.data < h.hoje and o.uma_vez and not o.so_neste_dia
                  and (o.status in ('pendente', 'devolvida') or o.contou_em = h.hoje)))
    ), '[]'::jsonb))
  from public.jogadores j
  cross join (select public.hoje_sp() as hoje) h
  where j.id = (select public.meu_jogador_id());
$$;

-- "Eu escolho" não vira hábito de uma missão só: fica fora da autonomia e do Quase lá.
create or replace function public.quase_la(p_jogador_id uuid)
returns table (missao_id uuid, titulo text, icone text, vezes int, de int)
language sql
stable
security invoker
set search_path = ''
as $$
  select m.id, m.titulo, m.icone, v.n, 14
    from public.missoes_jogadores mj
    join public.missoes m on m.id = mj.missao_id
    cross join lateral (select public._vezes_sem_ajuda(m.id, mj.jogador_id) as n) v
   where mj.jogador_id = p_jogador_id and mj.autonomia_desde is null
     and m.removida_em is null and m.repeticao <> 'uma_vez' and m.opcoes = '{}' and v.n >= 10
   order by v.n desc, m.titulo, m.id
   limit 1;
$$;

create or replace function public.sem_ajuda_da_missao(p_missao_id uuid)
returns table (jogador_id uuid, nome text, vezes int, de int)
language sql
stable
security invoker
set search_path = ''
as $$
  select j.id, j.nome, public._vezes_sem_ajuda(m.id, j.id), 14
    from public.missoes m
    join public.missoes_jogadores mj on mj.missao_id = m.id
    join public.jogadores j on j.id = mj.jogador_id
   where m.id = p_missao_id and m.removida_em is null and m.repeticao <> 'uma_vez' and m.opcoes = '{}' and public.eh_guardiao(m.guilda_id)
   order by j.nome, j.id;
$$;

revoke execute on function public.salvar_ordem_livre(uuid, public.periodo_dia, uuid[]), public.escolher_opcao(uuid, int),
  public.mudar_ordem(public.periodo_dia, uuid[]), public._do_periodo(uuid, public.periodo_dia),
  public._pode_ordenar(uuid, public.periodo_dia), public._dica_do_guardiao(uuid, uuid, text) from public, anon;
grant execute on function public.salvar_ordem_livre(uuid, public.periodo_dia, uuid[]), public.escolher_opcao(uuid, int),
  public.mudar_ordem(public.periodo_dia, uuid[]), public._do_periodo(uuid, public.periodo_dia),
  public._pode_ordenar(uuid, public.periodo_dia), public._dica_do_guardiao(uuid, uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Histórico da guilda e baixar os dados
-- ---------------------------------------------------------------------------
create or replace function public._registrar_acao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  h     public.historico_guilda;
begin
  case tg_table_name
    when 'missoes_dia' then
      h.acao := case new.status when 'concluida' then 'aprovou_missao' else 'devolveu_missao' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'ordem_livre' then
      -- O jogador foi excluído: ninguém mexeu na ordem.
      if tg_op = 'DELETE' and not exists (select 1 from public.jogadores where id = old.jogador_id) then return null; end if;
      h.acao := case tg_op when 'INSERT' then 'liberou_ordem' else 'fechou_ordem' end;
      h.titulo := case case tg_op when 'INSERT' then new.periodo else old.periodo end
                    when 'manha' then 'manhã' when 'tarde' then 'tarde' else 'noite' end;
      h.jogador_id := case tg_op when 'INSERT' then new.jogador_id else old.jogador_id end;
      h.guilda_id := case tg_op when 'INSERT' then new.guilda_id else old.guilda_id end;
    when 'agenda_escolar' then
      -- O último jogador do item foi excluído: quem fez a ação não mexeu na agenda.
      if tg_op = 'DELETE' and pg_trigger_depth() > 1 then return null; end if;
      h.acao := case tg_op when 'INSERT' then 'criou_agenda' when 'UPDATE' then 'mudou_agenda' else 'removeu_agenda' end;
      h.titulo := case tg_op when 'DELETE' then old.titulo else new.titulo end;
      h.guilda_id := case tg_op when 'DELETE' then old.guilda_id else new.guilda_id end;
    when 'missoes' then
      -- As missões de estudo entram no histórico como uma ação só: a do item da agenda.
      if current_setting('ludomus.agenda', true) = '1' then return null; end if;
      h.acao := case when tg_op = 'INSERT' then 'criou_missao'
                     when new.removida_em is not null then 'removeu_missao' else 'mudou_missao' end;
      h.titulo := new.titulo; h.missao_id := new.id;
    when 'recompensas' then
      h.acao := case when tg_op = 'INSERT' then 'criou_recompensa'
                     when new.removida_em is not null then 'removeu_recompensa'
                     when old.pausada_em is null and new.pausada_em is not null then 'pausou_recompensa'
                     when old.pausada_em is not null and new.pausada_em is null then 'retomou_recompensa'
                     else 'mudou_recompensa' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'pedidos_loja' then
      h.acao := case new.status when 'entregue' then 'entregou_pedido' else 'recusou_pedido' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'sugestoes' then
      h.acao := case new.status when 'virou_missao' then 'aprovou_ideia' else 'guardou_ideia' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'combinados' then
      -- Rascunho não entra: só vira ação quando passa a valer.
      if new.status = 'rascunho' then return null; end if;
      h.acao := case when tg_op = 'INSERT' then 'criou_combinado'
                     when old.status = 'rascunho' then 'criou_combinado'
                     when new.status = 'encerrado' and old.status <> 'encerrado' then 'encerrou_combinado'
                     when new.status = 'pausado' and old.status <> 'pausado' then 'pausou_combinado'
                     when new.status = 'valendo' and old.status = 'pausado' then 'retomou_combinado'
                     when new.alterado_em is distinct from old.alterado_em then 'mudou_combinado'
                     when old.conversa_em is not null and new.conversa_em is null then 'conversou_combinado' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'pedidos_ajuda' then
      h.acao := 'cuidou_ajuda'; h.jogador_id := new.jogador_id;
      select coalesce(m.opcoes[new.escolha], o.titulo) into h.titulo
        from public.missoes_dia o join public.missoes m on m.id = o.missao_id where o.id = new.ocorrencia_id;
    when 'jogadores' then
      if tg_op = 'DELETE' then
        h.acao := 'excluiu_jogador'; h.guilda_id := old.guilda_id;
      else
        h.acao := case tg_op when 'INSERT' then 'adicionou_jogador' else 'mudou_jogador' end; h.jogador_id := new.id;
      end if;
    when 'credenciais_jogador' then
      h.acao := 'mudou_entrada'; h.jogador_id := new.jogador_id;
      select guilda_id into h.guilda_id from public.jogadores where id = new.jogador_id;
    when 'preferencias_jogador' then
      h.acao := 'mudou_acessibilidade'; h.jogador_id := new.jogador_id;
    when 'convites' then
      h.acao := case when tg_op = 'INSERT' then 'convidou'
                     when new.status = 'cancelado' then 'cancelou_convite' else 'reenviou_convite' end;
      h.convite_id := new.id;
    when 'aparelhos' then
      -- Quem lê o QR é o celular do jogador, sem conta: o autor é quem gerou o código.
      if tg_op = 'INSERT' then
        h.acao := 'conectou_aparelho'; v_uid := new.conectado_por;
      else
        h.acao := 'desconectou_aparelho';
      end if;
      h.aparelho_id := new.id;
    when 'guardioes_guildas' then
      if tg_op = 'DELETE' then
        h.guilda_id := old.guilda_id;
        h.acao := case when old.usuario_id = v_uid then 'saiu' else 'removeu_guardiao' end;
        h.usuario_id := case when old.usuario_id <> v_uid then old.usuario_id end;
      else
        h.acao := case when exists (select 1 from public.guardioes_guildas
                                     where guilda_id = new.guilda_id and usuario_id <> new.usuario_id)
                       then 'entrou' else 'criou_guilda' end;
      end if;
    when 'guildas' then
      h.acao := 'mudou_nome_da_guilda'; h.titulo := new.nome; h.guilda_id := new.id;
  end case;

  h.guilda_id := coalesce(h.guilda_id, (to_jsonb(new) ->> 'guilda_id')::uuid);
  -- Sem Guardião (jogador, rotina, seed), ou a guilda inteira sendo apagada.
  if h.acao is null or not exists (select 1 from public.guardioes where id = v_uid)
     or not exists (select 1 from public.guildas where id = h.guilda_id) then
    return null;
  end if;
  if h.acao like 'mudou\_%' and exists (
       select 1 from public.historico_guilda x
        where x.guilda_id = h.guilda_id and x.autor_id = v_uid and x.acao = h.acao
          and x.jogador_id is not distinct from h.jogador_id and x.missao_id is not distinct from h.missao_id
          and x.titulo is not distinct from h.titulo and x.criado_em > now() - interval '10 minutes') then
    return null;
  end if;
  insert into public.historico_guilda (guilda_id, autor_id, acao, titulo, jogador_id, missao_id, convite_id, aparelho_id, usuario_id)
  values (h.guilda_id, v_uid, h.acao, h.titulo, h.jogador_id, h.missao_id, h.convite_id, h.aparelho_id, h.usuario_id);
  return null;
end;
$$;

create or replace function public._texto_da_acao(p_acao text, t text, j text, x text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_acao
    when 'aprovou_missao'       then 'aprovou “' || t || '” de ' || j
    when 'devolveu_missao'      then 'pediu para ' || j || ' revisar “' || t || '”'
    when 'criou_missao'         then 'criou a missão “' || t || '”' || coalesce(' para ' || j, '')
    when 'mudou_missao'         then 'mudou a missão “' || t || '”' || coalesce(' de ' || j, '')
    when 'removeu_missao'       then 'removeu a missão “' || t || '”' || coalesce(' de ' || j, '')
    when 'criou_recompensa'     then 'criou a recompensa “' || t || '” para ' || j
    when 'mudou_recompensa'     then 'mudou a recompensa “' || t || '” de ' || j
    when 'pausou_recompensa'    then 'pausou a recompensa “' || t || '” de ' || j
    when 'retomou_recompensa'   then 'voltou a recompensa “' || t || '” para a loja de ' || j
    when 'removeu_recompensa'   then 'removeu a recompensa “' || t || '” de ' || j
    when 'entregou_pedido'      then 'entregou “' || t || '” para ' || j
    when 'recusou_pedido'       then 'recusou o pedido “' || t || '” de ' || j
    when 'aprovou_ideia'        then 'aprovou a ideia “' || t || '” de ' || j
    when 'guardou_ideia'        then 'deixou para outra vez a ideia “' || t || '” de ' || j
    when 'criou_combinado'      then 'criou o combinado “' || t || '” com ' || j
    when 'mudou_combinado'      then 'mudou o combinado “' || t || '” de ' || j
    when 'pausou_combinado'     then 'pausou o combinado “' || t || '” de ' || j
    when 'retomou_combinado'    then 'retomou o combinado “' || t || '” de ' || j
    when 'encerrou_combinado'   then 'encerrou o combinado “' || t || '” de ' || j
    when 'conversou_combinado'  then 'conversou com ' || j || ' sobre o combinado “' || t || '”'
    when 'liberou_ordem'        then 'deixou ' || j || ' escolher a ordem das missões da ' || t
    when 'fechou_ordem'         then 'voltou a definir a ordem das missões da ' || t || ' de ' || j
    when 'criou_agenda'         then 'colocou “' || t || '” na agenda escolar'
    when 'mudou_agenda'         then 'mudou “' || t || '” na agenda escolar'
    when 'removeu_agenda'       then 'tirou “' || t || '” da agenda escolar'
    when 'cuidou_ajuda'         then 'cuidou do pedido de ajuda de ' || j || ' em “' || t || '”'
    when 'adicionou_jogador'    then 'adicionou ' || j || ' à guilda'
    when 'mudou_jogador'        then 'mudou os dados de ' || j
    when 'excluiu_jogador'      then 'excluiu um jogador e os dados dele'
    when 'mudou_entrada'        then 'mudou as figuras ou o PIN de ' || j
    when 'mudou_acessibilidade' then 'mudou a acessibilidade de ' || j
    when 'convidou'             then 'convidou ' || x
    when 'reenviou_convite'     then 'reenviou o convite de ' || x
    when 'cancelou_convite'     then 'cancelou o convite de ' || x
    when 'conectou_aparelho'    then 'conectou “' || x || '”'
    when 'desconectou_aparelho' then 'desconectou “' || x || '”'
    when 'criou_guilda'         then 'criou a guilda'
    when 'entrou'               then 'entrou na guilda'
    when 'saiu'                 then 'saiu da guilda'
    when 'removeu_guardiao'     then 'removeu ' || x || ' da guilda'
    when 'mudou_nome_da_guilda' then 'mudou o nome da guilda para “' || t || '”'
  end;
$$;

create trigger registra_acao after insert or delete on public.ordem_livre for each row execute function public._registrar_acao();

create or replace function public.dados_do_jogador(p_jogador_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  j public.jogadores;
begin
  perform public._exigir_guardiao_logado();
  select * into j from public.jogadores where id = p_jogador_id;
  if not found or not public.eh_guardiao(j.guilda_id) then
    perform public._erro('jogador_nao_encontrado', 'Esse jogador não está mais na guilda.');
  end if;
  return jsonb_build_object(
    'gerado_em', now(),
    'jogador', public._para_baixar(to_jsonb(j)),
    'preferencias', (select public._para_baixar(to_jsonb(x)) from public.preferencias_jogador x where x.jogador_id = j.id),
    'saldo_moedas', public.saldo_moedas(j.id),
    'saldo_estrelas', public.saldo_estrelas(j.id),
    'missoes_cadastradas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(m)) order by m.criado_em, m.id), '[]')
      from public.missoes m join public.missoes_jogadores mj on mj.missao_id = m.id where mj.jogador_id = j.id),
    'missoes', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.data, x.id), '[]')
      from public.missoes_dia x where x.jogador_id = j.id),
    'moedas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_moedas x where x.jogador_id = j.id),
    'xp', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_xp x where x.jogador_id = j.id),
    'estrelas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_estrelas x where x.jogador_id = j.id),
    'chefes', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.semana), '[]')
      from public.chefes_semana x where x.jogador_id = j.id),
    'recompensas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.recompensas x where x.jogador_id = j.id),
    'pedidos_da_loja', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.pedido_em, x.id), '[]')
      from public.pedidos_loja x where x.jogador_id = j.id),
    'ideias', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.sugestoes x where x.jogador_id = j.id),
    -- Rascunho é do Guardião e o jogador nunca viu: fica de fora.
    'combinados', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.combinados x where x.jogador_id = j.id and x.status <> 'rascunho'),
    'escolhe_a_ordem', (select coalesce(jsonb_agg(x.periodo order by x.periodo), '[]')
      from public.ordem_livre x where x.jogador_id = j.id),
    'agenda_escolar', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.data, x.id), '[]')
      from public.agenda_escolar x join public.agenda_jogadores aj on aj.agenda_id = x.id where aj.jogador_id = j.id),
    'pedidos_de_ajuda', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.pedidos_ajuda x where x.jogador_id = j.id),
    'novidades', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.novidades x where x.jogador_id = j.id),
    'alertas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.alertas x where x.jogador_id = j.id),
    'arquivos', (select coalesce(jsonb_agg(c order by c), '[]') from (
      select o.prova_caminho as c from public.missoes_dia o where o.jogador_id = j.id and public._prova_em_uso(o)
      union all
      select a.recado_caminho from public.pedidos_ajuda a where a.jogador_id = j.id and public._recado_em_uso(a)) q));
end;
$$;
