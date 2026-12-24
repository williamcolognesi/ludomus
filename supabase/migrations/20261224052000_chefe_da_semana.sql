-- US-B04 · Chefe da semana e baú
--
-- Um chefe por jogador e por semana, em rodízio de 4: vale o próximo cuja habilidade tem 3 missões ou mais.
-- A rotina de domingo escolhe o da semana seguinte. Quem está sem chefe (cadastro no meio da semana ou semana de
-- descanso) ganha um assim que uma habilidade chegar a 3 missões no resto da semana, na hora em que a missão é salva.
-- Vida: 80% das missões da habilidade na semana, para cima, de 3 a 10, recalculada quando entra ou sai missão.
-- A vida nunca passa do número de missões (com 2, é 2).
-- Troca: sem nenhuma missão e sem dano, o chefe sai e não volta na mesma semana. O próximo do rodízio com 3
-- missões aparece na hora; sem nenhum, fica sem chefe. A semana seguinte continua a partir do chefe novo.
-- O dano já feito continua. Se a vida ficar igual ou menor que o dano, o chefe é derrotado, e derrotado não volta.
-- Cada missão da habilidade tira 1 de vida no envio, no dia em que a criança fez (contou_em): devolver não
-- devolve a vida e refazer não tira de novo.
-- Não derrotou até domingo: o chefe vai embora, sem tirar nada. A vida e o dano ficam gravados na semana, e é a
-- data que diz que ele foi embora.
-- Baú: sempre 5 estrelas, sem sorteio. Espera sem prazo até o jogador abrir.
--
-- definir_chefes    escolhe o chefe da semana de cada jogador (rotina; idempotente)
-- chefe_da_semana   o que o app e o painel mostram, sem calcular
-- conta_para_chefe  campo calculado da missão: mostrar "conta para o chefe"
-- marcar_chefe_visto  o app chama ao mostrar o chefe; numa troca no mesmo dia, Novidades avisa "Novo chefe"
-- abrir_bau         credita as 5 estrelas uma vez só
--
-- Erro novo: bau_nao_encontrado

-- ---------------------------------------------------------------------------
-- Os 4 chefes (dado de referência, igual para todas as guildas)
-- ---------------------------------------------------------------------------
create table public.chefes (
  codigo          text primary key,
  nome            text not null,
  artigo          text not null check (artigo in ('o', 'a')),
  ordem           smallint not null unique,
  habilidade_kid  text not null references public.habilidades (codigo),
  habilidade_teen text not null references public.habilidades (codigo)
);
comment on table public.chefes is 'Os 4 chefes na ordem do rodízio e a habilidade de cada um por faixa.';

insert into public.chefes (codigo, nome, artigo, ordem, habilidade_kid, habilidade_teen) values
  ('cogumelo', 'Cogumelo do Depois',  'o', 1, 'cuidado',     'organizacao'),
  ('monstro',  'Monstro da Bagunça',  'o', 2, 'organizacao', 'organizacao'),
  ('sofa',     'Sofá Gigante',        'o', 3, 'cuidado',     'cuidado'),
  ('nuvem',    'Nuvem da Distração',  'a', 4, 'estudos',     'estudos');

-- ---------------------------------------------------------------------------
-- O chefe de cada jogador em cada semana
-- ---------------------------------------------------------------------------
create table public.chefes_semana (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null,
  jogador_id    uuid not null,
  semana        date not null check (extract(isodow from semana) = 1),
  chefe         text references public.chefes (codigo),
  habilidade    text references public.habilidades (codigo),
  desde         date,
  missoes       int check (missoes >= 0),
  vida_total    int check (vida_total between 1 and 10),
  dano          int not null default 0 check (dano >= 0),
  sairam        text[] not null default '{}',
  visto_em      timestamptz,
  derrotado_em  timestamptz,
  bau_aberto_em timestamptz,
  criado_em     timestamptz not null default now(),
  unique (jogador_id, semana),
  unique (id, jogador_id),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint chefes_semana_descanso_check check (
    num_nonnulls(chefe, habilidade, desde, missoes, vida_total) in (0, 5)
    and (chefe is not null or derrotado_em is null)),
  constraint chefes_semana_desde_check check (desde between semana and semana + 6),
  constraint chefes_semana_bau_check check (bau_aberto_em is null or derrotado_em is not null)
);
create index chefes_semana_guilda_idx on public.chefes_semana (guilda_id);
comment on table public.chefes_semana is 'Chefe da semana de cada jogador. chefe nulo = semana de descanso.';
comment on column public.chefes_semana.desde is 'Dia em que o chefe apareceu: segunda ou, no meio da semana, o dia do cadastro. Só contam as missões daí em diante.';
comment on column public.chefes_semana.sairam is 'Chefes que saíram nesta semana porque ficaram sem missões, na ordem. Não voltam na mesma semana.';
comment on column public.chefes_semana.visto_em is 'Última vez que o jogador viu o chefe atual (ou o que acabou de sair).';
comment on column public.chefes_semana.missoes is 'Missões da habilidade na semana, de "desde" até domingo. A vida é 80% delas.';

