-- US-B03 · Data, "Vale só neste dia" e encerramento das missões
--
-- Missão de uma vez só: sem prazo (fica até ser feita ou removida), a não ser com "Vale só neste dia".
-- Missão com prazo (a que se repete e a "só neste dia") encerra quando o dia dela acaba:
--   sem fazer = "não feita", só no histórico do Guardião; devolvida continua "devolvida". Nada é tirado.
-- O encerramento é calculado pela data, sem depender de rotina do Cron.
--
-- pode_refazer     a missão devolvida ainda pode ser refeita?
-- situacao_missao  o estado para o painel, com 'nao_feita'
-- salvar_missao    ganhou p_so_neste_dia; data até 3 meses à frente; edita a que ficou de antes
-- concluir_missao  ganhou p_feita_em, a hora em que a criança fez (missão guardada sem internet, US-J04)
-- remover_missao   tira também a que ficou de antes; a de uma vez só concluída não sai do histórico
--
-- Erros novos (chave na mensagem, texto no HINT):
--   missao_encerrada   o dia da missão já acabou
--   missao_concluida   editar ou remover missão de uma vez só que já foi concluída

-- ---------------------------------------------------------------------------
-- Colunas
-- ---------------------------------------------------------------------------
alter table public.missoes
  add column so_neste_dia boolean not null default false,
  add constraint missoes_so_neste_dia_check check (not so_neste_dia or repeticao = 'uma_vez');
comment on column public.missoes.so_neste_dia is '"Vale só neste dia": aparece só em data_unica e encerra no fim do dia.';

-- Cópia na ocorrência, como os outros valores: editar a missão não muda o que já passou.
alter table public.missoes_dia
  add column uma_vez      boolean not null default false,
  add column so_neste_dia boolean not null default false,
  add constraint missoes_dia_so_neste_dia_check check (not so_neste_dia or uma_vez);
comment on column public.missoes_dia.uma_vez is 'Sem so_neste_dia, não tem prazo: com data < hoje, o app mostra "Quando puder".';
comment on column public.missoes_dia.so_neste_dia is 'O app mostra "Só hoje".';
comment on table public.missoes_dia is
  'Ocorrência da missão num dia. Pendente com data < hoje: "para depois" se for de uma vez só sem so_neste_dia; senão, "não feita".';

update public.missoes_dia md set uma_vez = true
  from public.missoes m
 where m.id = md.missao_id and m.repeticao = 'uma_vez';

-- ---------------------------------------------------------------------------
-- Prazo e situação
-- ---------------------------------------------------------------------------

-- O dia da missão já acabou? A de uma vez só sem "só neste dia" nunca encerra.
create function public._encerrada(o public.missoes_dia, p_dia date)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select o.data < p_dia and (not o.uma_vez or o.so_neste_dia);
$$;

-- Usada pelo app e pelo painel. Roda com a permissão de quem chama: ocorrência de outra guilda devolve falso.
create function public.pode_refazer(p_ocorrencia_id uuid)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select exists (
    select 1
      from public.missoes_dia o
      join public.missoes m on m.id = o.missao_id
     where o.id = p_ocorrencia_id
       and o.status = 'devolvida'
       and m.removida_em is null
       and not public._encerrada(o, public.hoje_sp())
  );
$$;

-- Campo calculado da API: select=*,situacao_missao. É para o painel; a criança nunca vê "não feita".
create function public.situacao_missao(o public.missoes_dia)
returns text
language sql
stable
security invoker
set search_path = ''
as $$
  select case when o.status = 'pendente' and public._encerrada(o, public.hoje_sp())
              then 'nao_feita' else o.status::text end;
$$;

revoke execute on function public._encerrada(public.missoes_dia, date), public.pode_refazer(uuid),
  public.situacao_missao(public.missoes_dia) from public, anon;
grant execute on function public._encerrada(public.missoes_dia, date), public.pode_refazer(uuid),
  public.situacao_missao(public.missoes_dia) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Antes da data, o jogador não vê nada da missão de uma vez só
-- ---------------------------------------------------------------------------
alter policy missoes_select on public.missoes
  using (
    public.eh_guardiao(guilda_id)
    or (
      (data_unica is null or data_unica <= public.hoje_sp())
      and exists (
        select 1 from public.missoes_jogadores mj
        where mj.missao_id = missoes.id and mj.jogador_id = public.meu_jogador_id()
      )
    )
  );

alter policy missoes_dia_select on public.missoes_dia
  using (
    public.eh_guardiao(guilda_id)
    or (jogador_id = public.meu_jogador_id() and (not uma_vez or data <= public.hoje_sp()))
  );

