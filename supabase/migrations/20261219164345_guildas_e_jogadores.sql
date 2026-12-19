-- US-B01 · Guildas e Guardiões no banco / US-B02 · Convites (tabelas)
-- Guildas, perfis de Guardião, vínculo Guardião × guilda (com papel), convites e jogadores.
-- RLS em todas as tabelas: só quem tem vínculo com a guilda (familia_id) lê ou altera.

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------

create type public.papel_guardiao as enum ('mae', 'pai', 'avo', 'tio', 'professor', 'outro');
create type public.faixa_idade    as enum ('6_8', '9_10', '11_13', '14_18');
create type public.status_convite as enum ('pendente', 'aceito', 'recusado', 'cancelado');
create type public.estilo_heroi   as enum ('fofo', 'radical');
create type public.modo_entrada   as enum ('figuras', 'pin');

-- ---------------------------------------------------------------------------
-- Tabelas
-- ---------------------------------------------------------------------------

create table public.guardioes (
  id        uuid primary key references auth.users (id) on delete cascade,
  nome      text not null check (char_length(trim(nome)) between 1 and 80),
  criado_em timestamptz not null default now()
);
comment on table public.guardioes is 'Perfil público do Guardião (nome), visível para quem divide guilda com ele.';

create table public.guildas (
  id         uuid primary key default gen_random_uuid(),
  nome       text not null check (char_length(trim(nome)) between 1 and 60),
  criado_por uuid references auth.users (id) on delete set null default auth.uid(),
  criado_em  timestamptz not null default now()
);
comment on table public.guildas is 'A família no app. O id é o familia_id das demais tabelas.';

create table public.guardioes_guildas (
  familia_id uuid not null references public.guildas (id) on delete cascade,
  usuario_id uuid not null references auth.users (id) on delete cascade,
  papel      public.papel_guardiao not null,
  criado_em  timestamptz not null default now(),
  primary key (familia_id, usuario_id)
);
create index guardioes_guildas_usuario_idx on public.guardioes_guildas (usuario_id);
comment on table public.guardioes_guildas is 'Vínculo Guardião × guilda. Todos os Guardiões têm as mesmas permissões; o papel é só rótulo.';

create table public.convites (
  id            uuid primary key default gen_random_uuid(),
  familia_id    uuid not null references public.guildas (id) on delete cascade,
  email         text not null check (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  papel         public.papel_guardiao not null,
  codigo        text not null unique,
  token         uuid not null unique default gen_random_uuid(),
  status        public.status_convite not null default 'pendente',
  convidado_por uuid references auth.users (id) on delete set null default auth.uid(),
  expira_em     timestamptz not null default (now() + interval '7 days'),
  respondido_em timestamptz,
  criado_em     timestamptz not null default now()
);
create unique index convites_um_pendente_por_email
  on public.convites (familia_id, email) where status = 'pendente';
create index convites_email_idx on public.convites (email);
comment on table public.convites is 'Convite de Guardião: vale 7 dias, só para o e-mail convidado (US-B02).';

create table public.jogadores (
  id           uuid primary key default gen_random_uuid(),
  familia_id   uuid not null references public.guildas (id) on delete cascade,
  nome         text not null check (char_length(trim(nome)) between 1 and 40),
  faixa_idade  public.faixa_idade not null,
  versao       text not null generated always as (
                 case when faixa_idade in ('6_8', '9_10') then 'kid' else 'teen' end
               ) stored,
  estilo_heroi public.estilo_heroi not null,
  modo_entrada public.modo_entrada not null,
  criado_por   uuid references auth.users (id) on delete set null default auth.uid(),
  criado_em    timestamptz not null default now()
);
create index jogadores_familia_idx on public.jogadores (familia_id);
comment on table public.jogadores is 'Jogador: só nome e faixa de idade, nunca data de nascimento (LGPD). Pertence a uma guilda só.';
comment on column public.jogadores.versao is 'kid (até 10, Faísca) ou teen (11+, Brasa). Derivada da faixa.';

-- ---------------------------------------------------------------------------
-- Funções auxiliares
-- ---------------------------------------------------------------------------

-- Usada pelas políticas. security definer para não cair em recursão no RLS de guardioes_guildas.
create function public.eh_guardiao(p_familia_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.guardioes_guildas
    where familia_id = p_familia_id
      and usuario_id = (select auth.uid())
  );
$$;
revoke execute on function public.eh_guardiao(uuid) from public, anon;
grant execute on function public.eh_guardiao(uuid) to authenticated;

-- Código de 6 caracteres sem letras ambíguas (sem I, O, 0, 1). 32 símbolos: sem viés no módulo.
create function public.gerar_codigo(p_tamanho int default 6)
returns text
language plpgsql
volatile
set search_path = ''
as $$
declare
  alfabeto constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(p_tamanho);
  resultado text := '';
begin
  for i in 0 .. p_tamanho - 1 loop
    resultado := resultado || substr(alfabeto, (get_byte(bytes, i) % 32) + 1, 1);
  end loop;
  return resultado;
end;
$$;
revoke execute on function public.gerar_codigo(int) from public, anon, authenticated;

alter table public.convites alter column codigo set default public.gerar_codigo(6);

-- ---------------------------------------------------------------------------
-- Gatilhos
-- ---------------------------------------------------------------------------

-- Cria o perfil do Guardião quando a conta nasce no Auth.
-- Contas marcadas como jogador (app_metadata.tipo = 'jogador', US-B07) não viram Guardião.
create function public.criar_perfil_guardiao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(new.raw_app_meta_data ->> 'tipo', '') = 'jogador' then
    return new;
  end if;

  insert into public.guardioes (id, nome)
  values (
    new.id,
    left(coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'nome'), ''),
      nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
      'Guardião'
    ), 80)
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger criar_perfil_guardiao
  after insert on auth.users
  for each row execute function public.criar_perfil_guardiao();

