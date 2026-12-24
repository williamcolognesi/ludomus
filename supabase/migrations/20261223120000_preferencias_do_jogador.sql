-- US-B14 · Preferências do jogador (acessibilidade).
--
-- Como funciona:
--   1. O painel (US-W08) grava direto na tabela: upsert por jogador_id. Só o Guardião da guilda.
--   2. O app recebe as preferências em jogadores_do_aparelho(), para a senha de figuras ou o PIN já
--      abrirem do jeito certo, e em minhas_preferencias() ao abrir e ao voltar do segundo plano.
--   3. Jogador sem linha usa o padrão. O padrão fica num lugar só: _preferencias_do_jogador().

create type public.tamanho_letra as enum ('padrao', 'grande', 'maior', 'maximo');
create type public.tipo_letra    as enum ('padrao', 'leituraFacil', 'dislexia');
create type public.tema_app      as enum ('claro', 'escuro');

create table public.preferencias_jogador (
  jogador_id      uuid primary key references public.jogadores (id) on delete cascade,
  guilda_id       uuid not null references public.guildas (id) on delete cascade,
  tamanho_letra   public.tamanho_letra not null default 'padrao',
  tipo_letra      public.tipo_letra not null default 'padrao',
  tema            public.tema_app not null default 'claro',
  alto_contraste  boolean not null default false,
  modo_simples    boolean not null default false,
  menos_movimento boolean not null default false,
  sons            boolean not null default true
);
create index preferencias_jogador_guilda_idx on public.preferencias_jogador (guilda_id);
comment on table public.preferencias_jogador is
  'Acessibilidade de cada jogador. Sem linha = padrão. O Guardião grava pelo painel; o jogador só lê.';
comment on column public.preferencias_jogador.guilda_id is
  'Sempre a guilda do jogador: o gatilho preenche e ignora o que o cliente mandar.';

-- A guilda vem do jogador, para o RLS conferir a guilda certa. security definer para achar o
-- jogador de outra guilda: assim o RLS recusa, em vez de a linha passar com a guilda errada.
create function public.preparar_preferencias_jogador()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.guilda_id := (select j.guilda_id from public.jogadores j where j.id = new.jogador_id);
  return new;
end;
$$;
revoke execute on function public.preparar_preferencias_jogador() from public, anon, authenticated;

create trigger preparar_preferencias_jogador
  before insert or update on public.preferencias_jogador
  for each row execute function public.preparar_preferencias_jogador();

-- ---------------------------------------------------------------------------
-- Permissões e RLS
-- ---------------------------------------------------------------------------
revoke all on public.preferencias_jogador from anon, authenticated;
-- Update na tabela inteira: o upsert do painel também regrava jogador_id e guilda_id.
grant select, insert, update on public.preferencias_jogador to authenticated;
grant select, insert, update, delete on public.preferencias_jogador to service_role;
alter table public.preferencias_jogador enable row level security;

create policy preferencias_jogador_select_guardiao on public.preferencias_jogador
  for select to authenticated
  using (public.eh_guardiao(guilda_id));

create policy preferencias_jogador_select_jogador on public.preferencias_jogador
  for select to authenticated
  using (jogador_id = (select public.meu_jogador_id()));

create policy preferencias_jogador_insert on public.preferencias_jogador
  for insert to authenticated
  with check (public.eh_guardiao(guilda_id));

create policy preferencias_jogador_update on public.preferencias_jogador
  for update to authenticated
  using (public.eh_guardiao(guilda_id))
  with check (public.eh_guardiao(guilda_id));

-- ---------------------------------------------------------------------------
-- Leitura pelo app
-- ---------------------------------------------------------------------------

-- Interna: as preferências salvas ou o padrão.
create function public._preferencias_do_jogador(p_jogador_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'tamanho_letra',   coalesce(p.tamanho_letra, 'padrao'),
    'tipo_letra',      coalesce(p.tipo_letra, 'padrao'),
    'tema',            coalesce(p.tema, 'claro'),
    'alto_contraste',  coalesce(p.alto_contraste, false),
    'modo_simples',    coalesce(p.modo_simples, false),
    'menos_movimento', coalesce(p.menos_movimento, false),
    'sons',            coalesce(p.sons, true)
  )
  from public.jogadores j
  left join public.preferencias_jogador p on p.jogador_id = j.id
  where j.id = p_jogador_id;
$$;
revoke execute on function public._preferencias_do_jogador(uuid) from public, anon, authenticated;

-- As preferências de quem está jogando. Nulo para Guardiões e para sessão que acabou.
create function public.minhas_preferencias()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public._preferencias_do_jogador(public.meu_jogador_id());
$$;
revoke execute on function public.minhas_preferencias() from public, anon;
grant execute on function public.minhas_preferencias() to authenticated;

-- "Quem vai jogar?" passa a trazer as preferências. Muda o retorno: precisa recriar a função.
drop function public.jogadores_do_aparelho(text);
create function public.jogadores_do_aparelho(p_token text)
returns table (id uuid, nome text, versao text, estilo_heroi public.estilo_heroi,
               modo_entrada public.modo_entrada, tem_segredo boolean, preferencias jsonb)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_aparelho public.aparelhos := public._aparelho_pelo_token(p_token);
begin
  return query
    select j.id, j.nome, j.versao, j.estilo_heroi, j.modo_entrada,
           exists (select 1 from public.credenciais_jogador cj
                   where cj.jogador_id = j.id and cj.segredo_hash is not null),
           public._preferencias_do_jogador(j.id)
    from public.jogadores j
    where j.guilda_id = v_aparelho.guilda_id
    order by j.nome;
end;
$$;
revoke execute on function public.jogadores_do_aparelho(text) from public, anon, authenticated;
grant execute on function public.jogadores_do_aparelho(text) to service_role;
