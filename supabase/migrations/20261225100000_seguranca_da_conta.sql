-- US-B11 · Segurança da conta e dos aparelhos
-- 1. Sessão encerrada perde o acesso na hora (o passe do Auth valeria por até 1 hora).
-- 2. sair_de_todos_os_aparelhos().
-- 3. Cada entrada na conta fica registrada; aparelho novo entra na fila do e-mail de aviso.
-- Trocar a senha já encerra as outras sessões: o próprio Auth apaga, e o item 1 faz valer na hora.

-- ---------------------------------------------------------------------------
-- 1. Sessão encerrada não vale mais
-- ---------------------------------------------------------------------------

-- Todo passe do Auth traz o session_id. Passe sem ele não é de login (testes, serviço) e segue as outras regras.
create function public._sessao_ativa()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select nullif(auth.jwt() ->> 'session_id', '') is null
      or exists (select 1 from auth.sessions
                  where id = nullif(auth.jwt() ->> 'session_id', '')::uuid and user_id = auth.uid());
$$;
revoke execute on function public._sessao_ativa() from public, anon;
-- As políticas de RLS rodam como authenticated.
grant execute on function public._sessao_ativa() to authenticated;

create or replace function public.eh_guardiao(p_guilda_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.guardioes_guildas
    where guilda_id = p_guilda_id
      and usuario_id = (select auth.uid())
  ) and (select public._sessao_ativa());
$$;

create or replace function public._exigir_guardiao_logado()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    perform public._erro('nao_autenticado', 'Entre na sua conta para continuar.');
  end if;
  if not exists (select 1 from public.guardioes where id = v_uid) then
    perform public._erro('nao_e_guardiao_conta', 'Só contas de Guardião podem fazer isso.');
  end if;
  if not public._sessao_ativa() then
    perform public._erro('sessao_encerrada', 'Sua conta saiu deste aparelho. Entre de novo.');
  end if;
  return v_uid;
end;
$$;

create or replace function public.meu_email_confirmado()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select lower(email)
  from auth.users
  where id = (select auth.uid())
    and email is not null
    and email_confirmed_at is not null
    and public._sessao_ativa();
$$;

-- As políticas que olham só o dono da linha.
create policy guardioes_sessao_ativa on public.guardioes as restrictive
  for all to authenticated using ((select public._sessao_ativa()));
create policy guardioes_guildas_sessao_ativa on public.guardioes_guildas as restrictive
  for all to authenticated using ((select public._sessao_ativa()));
create policy alertas_lidos_sessao_ativa on public.alertas_lidos as restrictive
  for all to authenticated using ((select public._sessao_ativa()));

-- ---------------------------------------------------------------------------
-- 3. Entradas na conta e aparelhos conhecidos
-- ---------------------------------------------------------------------------

create table public.aparelhos_da_conta (
  id            uuid primary key default gen_random_uuid(),
  usuario_id    uuid not null references auth.users (id) on delete cascade,
  token_hash    text not null unique,
  criado_em     timestamptz not null default now(),
  ultimo_uso_em timestamptz not null default now()
);
create index aparelhos_da_conta_usuario_idx on public.aparelhos_da_conta (usuario_id);
comment on table public.aparelhos_da_conta is
  'Navegadores e celulares onde a conta do Guardião já entrou. O token fica só no aparelho; aqui vai o hash.';

create table public.entradas_da_conta (
  sessao_id    uuid primary key,
  usuario_id   uuid not null references auth.users (id) on delete cascade,
  navegador    text,
  nome         text check (char_length(nome) <= 60),
  criado_em    timestamptz not null default now(),
  conferida_em timestamptz,
  novo         boolean, -- nulo = o aparelho não disse quem é
  avisar       boolean not null,
  avisado_em   timestamptz
);
create index entradas_da_conta_usuario_idx on public.entradas_da_conta (usuario_id);
create index entradas_da_conta_avisar_idx on public.entradas_da_conta (criado_em) where avisar and avisado_em is null;
comment on table public.entradas_da_conta is
  'Um registro por entrada na conta. avisar = aparelho novo, ou que ainda não disse quem é. Guardado por 6 meses.';

alter table public.aparelhos_da_conta enable row level security;
alter table public.entradas_da_conta  enable row level security;
-- Sem política: nenhum cliente lê nem escreve. Tudo passa pelas funções.
revoke all on public.aparelhos_da_conta, public.entradas_da_conta from anon, authenticated;
grant select, insert, update, delete on public.aparelhos_da_conta, public.entradas_da_conta to service_role;

-- No servidor, para quem entra direto pela API também ficar registrado.
-- A entrada que cria a conta não avisa; as outras avisam até o aparelho provar que é conhecido.
create function public._registrar_entrada_da_conta()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.entradas_da_conta (sessao_id, usuario_id, navegador, avisar)
  select new.id, new.user_id, left(new.user_agent, 200),
         coalesce(u.created_at < now() - interval '1 day', true)
         or exists (select 1 from public.entradas_da_conta e where e.usuario_id = new.user_id)
    from auth.users u where u.id = new.user_id;
  return null;
exception when others then
  -- Um problema no registro nunca impede a pessoa de entrar.
  raise warning 'entrada da conta não registrada: %', sqlerrm;
  return null;
end;
$$;
create trigger registrar_entrada_da_conta
  after insert on auth.sessions
  for each row execute function public._registrar_entrada_da_conta();

