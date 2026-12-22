-- US-B03 · Base das missões
-- Habilidades, tipos das missões, datas no fuso de São Paulo, XP por dificuldade e sessão do jogador.
--
-- Sessão do jogador: um usuário do Auth com app_metadata {"tipo":"jogador","jogador_id":"<uuid>"}.
-- O app_metadata só é escrito pelo servidor (a US-B07 emite essa sessão pela Edge Function de QR e PIN).

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------
create type public.dificuldade_missao as enum ('facil', 'media', 'dificil', 'desafio');
create type public.confirmacao_missao as enum ('na_hora', 'guardiao', 'foto', 'frase', 'audio');
create type public.periodo_dia        as enum ('manha', 'tarde', 'noite');
create type public.repeticao_missao   as enum ('uma_vez', 'todo_dia', 'dias_semana');
create type public.status_ocorrencia  as enum ('pendente', 'aguardando', 'devolvida', 'concluida');
create type public.tipo_lancamento    as enum ('missao');

-- ---------------------------------------------------------------------------
-- Habilidades (dado de referência, igual para todas as guildas)
-- ---------------------------------------------------------------------------
create table public.habilidades (
  codigo    text primary key,
  nome_kid  text not null,
  nome_teen text not null,
  ordem     smallint not null unique
);
comment on table public.habilidades is 'As 3 habilidades. O XP soma aqui; o chefe da semana usa uma delas. Nome muda com a faixa.';

insert into public.habilidades (codigo, nome_kid, nome_teen, ordem) values
  ('cuidado',     'Cuidado',     'Vigor',     1),
  ('organizacao', 'Organização', 'Ordem',     2),
  ('estudos',     'Estudos',     'Intelecto', 3);

alter table public.habilidades enable row level security;
revoke all on public.habilidades from anon, authenticated;
grant select on public.habilidades to authenticated;
grant select, insert, update, delete on public.habilidades to service_role;

create policy habilidades_select on public.habilidades
  for select to authenticated
  using (true);

-- ---------------------------------------------------------------------------
-- Datas e XP
-- ---------------------------------------------------------------------------

-- O "dia" do jogo é sempre o de São Paulo. O fuso fica só aqui.
create function public.hoje_sp()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'America/Sao_Paulo')::date;
$$;

-- Segunda-feira da semana da data (semana de segunda a domingo).
create function public.inicio_semana(p_data date)
returns date
language sql
immutable
set search_path = ''
as $$
  select p_data - ((extract(isodow from p_data)::int - 1));
$$;

create function public.xp_da_dificuldade(p public.dificuldade_missao)
returns int
language sql
immutable
set search_path = ''
as $$
  select case p
    when 'facil'   then 10
    when 'media'   then 15
    when 'dificil' then 20
    when 'desafio' then 25
  end;
$$;

revoke execute on function public.hoje_sp(), public.inicio_semana(date),
  public.xp_da_dificuldade(public.dificuldade_missao) from public, anon;
grant execute on function public.hoje_sp(), public.inicio_semana(date),
  public.xp_da_dificuldade(public.dificuldade_missao) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Sessão do jogador
-- ---------------------------------------------------------------------------

-- Id do jogador da sessão, só se a conta é de jogador e o jogador existe. Senão, null.
create function public.meu_jogador_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select j.id
  from public.jogadores j
  where (auth.jwt() -> 'app_metadata' ->> 'tipo') = 'jogador'
    and (auth.jwt() -> 'app_metadata' ->> 'jogador_id')
          ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and j.id = (auth.jwt() -> 'app_metadata' ->> 'jogador_id')::uuid;
$$;

-- Guilda do jogador da sessão (null se não for jogador). Usada pelas políticas.
create function public._guilda_do_jogador()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select j.guilda_id from public.jogadores j where j.id = public.meu_jogador_id();
$$;

revoke execute on function public.meu_jogador_id(), public._guilda_do_jogador() from public, anon;
grant execute on function public.meu_jogador_id(), public._guilda_do_jogador() to authenticated;

-- O jogador lê o próprio perfil e o nome e o papel dos Guardiões da guilda dele ("Recado da Mãe").
create policy jogadores_select_jogador on public.jogadores
  for select to authenticated
  using (id = public.meu_jogador_id());

create policy guardioes_guildas_select_jogador on public.guardioes_guildas
  for select to authenticated
  using (guilda_id = public._guilda_do_jogador());

create policy guardioes_select_jogador on public.guardioes
  for select to authenticated
  using (exists (
    select 1 from public.guardioes_guildas gg
    where gg.usuario_id = guardioes.id
      and gg.guilda_id = public._guilda_do_jogador()
  ));
