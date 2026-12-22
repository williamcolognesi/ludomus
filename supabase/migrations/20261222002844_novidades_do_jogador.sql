-- US-B13 · Novidades do jogador (o sino do app).
--
-- Como funciona:
--   1. As funções do jogo (aprovar e devolver na US-B03, loja na US-B05, chefe na US-B04) chamam
--      _criar_novidade na mesma transação: não existe devolução sem aviso.
--   2. O app lê minhas_novidades() e, ao abrir o sino, chama marcar_novidades_vistas(ids).
--   3. A rotina diária do Cron (US-B06) chama limpar_novidades().
--
-- A Dica do Guardião não fica aqui: ela é calculada das devoluções da missão (US-B03).

-- Para acrescentar um tipo em outra migration: alter type public.tipo_novidade add value '...';
create type public.tipo_novidade as enum ('missao_confirmada', 'missao_para_revisar');

create table public.novidades (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null references public.guildas (id) on delete cascade,
  jogador_id    uuid not null references public.jogadores (id) on delete cascade,
  tipo          public.tipo_novidade not null,
  referencia_id uuid,
  texto         text not null check (char_length(trim(texto)) between 1 and 500),
  criado_em     timestamptz not null default now(),
  vista_em      timestamptz
);
create index novidades_jogador_idx on public.novidades (jogador_id, criado_em desc);
create index novidades_guilda_idx on public.novidades (guilda_id);
comment on table public.novidades is 'Avisos do sino do jogador. Separada dos alertas do Guardião (US-B08).';
comment on column public.novidades.referencia_id is 'Missão, pedido ou chefe de que a novidade fala, conforme o tipo. Sem chave estrangeira.';

-- ---------------------------------------------------------------------------
-- Permissões e RLS: só leitura. Gravar e marcar como vista é pelas funções abaixo.
-- ---------------------------------------------------------------------------
revoke all on public.novidades from anon, authenticated;
grant select on public.novidades to authenticated;
alter table public.novidades enable row level security;

create policy novidades_select_jogador on public.novidades
  for select to authenticated
  using (jogador_id = (select public.meu_jogador_id()));

create policy novidades_select_guardiao on public.novidades
  for select to authenticated
  using (public.eh_guardiao(guilda_id));

-- ---------------------------------------------------------------------------
-- Funções
-- ---------------------------------------------------------------------------

-- Interna: chamada pelas funções do jogo. A guilda vem do jogador, para nunca divergir.
create function public._criar_novidade(
  p_jogador_id uuid, p_tipo public.tipo_novidade, p_texto text, p_referencia_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  insert into public.novidades (guilda_id, jogador_id, tipo, texto, referencia_id)
  select j.guilda_id, j.id, p_tipo, p_texto, p_referencia_id
  from public.jogadores j where j.id = p_jogador_id
  returning id into v_id;
  if v_id is null then
    perform public._erro('jogador_nao_encontrado', 'Este jogador não existe.');
  end if;
  return v_id;
end;
$$;
revoke execute on function public._criar_novidade(uuid, public.tipo_novidade, text, uuid) from public, anon, authenticated;

-- O sino: os últimos 7 dias e qualquer novidade ainda não vista. Vazio para Guardiões.
create function public.minhas_novidades()
returns setof public.novidades
language sql
stable
set search_path = ''
as $$
  select * from public.novidades
  where jogador_id = (select public.meu_jogador_id())
    and (vista_em is null or criado_em > now() - interval '7 days')
  order by criado_em desc, id;
$$;
revoke execute on function public.minhas_novidades() from public, anon;
grant execute on function public.minhas_novidades() to authenticated;

-- Marca como vistas só as novidades do próprio jogador e devolve quantas mudaram.
-- Ids de outro jogador ou já vistos são ignorados (repetir não muda a data).
create function public.marcar_novidades_vistas(p_ids uuid[])
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int;
begin
  update public.novidades
    set vista_em = now()
    where id = any (p_ids)
      and jogador_id = public.meu_jogador_id()
      and vista_em is null;
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
revoke execute on function public.marcar_novidades_vistas(uuid[]) from public, anon;
grant execute on function public.marcar_novidades_vistas(uuid[]) to authenticated;

-- Rotina diária: apaga as vistas há mais de 7 dias e as não vistas com mais de 30. Idempotente.
create function public.limpar_novidades()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int;
begin
  delete from public.novidades
    where vista_em < now() - interval '7 days'
       or (vista_em is null and criado_em < now() - interval '30 days');
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
revoke execute on function public.limpar_novidades() from public, anon, authenticated;
grant execute on function public.limpar_novidades() to service_role;
