-- US-B02 · Convites / US-W04 · Criar guilda e entrar por convite
-- RPCs: criar_guilda, convidar_guardiao, reenviar_convite, cancelar_convite,
--       listar_meus_convites, aceitar_convite, recusar_convite.
--
-- Erros: errcode P0001 com uma chave estável na mensagem (ex.: 'convite_expirado'),
-- para app e web traduzirem. O texto para humanos vai em HINT.
--
--   nao_autenticado        sem login
--   nao_e_guardiao_conta   a conta não é de Guardião (ex.: sessão de jogador)
--   sem_permissao          não é Guardião da guilda
--   email_invalido         e-mail fora do formato
--   ja_e_guardiao          o e-mail já é Guardião dessa guilda
--   convite_ja_pendente    já há convite válido para esse e-mail nessa guilda
--   convite_nao_encontrado código, link ou id não existe (ou não é seu)
--   convite_nao_pendente   já foi aceito, recusado ou cancelado
--   convite_expirado       passou dos 7 dias
--   convite_de_outro_email o convite é para outro e-mail

-- ---------------------------------------------------------------------------
-- Convites passam a ser criados e alterados só pelas RPCs (com validação).
-- A leitura direta continua (Guardião da guilda e o próprio convidado).
-- ---------------------------------------------------------------------------
drop policy convites_insert   on public.convites;
drop policy convites_cancelar on public.convites;
revoke insert, update on public.convites from authenticated;

-- ---------------------------------------------------------------------------
-- Auxiliares internas (sem execute para clientes)
-- ---------------------------------------------------------------------------

create function public._erro(p_chave text, p_texto text)
returns void
language plpgsql
set search_path = ''
as $$
begin
  raise exception '%', p_chave using errcode = 'P0001', hint = p_texto;
end;
$$;
revoke execute on function public._erro(text, text) from public, anon, authenticated;

-- Garante login de Guardião e devolve o id.
create function public._exigir_guardiao_logado()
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
  return v_uid;
end;
$$;
revoke execute on function public._exigir_guardiao_logado() from public, anon, authenticated;

-- E-mail da conta logada, lido do Auth (não do cliente).
create function public._email_logado()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select lower(email) from auth.users where id = (select auth.uid());
$$;
revoke execute on function public._email_logado() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- criar_guilda: cria a guilda e o vínculo de quem chamou, numa transação só.
-- ---------------------------------------------------------------------------
create function public.criar_guilda(p_nome text, p_papel public.papel_guardiao)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_familia_id uuid;
begin
  insert into public.guildas (nome, criado_por)
  values (trim(p_nome), v_uid)
  returning id into v_familia_id;

  insert into public.guardioes_guildas (familia_id, usuario_id, papel)
  values (v_familia_id, v_uid, p_papel);

  return v_familia_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- convidar_guardiao: cria convite de 7 dias para um e-mail. Devolve código e token do link.
