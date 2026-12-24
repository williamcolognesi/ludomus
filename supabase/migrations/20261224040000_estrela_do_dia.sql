-- US-B03 · Estrela do dia
--
-- Meta: 75% das missões do dia, arredondando, mínimo 1. Conta no dia em que a criança fez, já no envio;
-- devolver não tira e refazer não conta de novo. A estrela ganha é um lançamento: nunca é tirada, nem se
-- entrarem missões novas no mesmo dia.
-- Missão de uma vez só que ficou de antes é extra: feita, ajuda; não feita, não pesa no total.
-- Dia só com missões que ficaram de antes: meta 1.
--
-- estrela_do_dia     feitas, meta, ganhou e total do dia (app e painel leem daqui, sem calcular)
-- saldo_estrelas     soma dos lançamentos
-- concluir_missao    p_feita_em virou p_ha_segundos: o celular diz há quanto tempo a criança fez, e o dia sai
--                    da hora do servidor. Mudar a data do celular não muda nada (US-J04 sem internet).
-- salvar_missao e remover_missao  conferem a estrela de hoje, porque o total do dia pode diminuir

-- ---------------------------------------------------------------------------
-- Em que dia a missão contou
-- ---------------------------------------------------------------------------
alter table public.missoes_dia add column contou_em date;
comment on column public.missoes_dia.contou_em is
  'Dia em que a criança fez pela primeira vez. Vale para a estrela do dia e o chefe; devolver e refazer não mudam.';
update public.missoes_dia set contou_em = (feita_em at time zone 'America/Sao_Paulo')::date where feita_em is not null;
create index missoes_dia_contou_em_idx on public.missoes_dia (jogador_id, contou_em);

-- ---------------------------------------------------------------------------
-- Lançamentos de estrelas
-- ---------------------------------------------------------------------------
create type public.tipo_lancamento_estrela as enum ('dia');

create table public.lancamentos_estrelas (
  id         uuid primary key default gen_random_uuid(),
  guilda_id  uuid not null,
  jogador_id uuid not null,
  valor      int not null check (valor <> 0),
  tipo       public.tipo_lancamento_estrela not null,
  data       date,
  criado_em  timestamptz not null default now(),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint lancamentos_estrelas_dia_check check (tipo <> 'dia' or (valor = 1 and data is not null))
);
create unique index lancamentos_estrelas_uma_por_dia on public.lancamentos_estrelas (jogador_id, data) where tipo = 'dia';
comment on table public.lancamentos_estrelas is 'Extrato de estrelas. O saldo é a soma; uma estrela do dia por data.';

alter table public.lancamentos_estrelas enable row level security;
revoke all on public.lancamentos_estrelas from anon, authenticated;
grant select on public.lancamentos_estrelas to authenticated;
grant select, insert, update, delete on public.lancamentos_estrelas to service_role;
create policy lancamentos_estrelas_select on public.lancamentos_estrelas
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

create function public.saldo_estrelas(p_jogador_id uuid)
returns int
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(sum(valor), 0)::int from public.lancamentos_estrelas where jogador_id = p_jogador_id;
$$;

-- ---------------------------------------------------------------------------
-- Estrela do dia
-- ---------------------------------------------------------------------------
-- meta 0 = dia livre, sem estrela para ganhar. feitas para na meta (3 de 3, nunca 4 de 3); feitas_no_dia não para.
create function public.estrela_do_dia(p_jogador_id uuid, p_data date default null)
returns table (feitas int, meta int, ganhou boolean, total int, feitas_no_dia int)
language sql
stable
security invoker
set search_path = ''
as $$
  with d as (select coalesce(p_data, public.hoje_sp()) as dia),
  c as (
    select count(*) filter (where o.data = d.dia)::int as total,
           count(*) filter (where o.contou_em = d.dia)::int as feitas,
           -- As que ficaram de antes e ainda estavam por fazer (ou foram feitas) neste dia.
           count(*) filter (where o.data < d.dia and o.uma_vez and not o.so_neste_dia
                              and (o.contou_em = d.dia
                                   or ((o.contou_em is null or o.contou_em > d.dia) and m.removida_em is null)))::int as de_antes
      from public.missoes_dia o
      join public.missoes m on m.id = o.missao_id
      cross join d
     where o.jogador_id = p_jogador_id
  ),
  r as (
    select c.*,
           case when c.total > 0 then greatest(1, round(c.total * 0.75)::int)
                when c.de_antes > 0 then 1
                else 0 end as meta,
           exists (select 1 from public.lancamentos_estrelas l cross join d
                    where l.jogador_id = p_jogador_id and l.tipo = 'dia' and l.data = d.dia) as ganhou
      from c
  )
  select case when r.ganhou then r.meta else least(r.feitas, r.meta) end, r.meta, r.ganhou, r.total, r.feitas from r;
$$;

-- Dá a estrela se a meta do dia foi alcançada. Pode rodar de novo à vontade: é uma por dia.
create function public._conferir_estrela(p_jogador_id uuid, p_data date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Duas missões enviadas ao mesmo tempo: a segunda espera e enxerga a primeira.
  perform pg_advisory_xact_lock(hashtextextended('estrela:' || p_jogador_id::text, 0));

  insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data)
  select j.guilda_id, j.id, 1, 'dia', p_data
    from public.jogadores j
    cross join public.estrela_do_dia(j.id, p_data) e
   where j.id = p_jogador_id and e.meta > 0 and e.feitas_no_dia >= e.meta
  on conflict (jogador_id, data) where tipo = 'dia' do nothing;
end;
$$;

revoke execute on function public._conferir_estrela(uuid, date) from public, anon, authenticated;
revoke execute on function public.saldo_estrelas(uuid), public.estrela_do_dia(uuid, date) from public, anon;
grant execute on function public.saldo_estrelas(uuid), public.estrela_do_dia(uuid, date) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Funções que mexem no dia
-- ---------------------------------------------------------------------------
create or replace function public.salvar_missao(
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
  v_conferir  uuid[];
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

  -- Quem estava na missão e quem entra: o total de hoje pode mudar para os dois.
  v_conferir := v_jogadores || array(select jogador_id from public.missoes_jogadores where missao_id = v_id);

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

  perform public._conferir_estrela(j, public.hoje_sp()) from (select distinct unnest(v_conferir) as j order by j) x;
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

  perform public._conferir_estrela(mj.jogador_id, public.hoje_sp())
     from public.missoes_jogadores mj where mj.missao_id = p_missao_id order by mj.jogador_id;
end;
$$;

drop function public.concluir_missao(uuid, text, timestamptz);

create function public.concluir_missao(
  p_ocorrencia_id uuid,
  p_frase         text default null,
  p_ha_segundos   int default 0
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
     set status = v_status, feita_em = v_feita, frase = coalesce(v_frase, frase),
         contou_em = coalesce(contou_em, v_dia)
   where id = o.id;

  if v_status = 'concluida' then
    perform public._lancar_pontos(o.id, null);
  end if;
  if o.contou_em is null then
    perform public._conferir_estrela(o.jogador_id, v_dia);
  end if;

  return v_status;
end;
$$;

revoke execute on function public.concluir_missao(uuid, text, int) from public, anon;
grant execute on function public.concluir_missao(uuid, text, int) to authenticated;
