-- US-B03 · Tabelas de missões, ocorrências da semana e lançamentos de XP e moedas
--
-- missoes            o cadastro feito pelo Guardião (regra de repetição)
-- missoes_jogadores  para quem é a missão
-- missoes_dia        uma ocorrência por jogador e por dia, com a cópia dos valores daquele dia
-- semanas_geradas    até onde a geração das ocorrências já foi (controle interno)
-- lancamentos_*      extrato de moedas e XP: pontos são sempre lançamentos, nunca um saldo solto
--
-- Clientes só leem. Tudo que grava passa pelas funções (RPC) das próximas migrations.

-- ---------------------------------------------------------------------------
-- Apoio
-- ---------------------------------------------------------------------------

-- Até 6 etapas, cada uma com 1 a 80 caracteres.
create function public._etapas_validas(p_etapas text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_etapas is not null
     and coalesce(cardinality(p_etapas), 0) <= 6
     and not exists (
       select 1 from unnest(p_etapas) e
       where e is null or char_length(trim(e)) not between 1 and 80
     );
$$;
revoke execute on function public._etapas_validas(text[]) from public, anon, authenticated;
grant execute on function public._etapas_validas(text[]) to service_role;

-- Chave composta para as tabelas filhas garantirem que jogador e missão são da mesma guilda.
alter table public.jogadores add constraint jogadores_id_guilda_key unique (id, guilda_id);

-- ---------------------------------------------------------------------------
-- missoes
-- ---------------------------------------------------------------------------
create table public.missoes (
  id             uuid primary key default gen_random_uuid(),
  guilda_id      uuid not null references public.guildas (id) on delete cascade,
  titulo         text not null check (char_length(trim(titulo)) between 1 and 60),
  icone          text not null check (char_length(trim(icone)) between 1 and 30),
  habilidade     text not null default 'cuidado' references public.habilidades (codigo),
  dificuldade    public.dificuldade_missao not null default 'facil',
  moedas         int not null default 5 check (moedas between 0 and 1000),
  confirmacao    public.confirmacao_missao not null default 'na_hora',
  periodo        public.periodo_dia not null,
  horario        time,
  repeticao      public.repeticao_missao not null,
  dias_semana    smallint[],
  data_unica     date,
  etapas         text[] not null default '{}' check (public._etapas_validas(etapas)),
  minutos        int check (minutos between 1 and 240),
  removida_em    timestamptz,
  criado_por     uuid references auth.users (id) on delete set null default auth.uid(),
  criado_em      timestamptz not null default now(),
  atualizado_por uuid references auth.users (id) on delete set null,
  atualizado_em  timestamptz,
  unique (id, guilda_id),
  constraint missoes_dias_semana_check check (
    case when repeticao = 'dias_semana'
      then dias_semana is not null
       and cardinality(dias_semana) > 0
       and dias_semana <@ array[0, 1, 2, 3, 4, 5, 6]::smallint[]
      else dias_semana is null
    end),
  constraint missoes_data_unica_check check ((repeticao = 'uma_vez') = (data_unica is not null))
);
create index missoes_guilda_idx on public.missoes (guilda_id) where removida_em is null;
comment on table public.missoes is 'Cadastro da missão. Editar vale daqui para frente; remover só marca removida_em.';
comment on column public.missoes.dias_semana is '0 = domingo … 6 = sábado. Só em repeticao = dias_semana.';

-- ---------------------------------------------------------------------------
-- missoes_jogadores
-- ---------------------------------------------------------------------------
create table public.missoes_jogadores (
  missao_id  uuid not null,
  jogador_id uuid not null,
  guilda_id  uuid not null,
  primary key (missao_id, jogador_id),
  foreign key (missao_id, guilda_id)  references public.missoes (id, guilda_id) on delete cascade,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index missoes_jogadores_jogador_idx on public.missoes_jogadores (jogador_id);

-- ---------------------------------------------------------------------------
-- missoes_dia (ocorrências)
-- ---------------------------------------------------------------------------
create table public.missoes_dia (
  id               uuid primary key default gen_random_uuid(),
  guilda_id        uuid not null,
  missao_id        uuid not null,
  jogador_id       uuid not null,
  data             date not null,
  titulo           text not null,
  icone            text not null,
  habilidade       text not null references public.habilidades (codigo),
  periodo          public.periodo_dia not null,
  horario          time,
  confirmacao      public.confirmacao_missao not null,
  xp               int not null check (xp > 0),
  moedas           int not null check (moedas between 0 and 1000),
  status           public.status_ocorrencia not null default 'pendente',
  frase            text check (char_length(frase) <= 280),
  feita_em         timestamptz,
  aprovado_por     uuid references auth.users (id) on delete set null,
  aprovado_em      timestamptz,
  recado_aprovacao text check (char_length(recado_aprovacao) <= 280),
  devolvido_por    uuid references auth.users (id) on delete set null,
  devolvido_em     timestamptz,
  recado_devolucao text check (char_length(recado_devolucao) <= 280),
  criado_em        timestamptz not null default now(),
  unique (missao_id, jogador_id, data),
  foreign key (missao_id, guilda_id)  references public.missoes (id, guilda_id) on delete cascade,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index missoes_dia_jogador_data_idx on public.missoes_dia (jogador_id, data);
create index missoes_dia_aguardando_idx on public.missoes_dia (guilda_id) where status = 'aguardando';
comment on table public.missoes_dia is 'Ocorrência da missão num dia. "Para depois" = pendente com data < hoje, sem prazo.';

-- ---------------------------------------------------------------------------
-- semanas_geradas (controle interno, sem dado de família)
-- ---------------------------------------------------------------------------
create table public.semanas_geradas (
  semana    date primary key check (extract(isodow from semana) = 1),
  gerada_em timestamptz not null default now()
);
comment on table public.semanas_geradas is 'Segundas-feiras cujas ocorrências já foram geradas. Só o servidor lê.';

-- ---------------------------------------------------------------------------
-- Lançamentos
-- ---------------------------------------------------------------------------
create table public.lancamentos_moedas (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null,
  jogador_id    uuid not null,
  valor         int not null check (valor <> 0),
  tipo          public.tipo_lancamento not null,
  ocorrencia_id uuid references public.missoes_dia (id) on delete cascade,
  criado_por    uuid references auth.users (id) on delete set null,
  criado_em     timestamptz not null default now(),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint lancamentos_moedas_missao_check check (tipo <> 'missao' or (valor > 0 and ocorrencia_id is not null))
);
create unique index lancamentos_moedas_uma_por_ocorrencia
  on public.lancamentos_moedas (ocorrencia_id) where tipo = 'missao';
create index lancamentos_moedas_jogador_idx on public.lancamentos_moedas (jogador_id);
comment on table public.lancamentos_moedas is 'Extrato de moedas. O saldo é a soma; a mesma ocorrência credita uma vez só.';

create table public.lancamentos_xp (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null,
  jogador_id    uuid not null,
  habilidade    text not null references public.habilidades (codigo),
  xp            int not null check (xp > 0),
  ocorrencia_id uuid not null unique references public.missoes_dia (id) on delete cascade,
  criado_em     timestamptz not null default now(),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index lancamentos_xp_jogador_idx on public.lancamentos_xp (jogador_id);
comment on table public.lancamentos_xp is 'XP por habilidade. Só cresce.';

-- ---------------------------------------------------------------------------
-- Leituras calculadas
-- ---------------------------------------------------------------------------
create view public.xp_por_habilidade
with (security_invoker = true) as
  select j.id as jogador_id, j.guilda_id, h.codigo as habilidade, coalesce(sum(l.xp), 0)::int as xp_total
  from public.jogadores j
  cross join public.habilidades h
  left join public.lancamentos_xp l on l.jogador_id = j.id and l.habilidade = h.codigo
  group by j.id, j.guilda_id, h.codigo, h.ordem;
comment on view public.xp_por_habilidade is 'XP total de cada jogador em cada habilidade (0 quando ainda não tem).';

create function public.saldo_moedas(p_jogador_id uuid)
returns int
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(sum(valor), 0)::int from public.lancamentos_moedas where jogador_id = p_jogador_id;
$$;
revoke execute on function public.saldo_moedas(uuid) from public, anon;
grant execute on function public.saldo_moedas(uuid) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Permissões e RLS
-- ---------------------------------------------------------------------------
alter table public.missoes            enable row level security;
alter table public.missoes_jogadores  enable row level security;
alter table public.missoes_dia        enable row level security;
alter table public.semanas_geradas    enable row level security;
alter table public.lancamentos_moedas enable row level security;
alter table public.lancamentos_xp     enable row level security;

revoke all on public.missoes, public.missoes_jogadores, public.missoes_dia, public.semanas_geradas,
  public.lancamentos_moedas, public.lancamentos_xp, public.xp_por_habilidade from anon, authenticated;

grant select on public.missoes, public.missoes_jogadores, public.missoes_dia,
  public.lancamentos_moedas, public.lancamentos_xp, public.xp_por_habilidade to authenticated;

grant select, insert, update, delete on public.missoes, public.missoes_jogadores, public.missoes_dia,
  public.semanas_geradas, public.lancamentos_moedas, public.lancamentos_xp to service_role;
grant select on public.xp_por_habilidade to service_role;

create policy missoes_select on public.missoes
  for select to authenticated
  using (
    public.eh_guardiao(guilda_id)
    or exists (
      select 1 from public.missoes_jogadores mj
      where mj.missao_id = missoes.id and mj.jogador_id = public.meu_jogador_id()
    )
  );

create policy missoes_jogadores_select on public.missoes_jogadores
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

create policy missoes_dia_select on public.missoes_dia
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

create policy lancamentos_moedas_select on public.lancamentos_moedas
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

create policy lancamentos_xp_select on public.lancamentos_xp
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());
