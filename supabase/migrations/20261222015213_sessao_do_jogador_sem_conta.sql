-- US-B07 / US-B11 · Sessão do jogador sem conta no Auth.
--
-- Só o Guardião tem conta. O jogador é ligado à guilda e entra por um aparelho conectado:
--   1. A Edge Function entrar-jogador chama entrar_jogador(), que confere figuras/PIN e abre a sessão.
--   2. A função assina um passe (JWT) de 1 hora com role = authenticated e sessao_id, sem sub:
--      auth.uid() é nulo, então nada que é de Guardião aceita o passe.
--   3. meu_jogador_id() acha o jogador pela sessão. Aparelho desconectado, saída ou outro jogador
--      entrando no mesmo aparelho valem na hora, mesmo com o passe ainda no prazo.
--   4. Com o app aberto, renovar-jogador estende a sessão. Depois de 1 hora sem renovar, pede
--      figuras/PIN de novo.
--
-- Erro novo (P0001): sessao_encerrada, a sessão acabou e o jogador precisa entrar de novo.

-- ---------------------------------------------------------------------------
-- Sai a conta interna do jogador
-- ---------------------------------------------------------------------------
drop trigger remover_perfil_guardiao_de_jogador on auth.users;
drop function public.remover_perfil_guardiao_de_jogador();
drop function public.vincular_conta_jogador(uuid, uuid);
drop function public.conferir_segredo_jogador(text, uuid, text);

-- ---------------------------------------------------------------------------
-- Sessões: no máximo uma por aparelho
-- ---------------------------------------------------------------------------
create table public.sessoes_jogador (
  aparelho_id uuid primary key references public.aparelhos (id) on delete cascade,
  id          uuid not null unique default gen_random_uuid(),
  guilda_id   uuid not null references public.guildas (id) on delete cascade,
  jogador_id  uuid not null references public.jogadores (id) on delete cascade,
  criado_em   timestamptz not null default now(),
  expira_em   timestamptz not null
);
create index sessoes_jogador_guilda_idx on public.sessoes_jogador (guilda_id);
create index sessoes_jogador_jogador_idx on public.sessoes_jogador (jogador_id);
comment on table public.sessoes_jogador is
  'Quem está jogando em cada aparelho. O passe do jogador leva o id daqui em sessao_id. Sem política: nenhum cliente lê.';

revoke all on public.sessoes_jogador from anon, authenticated;
alter table public.sessoes_jogador enable row level security;

-- ---------------------------------------------------------------------------
-- Quem é o jogador do passe (null para Guardiões e para sessão que acabou)
-- ---------------------------------------------------------------------------
create or replace function public.meu_jogador_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select s.jogador_id
  from public.sessoes_jogador s
  join public.aparelhos a on a.id = s.aparelho_id
  where s.id = (select nullif(auth.jwt() ->> 'sessao_id', '')::uuid)
    and s.expira_em > now()
    and a.desconectado_em is null;
$$;

alter table public.credenciais_jogador drop column usuario_id;
comment on table public.credenciais_jogador is
  'Figuras (até 10) ou PIN de 4 números (11+), só como hash bcrypt. O jogador não tem conta no Auth.';

-- ---------------------------------------------------------------------------
-- Entrar, renovar e sair
-- ---------------------------------------------------------------------------

-- Confere figuras/PIN num aparelho da guilda e abre a sessão. 5 erros seguidos bloqueiam por 1 minuto.
-- status: ok | segredo_errado | bloqueado | sem_segredo
create function public.entrar_jogador(p_token text, p_jogador_id uuid, p_segredo text)
returns table (status text, sessao_id uuid, expira_em timestamptz, bloqueado_ate timestamptz, tentativas_restantes int)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_aparelho public.aparelhos := public._aparelho_pelo_token(p_token);
  v_jogador  public.jogadores;
  v_hash     text;
  v_chave    text := 'jogador:' || p_jogador_id;
  v_bloq     timestamptz;
  v_segredo  text;
  v_sessao   public.sessoes_jogador;
  e          record;
begin
  select * into v_jogador from public.jogadores j
  where j.id = p_jogador_id and j.guilda_id = v_aparelho.guilda_id;
  if not found then
    perform public._erro('jogador_nao_encontrado', 'Este jogador não é da guilda deste celular.');
  end if;

  v_bloq := public._bloqueado_ate(v_chave);
  if v_bloq is not null then
    return query select 'bloqueado', null::uuid, null::timestamptz, v_bloq, 0;
    return;
  end if;

  select c.segredo_hash into v_hash from public.credenciais_jogador c where c.jogador_id = p_jogador_id;
  if v_hash is null then
    return query select 'sem_segredo', null::uuid, null::timestamptz, null::timestamptz, null::int;
    return;
  end if;

  v_segredo := coalesce(public._normalizar_segredo(v_jogador.modo_entrada, p_segredo), '');
  if v_hash <> extensions.crypt(v_segredo, v_hash) then
    select * into e from public._registrar_erro(v_chave, 5);
    return query select case when e.bloqueado_ate is null then 'segredo_errado' else 'bloqueado' end,
                        null::uuid, null::timestamptz, e.bloqueado_ate, e.restantes;
    return;
  end if;

  perform public._limpar_erros(v_chave);
  insert into public.sessoes_jogador as s (aparelho_id, guilda_id, jogador_id, expira_em)
  values (v_aparelho.id, v_aparelho.guilda_id, p_jogador_id, now() + interval '1 hour')
  on conflict (aparelho_id) do update
    set id = gen_random_uuid(), guilda_id = excluded.guilda_id, jogador_id = excluded.jogador_id,
        criado_em = now(), expira_em = excluded.expira_em
  returning s.* into v_sessao;
  return query select 'ok', v_sessao.id, v_sessao.expira_em, null::timestamptz, null::int;
end;
$$;
revoke execute on function public.entrar_jogador(text, uuid, text) from public, anon, authenticated;
grant execute on function public.entrar_jogador(text, uuid, text) to service_role;

-- Mais 1 hora para uma sessão ainda aberta neste aparelho.
create function public.renovar_sessao_jogador(p_token text, p_sessao_id uuid)
returns table (jogador_id uuid, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_aparelho public.aparelhos := public._aparelho_pelo_token(p_token);
  v_sessao   public.sessoes_jogador;
begin
  update public.sessoes_jogador s
    set expira_em = now() + interval '1 hour'
    where s.id = p_sessao_id and s.aparelho_id = v_aparelho.id and s.expira_em > now()
    returning s.* into v_sessao;
  if v_sessao.id is null then
    perform public._erro('sessao_encerrada', 'Entre de novo com suas figuras ou seu PIN.');
  end if;
  return query select v_sessao.jogador_id, v_sessao.expira_em;
end;
$$;
revoke execute on function public.renovar_sessao_jogador(text, uuid) from public, anon, authenticated;
grant execute on function public.renovar_sessao_jogador(text, uuid) to service_role;

-- O jogador sai: o passe deixa de valer na hora.
create function public.sair_jogador()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.sessoes_jogador
  where id = (select nullif(auth.jwt() ->> 'sessao_id', '')::uuid);
$$;
revoke execute on function public.sair_jogador() from public, anon;
grant execute on function public.sair_jogador() to authenticated;