-- Uma guilda nunca fica sem Guardião. Exceção: a própria guilda está sendo apagada (cascade).
create function public.impedir_guilda_sem_guardiao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.guildas where id = old.familia_id)
     and not exists (
       select 1 from public.guardioes_guildas
       where familia_id = old.familia_id
         and usuario_id <> old.usuario_id
     )
  then
    raise exception 'A guilda não pode ficar sem Guardião: convide alguém ou exclua a guilda.'
      using errcode = 'P0001';
  end if;
  return old;
end;
$$;

create trigger impedir_guilda_sem_guardiao
  before delete on public.guardioes_guildas
  for each row execute function public.impedir_guilda_sem_guardiao();

-- E-mail do convite sempre em minúsculas e sem espaços.
create function public.normalizar_email_convite()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.email := lower(trim(new.email));
  return new;
end;
$$;

create trigger normalizar_email_convite
  before insert or update of email on public.convites
  for each row execute function public.normalizar_email_convite();

-- Estilo do herói e jeito de entrar vêm da faixa quando não informados; familia_id nunca muda.
create function public.preparar_jogador()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  eh_kid boolean := new.faixa_idade in ('6_8', '9_10');
begin
  if tg_op = 'UPDATE' and new.familia_id is distinct from old.familia_id then
    raise exception 'Um jogador pertence a uma guilda só: familia_id não pode mudar.'
      using errcode = 'P0001';
  end if;

  if tg_op = 'INSERT' then
    new.estilo_heroi := coalesce(new.estilo_heroi, case when eh_kid then 'fofo' else 'radical' end::public.estilo_heroi);
    new.modo_entrada := coalesce(new.modo_entrada, case when eh_kid then 'figuras' else 'pin' end::public.modo_entrada);
  end if;
  return new;
end;
$$;

create trigger preparar_jogador
  before insert or update on public.jogadores
  for each row execute function public.preparar_jogador();

-- ---------------------------------------------------------------------------
-- Permissões: anon não toca em nada; authenticated só nas colunas necessárias
-- ---------------------------------------------------------------------------

revoke all on public.guardioes, public.guildas, public.guardioes_guildas, public.convites, public.jogadores
  from anon, authenticated;

grant select, update (nome)                                             on public.guardioes         to authenticated;
grant select, update (nome)                                             on public.guildas           to authenticated;
grant select, update (papel), delete                                    on public.guardioes_guildas to authenticated;
grant select, insert (familia_id, email, papel), update (status)        on public.convites          to authenticated;
grant select, insert (familia_id, nome, faixa_idade, estilo_heroi, modo_entrada),
      update (nome, faixa_idade, estilo_heroi, modo_entrada), delete    on public.jogadores         to authenticated;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------

alter table public.guardioes         enable row level security;
alter table public.guildas           enable row level security;
alter table public.guardioes_guildas enable row level security;
alter table public.convites          enable row level security;
alter table public.jogadores         enable row level security;

-- guardioes: o próprio perfil e o de quem divide guilda comigo.
create policy guardioes_select on public.guardioes
  for select to authenticated
  using (
    id = (select auth.uid())
    or exists (
      select 1 from public.guardioes_guildas gg
      where gg.usuario_id = guardioes.id
        and public.eh_guardiao(gg.familia_id)
    )
  );

create policy guardioes_update on public.guardioes
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- guildas: criação fica para a RPC criar_guilda (próxima migration).
create policy guildas_select on public.guildas
  for select to authenticated
  using (public.eh_guardiao(id));

create policy guildas_update on public.guildas
  for update to authenticated
  using (public.eh_guardiao(id))
  with check (public.eh_guardiao(id));

-- guardioes_guildas: entrada só por RPC (criar guilda / aceitar convite).
create policy guardioes_guildas_select on public.guardioes_guildas
  for select to authenticated
  using (public.eh_guardiao(familia_id));

create policy guardioes_guildas_update on public.guardioes_guildas
  for update to authenticated
  using (usuario_id = (select auth.uid()))
  with check (usuario_id = (select auth.uid()));

create policy guardioes_guildas_delete on public.guardioes_guildas
  for delete to authenticated
  using (public.eh_guardiao(familia_id));

-- convites: Guardião da guilda ou o próprio convidado (para aparecer no seletor).
create policy convites_select on public.convites
  for select to authenticated
  using (
    public.eh_guardiao(familia_id)
    or email = lower((select auth.jwt()) ->> 'email')
  );

create policy convites_insert on public.convites
  for insert to authenticated
  with check (
    public.eh_guardiao(familia_id)
    and convidado_por = (select auth.uid())
  );

-- Guardião só cancela convite pendente. Aceitar e recusar serão RPCs.
create policy convites_cancelar on public.convites
  for update to authenticated
  using (public.eh_guardiao(familia_id) and status = 'pendente')
  with check (public.eh_guardiao(familia_id) and status = 'cancelado');

-- jogadores: CRUD pelo Guardião da guilda.
create policy jogadores_select on public.jogadores
  for select to authenticated
  using (public.eh_guardiao(familia_id));

create policy jogadores_insert on public.jogadores
  for insert to authenticated
  with check (public.eh_guardiao(familia_id));

create policy jogadores_update on public.jogadores
  for update to authenticated
  using (public.eh_guardiao(familia_id))
  with check (public.eh_guardiao(familia_id));

create policy jogadores_delete on public.jogadores
  for delete to authenticated
  using (public.eh_guardiao(familia_id));