-- App e web chamam logo depois do login, com o token guardado no aparelho (ou nulo).
-- Devolve o token para guardar: o mesmo, se já era conhecido, ou um novo.
create function public.registrar_entrada(p_token text default null, p_nome text default null)
returns table (token text, novo boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid     uuid := public._exigir_guardiao_logado();
  v_sessao  uuid := nullif(auth.jwt() ->> 'session_id', '')::uuid;
  v_nome    text := left(nullif(trim(p_nome), ''), 60);
  v_token   text;
  v_conhece boolean;
begin
  if v_sessao is null then
    perform public._erro('sessao_encerrada', 'Sua conta saiu deste aparelho. Entre de novo.');
  end if;
  update public.aparelhos_da_conta a set ultimo_uso_em = now()
   where a.usuario_id = v_uid and a.token_hash = public._hash_token(p_token);
  v_conhece := found;
  if v_conhece then
    v_token := p_token;
  else
    v_token := encode(extensions.gen_random_bytes(32), 'hex');
    insert into public.aparelhos_da_conta (usuario_id, token_hash) values (v_uid, public._hash_token(v_token));
  end if;
  -- Só a primeira conferência da sessão decide o aviso.
  update public.entradas_da_conta e
     set conferida_em = now(), nome = v_nome, novo = not v_conhece, avisar = e.avisar and not v_conhece
   where e.sessao_id = v_sessao and e.conferida_em is null;
  return query select v_token, not v_conhece;
end;
$$;

-- Fila do e-mail, para a Edge Function que envia. Quem não se identificou em 5 minutos também avisa.
-- Depois de 1 dia o aviso não ajuda mais.
create function public.entradas_para_avisar()
returns table (sessao_id uuid, email text, nome_do_guardiao text, aparelho text, navegador text, entrou_em timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select e.sessao_id, u.email::text, g.nome, e.nome, e.navegador, e.criado_em
    from public.entradas_da_conta e
    join auth.users u on u.id = e.usuario_id
    join public.guardioes g on g.id = e.usuario_id
   where e.avisar and e.avisado_em is null and u.email is not null
     and e.criado_em > now() - interval '1 day'
     and (e.conferida_em is not null or e.criado_em < now() - interval '5 minutes')
   order by e.criado_em, e.sessao_id
   limit 100;
$$;

create function public.marcar_entrada_avisada(p_sessao_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.entradas_da_conta set avisado_em = now() where sessao_id = p_sessao_id and avisado_em is null;
$$;

-- ---------------------------------------------------------------------------
-- 2. Sair de todos os aparelhos
-- ---------------------------------------------------------------------------

-- Encerra a conta em todo lugar, inclusive aqui. Os celulares "Só meu" saem das guildas;
-- o da família e os dos jogadores continuam conectados: nada é tirado do jogador.
create function public.sair_de_todos_os_aparelhos()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  update public.aparelhos set desconectado_em = now()
   where conectado_por = v_uid and uso = 'so_meu' and desconectado_em is null;
  -- Quem entrar de novo conta como aparelho novo.
  delete from public.aparelhos_da_conta where usuario_id = v_uid;
  delete from auth.sessions where user_id = v_uid;
end;
$$;

revoke execute on function public._registrar_entrada_da_conta(), public.entradas_para_avisar(),
  public.marcar_entrada_avisada(uuid) from public, anon, authenticated;
grant execute on function public.entradas_para_avisar(), public.marcar_entrada_avisada(uuid) to service_role;
revoke execute on function public.registrar_entrada(text, text), public.sair_de_todos_os_aparelhos() from public, anon;
grant execute on function public.registrar_entrada(text, text), public.sair_de_todos_os_aparelhos() to authenticated;

-- ---------------------------------------------------------------------------
-- A limpeza de 6 meses passa a incluir as entradas
-- ---------------------------------------------------------------------------

create or replace function public.apagar_dados_vencidos()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_corte     date := (public.hoje_sp() - interval '12 months')::date;
  v_desde     timestamptz := v_corte::timestamp at time zone 'America/Sao_Paulo';
  v_seguranca timestamptz := now() - interval '6 months';
  v_jogador   uuid;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('apagar_dados_vencidos', 0)) then
    return;
  end if;

  for v_jogador in
    select jogador_id from public.missoes_dia where data < v_corte
    union select jogador_id from public.pedidos_loja where resolvido_em < v_desde
  loop
    begin
      perform public._resumir_jogador(v_jogador, v_corte);
    exception when others then
      -- Um jogador com problema não apaga nada dele nem para os outros.
      raise warning 'guarda dos dados: jogador % ficou para a próxima: %', v_jogador, sqlerrm;
    end;
  end loop;

  delete from public.missoes m
   where (m.removida_em < v_desde or (m.repeticao = 'uma_vez' and m.data_unica < v_corte))
     and not exists (select 1 from public.missoes_dia o where o.missao_id = m.id);
  delete from public.recompensas r
   where r.removida_em < v_desde and not exists (select 1 from public.pedidos_loja p where p.recompensa_id = r.id);
  delete from public.sugestoes where respondido_em < v_desde;
  delete from public.novidades where criado_em < v_desde;
  delete from public.alertas
   where criado_em < v_desde and (not precisa or resolvido_em < v_desde);

  delete from public.historico_guilda where criado_em < now() - interval '30 days';

  delete from public.aparelhos where desconectado_em < v_seguranca;
  delete from public.codigos_conexao where criado_em < v_seguranca;
  delete from public.tentativas_acesso where atualizado_em < v_seguranca;
  delete from public.convites where status <> 'aceito' and coalesce(respondido_em, expira_em) < v_seguranca;
  delete from public.entradas_da_conta where criado_em < v_seguranca;
  delete from public.aparelhos_da_conta where ultimo_uso_em < v_seguranca;
  delete from auth.audit_log_entries where created_at < v_seguranca;
end;
$$;