-- ---------------------------------------------------------------------------
-- Geração
-- ---------------------------------------------------------------------------
-- Igual à anterior, mais a cópia de uma_vez e so_neste_dia. A de uma vez só não nasce de novo para quem
-- já tem uma aberta, enviada ou feita; só a que encerrou ("só neste dia") pode ganhar outra data.
create or replace function public.gerar_ocorrencias(
  p_missao_id        uuid,
  p_de               date,
  p_ate              date,
  p_permitir_passado boolean default false
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_de   date := case when p_permitir_passado then p_de else greatest(p_de, public.hoje_sp()) end;
  v_qtde int;
begin
  insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  horario, confirmacao, xp, moedas, uma_vez, so_neste_dia)
  select m.guilda_id, m.id, mj.jogador_id, d::date, m.titulo, m.icone, m.habilidade, m.periodo,
         m.horario, m.confirmacao, public.xp_da_dificuldade(m.dificuldade), m.moedas,
         m.repeticao = 'uma_vez', m.so_neste_dia
  from public.missoes m
  join public.missoes_jogadores mj on mj.missao_id = m.id
  cross join generate_series(v_de, p_ate, interval '1 day') d
  where m.id = p_missao_id
    and m.removida_em is null
    and public._casa_regra(m.repeticao, m.dias_semana, m.data_unica, d::date)
    and (m.repeticao <> 'uma_vez' or not exists (
      select 1 from public.missoes_dia o
       where o.missao_id = m.id and o.jogador_id = mj.jogador_id and o.uma_vez
         and not (o.status in ('pendente', 'devolvida') and public._encerrada(o, public.hoje_sp()))
    ))
  on conflict (missao_id, jogador_id, data) do nothing;

  get diagnostics v_qtde = row_count;
  return v_qtde;
end;
$$;

-- ---------------------------------------------------------------------------
-- Cadastro
-- ---------------------------------------------------------------------------

-- Missão de uma vez só que todos os jogadores já concluíram: faz parte do histórico.
create function public._uma_vez_concluida(p_missao_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.missoes where id = p_missao_id and repeticao = 'uma_vez')
     and coalesce((select bool_and(status = 'concluida') from public.missoes_dia
                    where missao_id = p_missao_id and uma_vez), false);
$$;
revoke execute on function public._uma_vez_concluida(uuid) from public, anon, authenticated;

drop function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid);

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
  p_so_neste_dia boolean default false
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

  if v_id is null then
    insert into public.missoes (guilda_id, titulo, icone, habilidade, dificuldade, moedas, confirmacao, periodo,
                                horario, repeticao, dias_semana, data_unica, so_neste_dia, etapas, minutos, criado_por)
    values (p_guilda_id, trim(p_titulo), trim(p_icone), p_habilidade, p_dificuldade, p_moedas, p_confirmacao,
            p_periodo, p_horario, p_repeticao, v_dias, v_data, v_so_dia, v_etapas, p_minutos, v_uid)
    returning id into v_id;
  else
    update public.missoes
       set titulo = trim(p_titulo), icone = trim(p_icone), habilidade = p_habilidade, dificuldade = p_dificuldade,
           moedas = p_moedas, confirmacao = p_confirmacao, periodo = p_periodo, horario = p_horario,
           repeticao = p_repeticao, dias_semana = v_dias, data_unica = v_data,
           so_neste_dia = v_so_dia, etapas = v_etapas,
           minutos = p_minutos, atualizado_por = v_uid, atualizado_em = now()
     where id = v_id;

    -- Daqui para frente: só as pendentes que ainda valem são refeitas (de todos os jogadores, inclusive quem saiu).
    -- A sem prazo que ficou de antes também, para nunca ficarem duas iguais.
    delete from public.missoes_dia o
     where o.missao_id = v_id and o.status = 'pendente' and not public._encerrada(o, public.hoje_sp());
    delete from public.missoes_jogadores where missao_id = v_id;
  end if;

  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select v_id, j, p_guilda_id from unnest(v_jogadores) j;

  if p_repeticao = 'uma_vez' then
    -- Nasce já na data escolhida, mesmo em outra semana, sem esperar a rotina de domingo.
    perform public.gerar_ocorrencias(v_id, v_data, v_data, true);
  else
    perform public.gerar_ocorrencias(v_id, public.hoje_sp(), public._fim_janela());
  end if;
  return v_id;
end;
$$;

create or replace function public.remover_missao(p_missao_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_guilda uuid;
begin
  perform public._exigir_guardiao_logado();

  select guilda_id into v_guilda
    from public.missoes
   where id = p_missao_id and removida_em is null
     for update;
  if v_guilda is null or not public.eh_guardiao(v_guilda) then
    perform public._erro('missao_nao_encontrada', 'Essa missão não existe mais.');
  end if;
  if public._uma_vez_concluida(p_missao_id) then
    perform public._erro('missao_concluida', 'Essa missão já foi feita e fica no histórico.');
  end if;

  update public.missoes set removida_em = now(), atualizado_por = (select auth.uid()), atualizado_em = now()
   where id = p_missao_id;
  delete from public.missoes_dia o
   where o.missao_id = p_missao_id and o.status = 'pendente' and not public._encerrada(o, public.hoje_sp());
end;
$$;

revoke execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean)
  from public, anon;
grant execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Concluir
-- ---------------------------------------------------------------------------
drop function public.concluir_missao(uuid, text);

create function public.concluir_missao(
  p_ocorrencia_id uuid,
  p_frase         text default null,
  p_feita_em      timestamptz default null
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
  v_feita   timestamptz := least(coalesce(p_feita_em, now()), now());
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

  v_status := case when o.confirmacao = 'na_hora' then 'concluida' else 'aguardando' end;

  update public.missoes_dia
     set status = v_status, feita_em = v_feita, frase = coalesce(v_frase, frase)
   where id = o.id;

  if v_status = 'concluida' then
    perform public._lancar_pontos(o.id, null);
  end if;

  return v_status;
end;
$$;

revoke execute on function public.concluir_missao(uuid, text, timestamptz) from public, anon;
grant execute on function public.concluir_missao(uuid, text, timestamptz) to authenticated;