alter table public.chefes        enable row level security;
alter table public.chefes_semana enable row level security;
revoke all on public.chefes, public.chefes_semana from anon, authenticated;
grant select on public.chefes, public.chefes_semana to authenticated;
grant select, insert, update, delete on public.chefes, public.chefes_semana to service_role;

create policy chefes_select on public.chefes
  for select to authenticated
  using (true);
create policy chefes_semana_select on public.chefes_semana
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

-- ---------------------------------------------------------------------------
-- As 5 estrelas do baú no extrato
-- ---------------------------------------------------------------------------
alter table public.lancamentos_estrelas
  add column chefe_semana_id uuid unique,
  add foreign key (chefe_semana_id, jogador_id) references public.chefes_semana (id, jogador_id) on delete cascade,
  add constraint lancamentos_estrelas_chefe_check check (
    (tipo = 'chefe') = (chefe_semana_id is not null) and (tipo <> 'chefe' or valor = 5));

-- ---------------------------------------------------------------------------
-- Conferir o chefe
-- ---------------------------------------------------------------------------
-- Faz o chefe aparecer para quem está sem, acerta a vida com as missões da semana e marca a derrota.
-- Chamada sempre que uma missão é salva, removida ou feita. Rodar de novo não muda nada.
create function public._conferir_chefe(p_jogador_id uuid, p_semana date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c        public.chefes_semana;
  v_desde  date := greatest(p_semana, public.hoje_sp());
  v_ultimo smallint;
  v_visto  timestamptz;
begin
  -- Duas missões enviadas ao mesmo tempo: a segunda espera e enxerga a primeira.
  perform pg_advisory_xact_lock(hashtextextended('chefe:' || p_jogador_id::text, 0));

  select * into c from public.chefes_semana where jogador_id = p_jogador_id and semana = p_semana;
  if c.derrotado_em is not null then
    return;
  end if;

  -- Não sobrou missão da habilidade e a criança ainda não tirou vida: o chefe sai, e pode vir o próximo.
  if c.chefe is not null and not exists (
    select 1 from public.missoes_dia o
     where o.jogador_id = c.jogador_id and o.habilidade = c.habilidade
       and (o.data between c.desde and c.semana + 6 or o.contou_em between c.desde and c.semana + 6)
  ) then
    update public.chefes_semana
       set chefe = null, habilidade = null, desde = null, missoes = null, vida_total = null, dano = 0,
           sairam = sairam || c.chefe
     where id = c.id
    returning * into c;
  end if;

  if c.chefe is null then
    -- Semana que já passou não ganha chefe.
    if p_semana + 6 < v_desde then
      return;
    end if;
    -- O rodízio segue de quem saiu nesta semana ou, sem troca, do último chefe que veio.
    -- A semana de descanso não gasta a vez de ninguém.
    if cardinality(c.sairam) > 0 then
      select k.ordem into v_ultimo from public.chefes k where k.codigo = c.sairam[cardinality(c.sairam)];
    else
      select k.ordem into v_ultimo
        from public.chefes_semana s join public.chefes k on k.codigo = s.chefe
       where s.jogador_id = p_jogador_id and s.semana < p_semana
       order by s.semana desc limit 1;
    end if;
    v_visto := c.visto_em;

    insert into public.chefes_semana as t (guilda_id, jogador_id, semana, chefe, habilidade, desde, missoes, vida_total)
    select j.guilda_id, j.id, p_semana, k.codigo, h.habilidade, v_desde, q.missoes, 3
      from public.jogadores j
      cross join public.chefes k
      cross join lateral (select case j.versao when 'kid' then k.habilidade_kid else k.habilidade_teen end as habilidade) h
      cross join lateral (
        select count(*)::int as missoes from public.missoes_dia o
         where o.jogador_id = j.id and o.habilidade = h.habilidade and o.data between v_desde and p_semana + 6
      ) q
     where j.id = p_jogador_id and q.missoes >= 3 and k.codigo <> all (coalesce(c.sairam, '{}'))
     order by (k.ordem <= coalesce(v_ultimo, 0)), k.ordem
     limit 1
    on conflict (jogador_id, semana) do update
       set chefe = excluded.chefe, habilidade = excluded.habilidade, desde = excluded.desde,
           missoes = excluded.missoes, vida_total = excluded.vida_total,
           visto_em = null
    returning t.* into c;
    if not found then
      return;
    end if;

    -- O jogador viu hoje o chefe que saiu: conta que mudou.
    if cardinality(c.sairam) > 0 and (v_visto at time zone 'America/Sao_Paulo')::date = public.hoje_sp() then
      perform public._criar_novidade(c.jogador_id, 'chefe_novo',
        (select 'Novo chefe: ' || nome from public.chefes where codigo = c.chefe), c.id);
    end if;
  end if;

  select count(*) filter (where o.data between c.desde and c.semana + 6),
         count(*) filter (where o.contou_em between c.desde and c.semana + 6)
    into c.missoes, c.dano
    from public.missoes_dia o
   where o.jogador_id = c.jogador_id and o.habilidade = c.habilidade;
  -- O mínimo de 3 é para o chefe aparecer; depois, a vida nunca passa do número de missões.
  c.vida_total := greatest(1, least(10, c.missoes, greatest(3, ceil(c.missoes * 0.8)::int)));

  update public.chefes_semana
     set missoes = c.missoes, dano = c.dano, vida_total = c.vida_total,
         derrotado_em = case when c.dano >= c.vida_total then now() end
   where id = c.id;

  if c.dano >= c.vida_total then
    perform public._criar_novidade(c.jogador_id, 'chefe_vencido',
      (select 'Você venceu ' || artigo || ' ' || nome || '! O baú com 5 estrelas está esperando você.'
         from public.chefes where codigo = c.chefe), c.id);
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Definir o chefe da semana
-- ---------------------------------------------------------------------------
-- Roda depois de gerar as missões da semana. Quem ficar sem chefe entra em semana de descanso.
-- Quem já tem a semana definida não muda.
create function public.definir_chefes(p_semana date)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  j       record;
  v_total int := 0;
begin
  if p_semana is null or extract(isodow from p_semana) <> 1 then
    perform public._erro('data_nao_e_segunda', 'A semana começa na segunda-feira.');
  end if;

  for j in
    select id, guilda_id from public.jogadores x
     where not exists (select 1 from public.chefes_semana s where s.jogador_id = x.id and s.semana = p_semana)
     order by id
  loop
    perform public._conferir_chefe(j.id, p_semana);
    insert into public.chefes_semana (guilda_id, jogador_id, semana) values (j.guilda_id, j.id, p_semana)
    on conflict (jogador_id, semana) do nothing;
    v_total := v_total + 1;
  end loop;
  return v_total;
end;
$$;

-- ---------------------------------------------------------------------------
-- Leitura
-- ---------------------------------------------------------------------------
-- situacao: 'ativo', 'derrotado', 'foi_embora' (só em semana que passou) ou 'descanso'.
-- vez: quantas vezes este chefe já veio para o jogador, contando esta (muda a cor do desenho).
-- 'descanso' = sem chefe por enquanto; ele aparece quando uma habilidade tiver 3 missões no resto da semana.
-- missoes subiu desde a última vez que o app mostrou: "+2 missões de Cuidado: o chefe ficou mais forte!".
create function public.chefe_da_semana(p_jogador_id uuid, p_semana date default null)
returns table (id uuid, semana date, situacao text, chefe text, nome text, habilidade text, missoes int,
               vida int, vida_total int, vez int, bau_aberto boolean)
language sql
stable
security invoker
set search_path = ''
as $$
  with s as (select public.inicio_semana(coalesce(p_semana, public.hoje_sp())) as semana)
  select c.id, s.semana,
         case when c.chefe is null then 'descanso'
              when c.derrotado_em is not null then 'derrotado'
              when s.semana + 6 < public.hoje_sp() then 'foi_embora'
              else 'ativo' end,
         c.chefe, k.nome, c.habilidade, c.missoes,
         case when c.derrotado_em is not null then 0 else c.vida_total - c.dano end,
         c.vida_total,
         case when c.chefe is not null then (
           select count(*)::int from public.chefes_semana a
            where a.jogador_id = c.jogador_id and a.chefe = c.chefe and a.semana <= c.semana) end,
         c.bau_aberto_em is not null
    from public.jogadores j
    cross join s
    left join public.chefes_semana c on c.jogador_id = j.id and c.semana = s.semana
    left join public.chefes k on k.codigo = c.chefe
   where j.id = p_jogador_id;
$$;

-- Campo calculado da API: select=*,conta_para_chefe. Fazer esta missão hoje tira vida do chefe?
create function public.conta_para_chefe(o public.missoes_dia)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select o.contou_em is null and o.status = 'pendente' and not public._encerrada(o, public.hoje_sp())
     and exists (
       select 1 from public.chefes_semana c
        where c.jogador_id = o.jogador_id and c.habilidade = o.habilidade and c.derrotado_em is null
          and c.semana = public.inicio_semana(greatest(o.data, public.hoje_sp())));
$$;

-- ---------------------------------------------------------------------------
-- Chefe visto
-- ---------------------------------------------------------------------------
-- O app chama ao mostrar o card do chefe. Repetir não tem problema; sem chefe, não faz nada.
create function public.marcar_chefe_visto(p_chefe_semana_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.chefes_semana set visto_em = now()
   where id = p_chefe_semana_id and jogador_id = public.meu_jogador_id() and chefe is not null;
$$;

-- ---------------------------------------------------------------------------
-- Abrir o baú
-- ---------------------------------------------------------------------------
-- Devolve quantas estrelas entraram agora: 5, ou 0 se já estava aberto (tocar duas vezes não é erro).
create function public.abrir_bau(p_chefe_semana_id uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  c         public.chefes_semana;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode abrir o baú.');
  end if;
  select * into c from public.chefes_semana
   where id = p_chefe_semana_id and jogador_id = v_jogador and derrotado_em is not null
     for update;
  if not found then
    perform public._erro('bau_nao_encontrado', 'Esse baú ainda não apareceu. Vença o chefe para abrir!');
  end if;
  if c.bau_aberto_em is not null then
    return 0;
  end if;

  update public.chefes_semana set bau_aberto_em = now() where id = c.id;
  insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, chefe_semana_id)
  values (c.guilda_id, c.jogador_id, 5, 'chefe', c.id);
  return 5;
end;
$$;

revoke execute on function public._conferir_chefe(uuid, date), public.definir_chefes(date),
  public.chefe_da_semana(uuid, date), public.conta_para_chefe(public.missoes_dia), public.marcar_chefe_visto(uuid), public.abrir_bau(uuid)
  from public, anon, authenticated;
grant execute on function public.definir_chefes(date) to service_role;
grant execute on function public.chefe_da_semana(uuid, date), public.conta_para_chefe(public.missoes_dia)
  to authenticated, service_role;
grant execute on function public.marcar_chefe_visto(uuid), public.abrir_bau(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Rotina semanal: as missões e, em seguida, o chefe
-- ---------------------------------------------------------------------------
create or replace function public.rotina_semanal()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hoje    date := public.hoje_sp();
  v_semana  date := public.inicio_semana(v_hoje);
  v_total   int := 0;
begin
  if not exists (select 1 from public.semanas_geradas where semana = v_semana) then
    v_total := v_total + public.gerar_semana(v_semana);
    perform public.definir_chefes(v_semana);
  end if;
  if extract(isodow from v_hoje) = 7 then
    v_total := v_total + public.gerar_semana(v_semana + 7);
    perform public.definir_chefes(v_semana + 7);
  end if;
  return v_total;
end;
$$;

-- ---------------------------------------------------------------------------
-- Funções que mexem na semana: iguais às anteriores, mais a conferência do chefe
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
  perform public._conferir_chefe(j, public.inicio_semana(public.hoje_sp()))
     from (select distinct unnest(v_conferir) as j order by j) x;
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
  perform public._conferir_chefe(mj.jogador_id, public.inicio_semana(public.hoje_sp()))
     from public.missoes_jogadores mj where mj.missao_id = p_missao_id order by mj.jogador_id;
end;
$$;

create or replace function public.concluir_missao(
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
    perform public._conferir_chefe(o.jogador_id, public.inicio_semana(v_dia));
  end if;

  return v_status;
end;
$$;
