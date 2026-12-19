-- Correções da revisão do PR #2 (US-B02 · Convites)
--
-- 1. Conta sem e-mail (ex.: só telefone) passava na checagem "só o e-mail convidado"
--    porque NULL <> texto não é verdadeiro. Agora exige e-mail confirmado.
-- 2. E-mail não confirmado não aceita, não recusa e não vê convites (inclusive pela tabela).
-- 3. Dois convites simultâneos para o mesmo e-mail viravam erro 23505 cru: agora convite_ja_pendente.
-- 4. Convite de outro e-mail responde convite_nao_encontrado (não revela que o código existe).
-- 5. Validações com chave estável: nome_invalido, papel_invalido, e-mail até 254 caracteres.
-- 6. Reenviar registra quem reenviou como quem convidou.
--
-- Chaves de erro novas: email_nao_confirmado, nome_invalido, papel_invalido.
-- Chave removida: convite_de_outro_email (agora responde convite_nao_encontrado).

-- ---------------------------------------------------------------------------
-- E-mail confirmado da conta logada (NULL se não houver ou não estiver confirmado)
-- ---------------------------------------------------------------------------
create function public.meu_email_confirmado()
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
    and email_confirmed_at is not null;
$$;
revoke execute on function public.meu_email_confirmado() from public, anon;
grant execute on function public.meu_email_confirmado() to authenticated;

create or replace function public._email_logado()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select public.meu_email_confirmado();
$$;

create function public._exigir_email_confirmado()
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_email text := public.meu_email_confirmado();
begin
  if v_email is null then
    perform public._erro('email_nao_confirmado', 'Confirme seu e-mail para responder a convites.');
  end if;
  return v_email;
end;
$$;
revoke execute on function public._exigir_email_confirmado() from public, anon, authenticated;

-- Leitura direta de convites pelo convidado: só com e-mail confirmado (lido do Auth, não do JWT).
drop policy convites_select on public.convites;
create policy convites_select on public.convites
  for select to authenticated
  using (
    public.eh_guardiao(familia_id)
    or email = (select public.meu_email_confirmado())
  );

-- ---------------------------------------------------------------------------
-- criar_guilda: validação com chave estável
-- ---------------------------------------------------------------------------
create or replace function public.criar_guilda(p_nome text, p_papel public.papel_guardiao)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_nome text := trim(p_nome);
  v_familia_id uuid;
begin
  if v_nome is null or char_length(v_nome) not between 1 and 60 then
    perform public._erro('nome_invalido', 'O nome da guilda precisa ter de 1 a 60 caracteres.');
  end if;
  if p_papel is null then
    perform public._erro('papel_invalido', 'Escolha sua relação com os jogadores.');
  end if;

  insert into public.guildas (nome, criado_por)
  values (v_nome, v_uid)
  returning id into v_familia_id;

  insert into public.guardioes_guildas (familia_id, usuario_id, papel)
  values (v_familia_id, v_uid, p_papel);

  return v_familia_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- convidar_guardiao: validações e corrida tratada pelo índice de pendente único
-- ---------------------------------------------------------------------------
create or replace function public.convidar_guardiao(p_familia_id uuid, p_email text, p_papel public.papel_guardiao)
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

  if v_email is null or char_length(v_email) > 254 or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    perform public._erro('email_invalido', 'Confira o e-mail digitado.');
  end if;

  if p_papel is null then
    perform public._erro('papel_invalido', 'Escolha a relação dessa pessoa com os jogadores.');
  end if;

  if exists (
    select 1
    from public.guardioes_guildas gg
    join auth.users u on u.id = gg.usuario_id
    where gg.familia_id = p_familia_id and lower(u.email) = v_email
  ) then
    perform public._erro('ja_e_guardiao', 'Essa pessoa já faz parte desta guilda.');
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
      -- Outra chamada simultânea pode ter criado o pendente depois do select acima:
      -- o índice parcial resolve a corrida sem erro cru.
      return query
        insert into public.convites as c (familia_id, email, papel, convidado_por)
        values (p_familia_id, v_email, p_papel, v_uid)
        on conflict (familia_id, email) where status = 'pendente' do nothing
        returning c.id, c.codigo, c.token, c.expira_em;
      if not found then
        perform public._erro('convite_ja_pendente', 'Já existe um convite esperando resposta. Use Reenviar.');
      end if;
      return;
    exception when unique_violation then
      -- Colisão rara do código de 6 caracteres ou do token: tenta de novo.
      v_tentativa := v_tentativa + 1;
      if v_tentativa >= 5 then
        raise;
      end if;
    end;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- reenviar_convite: quem reenviou passa a ser quem convidou
-- ---------------------------------------------------------------------------
create or replace function public.reenviar_convite(p_convite_id uuid)
returns table (convite_id uuid, codigo text, token uuid, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_convite public.convites%rowtype;
  v_tentativa int := 0;
begin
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
            expira_em = now() + interval '7 days',
            convidado_por = v_uid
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
-- aceitar_convite: exige e-mail confirmado e só procura convites desse e-mail
-- ---------------------------------------------------------------------------
create or replace function public.aceitar_convite(p_codigo text default null, p_token uuid default null)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  v_email text := public._exigir_email_confirmado();
  v_convite public.convites%rowtype;
begin
  if p_token is not null then
    select * into v_convite from public.convites c
    where c.token = p_token and c.email = v_email
    for update;
  elsif p_codigo is not null then
    select * into v_convite from public.convites c
    where c.codigo = upper(trim(p_codigo)) and c.email = v_email
    for update;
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
-- recusar_convite: exige e-mail confirmado
-- ---------------------------------------------------------------------------
create or replace function public.recusar_convite(p_convite_id uuid)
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
  v_email := public._exigir_email_confirmado();

  select * into v_convite from public.convites c
  where c.id = p_convite_id and c.email = v_email
  for update;
  if not found then
    perform public._erro('convite_nao_encontrado', 'Convite não encontrado.');
  end if;
  if v_convite.status <> 'pendente' then
    perform public._erro('convite_nao_pendente', 'Este convite já foi respondido ou cancelado.');
  end if;

  update public.convites c set status = 'recusado', respondido_em = now() where c.id = p_convite_id;
end;
$$;