-- O envio do e-mail fica para uma Edge Function.
-- ---------------------------------------------------------------------------
create function public.convidar_guardiao(p_familia_id uuid, p_email text, p_papel public.papel_guardiao)
returns table (convite_id uuid, codigo text, token uuid, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_email text := lower(trim(p_email));
  v_pendente public.convites%rowtype;
  v_tentativa int := 0;
begin
  if not public.eh_guardiao(p_familia_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  if v_email is null or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    perform public._erro('email_invalido', 'Confira o e-mail digitado.');
  end if;

  if exists (
    select 1
    from public.guardioes_guildas gg
    join auth.users u on u.id = gg.usuario_id
    where gg.familia_id = p_familia_id and lower(u.email) = v_email
  ) then
    perform public._erro('ja_e_guardiao', 'Essa pessoa já é Guardiã desta guilda.');
  end if;

  select * into v_pendente
  from public.convites c
  where c.familia_id = p_familia_id and c.email = v_email and c.status = 'pendente'
  for update;

  if found then
    if v_pendente.expira_em > now() then
      perform public._erro('convite_ja_pendente', 'Já existe um convite esperando resposta. Use Reenviar.');
    end if;
    -- Convite vencido não bloqueia um novo.
    update public.convites c set status = 'cancelado', respondido_em = now() where c.id = v_pendente.id;
  end if;

  loop
    begin
      return query
        insert into public.convites as c (familia_id, email, papel, convidado_por)
        values (p_familia_id, v_email, p_papel, v_uid)
        returning c.id, c.codigo, c.token, c.expira_em;
      return;
    exception when unique_violation then
      -- Colisão rara do código de 6 caracteres: tenta de novo.
      v_tentativa := v_tentativa + 1;
      if v_tentativa >= 5 then
        raise;
      end if;
    end;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- reenviar_convite: novo código, novo link e mais 7 dias. Vale também para convite vencido.
-- ---------------------------------------------------------------------------
create function public.reenviar_convite(p_convite_id uuid)
returns table (convite_id uuid, codigo text, token uuid, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_convite public.convites%rowtype;
  v_tentativa int := 0;
begin
  perform public._exigir_guardiao_logado();

  select * into v_convite from public.convites c where c.id = p_convite_id for update;
  if not found or not public.eh_guardiao(v_convite.familia_id) then
    perform public._erro('convite_nao_encontrado', 'Convite não encontrado.');
  end if;
  if v_convite.status <> 'pendente' then
    perform public._erro('convite_nao_pendente', 'Este convite já foi respondido ou cancelado.');
  end if;

  loop
    begin
      return query
        update public.convites as c
        set codigo = public.gerar_codigo(6),
            token = gen_random_uuid(),
            expira_em = now() + interval '7 days'
        where c.id = p_convite_id
        returning c.id, c.codigo, c.token, c.expira_em;
      return;
    exception when unique_violation then
      v_tentativa := v_tentativa + 1;
      if v_tentativa >= 5 then
        raise;
      end if;
    end;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- cancelar_convite: só convite pendente, por Guardião da guilda.
-- ---------------------------------------------------------------------------
create function public.cancelar_convite(p_convite_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_convite public.convites%rowtype;
begin
  perform public._exigir_guardiao_logado();

  select * into v_convite from public.convites c where c.id = p_convite_id for update;
  if not found or not public.eh_guardiao(v_convite.familia_id) then
    perform public._erro('convite_nao_encontrado', 'Convite não encontrado.');
  end if;
  if v_convite.status <> 'pendente' then
    perform public._erro('convite_nao_pendente', 'Este convite já foi respondido ou cancelado.');
  end if;

  update public.convites c set status = 'cancelado', respondido_em = now() where c.id = p_convite_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- listar_meus_convites: convites válidos para o e-mail da conta logada,
-- com o nome da guilda e de quem convidou (para o seletor de guilda).
-- ---------------------------------------------------------------------------
create function public.listar_meus_convites()
returns table (
  convite_id uuid,
  familia_id uuid,
  guilda_nome text,
  papel public.papel_guardiao,
  convidado_por_nome text,
  expira_em timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_email text;
begin
  perform public._exigir_guardiao_logado();
  v_email := public._email_logado();

  return query
    select c.id, c.familia_id, g.nome, c.papel, coalesce(gu.nome, 'Ex-Guardião'), c.expira_em
    from public.convites c
    join public.guildas g on g.id = c.familia_id
    left join public.guardioes gu on gu.id = c.convidado_por
    where c.email = v_email
      and c.status = 'pendente'
      and c.expira_em > now()
    order by c.criado_em desc;
end;
$$;

-- ---------------------------------------------------------------------------
-- aceitar_convite: por código (6 caracteres) ou token do link. Só o e-mail convidado aceita.
-- Quem já tem conta aceita sem sair dela. Devolve o familia_id.
-- ---------------------------------------------------------------------------
create function public.aceitar_convite(p_codigo text default null, p_token uuid default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_email text := public._email_logado();
  v_convite public.convites%rowtype;
begin
  if p_token is not null then
    select * into v_convite from public.convites c where c.token = p_token for update;
  elsif p_codigo is not null then
    select * into v_convite from public.convites c where c.codigo = upper(trim(p_codigo)) for update;
  end if;

  if v_convite.id is null then
    perform public._erro('convite_nao_encontrado', 'Não encontramos esse convite. Confira o código.');
  end if;
  if v_convite.status <> 'pendente' then
    perform public._erro('convite_nao_pendente', 'Este convite já foi respondido ou cancelado.');
  end if;
  if v_convite.expira_em <= now() then
    perform public._erro('convite_expirado', 'O convite venceu. Peça para enviarem de novo.');
  end if;
  if v_convite.email <> v_email then
    perform public._erro('convite_de_outro_email', 'Este convite foi enviado para outro e-mail.');
  end if;

  insert into public.guardioes_guildas (familia_id, usuario_id, papel)
  values (v_convite.familia_id, v_uid, v_convite.papel)
  on conflict (familia_id, usuario_id) do nothing;

  update public.convites c
  set status = 'aceito', respondido_em = now()
  where c.id = v_convite.id;

  return v_convite.familia_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- recusar_convite: só o e-mail convidado recusa.
-- ---------------------------------------------------------------------------
create function public.recusar_convite(p_convite_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text;
  v_convite public.convites%rowtype;
begin
  perform public._exigir_guardiao_logado();
  v_email := public._email_logado();

  select * into v_convite from public.convites c where c.id = p_convite_id for update;
  if not found or v_convite.email <> v_email then
    perform public._erro('convite_nao_encontrado', 'Convite não encontrado.');
  end if;
  if v_convite.status <> 'pendente' then
    perform public._erro('convite_nao_pendente', 'Este convite já foi respondido ou cancelado.');
  end if;

  update public.convites c set status = 'recusado', respondido_em = now() where c.id = p_convite_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Permissões das RPCs: só usuários logados.
-- ---------------------------------------------------------------------------
revoke execute on function
  public.criar_guilda(text, public.papel_guardiao),
  public.convidar_guardiao(uuid, text, public.papel_guardiao),
  public.reenviar_convite(uuid),
  public.cancelar_convite(uuid),
  public.listar_meus_convites(),
  public.aceitar_convite(text, uuid),
  public.recusar_convite(uuid)
from public, anon;

grant execute on function
  public.criar_guilda(text, public.papel_guardiao),
  public.convidar_guardiao(uuid, text, public.papel_guardiao),
  public.reenviar_convite(uuid),
  public.cancelar_convite(uuid),
  public.listar_meus_convites(),
  public.aceitar_convite(text, uuid),
  public.recusar_convite(uuid)
to authenticated;
