-- US-B07 · Login do jogador e conexão de aparelho / US-B11 · Segurança dos aparelhos (base)
--
-- Tabelas: codigos_conexao, aparelhos, credenciais_jogador, pins_guardiao, tentativas_acesso.
--
-- Como funciona:
--   1. No painel, o Guardião gera um código (QR ou 6 caracteres) que vale 10 minutos e uma vez só.
--   2. O celular do jogador troca o código por um token do aparelho (Edge Function conectar-aparelho).
--      O token só existe no celular; o banco guarda o hash.
--   3. Com o token, o app lista os jogadores da guilda ("Quem vai jogar?") e o jogador entra com
--      figuras (até 10) ou PIN de 4 números (11+). A Edge Function entrar-jogador confere aqui e
--      devolve uma sessão do Auth ligada ao jogador.
--   4. O Guardião tem um PIN de 6 números da conta, para abrir a Área do Guardião em qualquer celular.
--
-- Funções que recebem o token do aparelho só rodam como service_role (pelas Edge Functions),
-- nunca direto do app: assim a Edge Function pode limitar abusos por IP no futuro.
--
-- Erros (P0001, chave estável na mensagem, texto em HINT), além dos já existentes:
--   codigo_invalido        o código não existe
--   codigo_ja_usado        o código já conectou um aparelho
--   codigo_expirado        passou dos 10 minutos
--   aparelho_invalido      token desconhecido ou aparelho desconectado
--   jogador_nao_encontrado o jogador não é da guilda do aparelho
--   segredo_invalido       figuras ou PIN fora do formato
--   pin_invalido           PIN do Guardião fora do formato
--   uso_invalido           uso do aparelho inválido
--
-- Conferências de figuras/PIN não lançam erro: devolvem um status, para o contador de
-- tentativas ficar gravado mesmo quando o segredo está errado.

-- ---------------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------------

-- jogadores: celular do jogador, conectado por código.
-- so_meu:    celular pessoal do Guardião (biometria liberada).
-- familia:   celular do Guardião que as crianças também usam (só PIN, sem biometria).
create type public.uso_aparelho as enum ('jogadores', 'so_meu', 'familia');

-- ---------------------------------------------------------------------------
-- Tabelas
-- ---------------------------------------------------------------------------

create table public.codigos_conexao (
  id          uuid primary key default gen_random_uuid(),
  guilda_id   uuid not null references public.guildas (id) on delete cascade,
  codigo      text not null unique default public.gerar_codigo(6),
  criado_por  uuid references auth.users (id) on delete set null default auth.uid(),
  criado_em   timestamptz not null default now(),
  expira_em   timestamptz not null default (now() + interval '10 minutes'),
  usado_em    timestamptz,
  aparelho_id uuid
);
create index codigos_conexao_guilda_idx on public.codigos_conexao (guilda_id);
comment on table public.codigos_conexao is 'QR / código de 6 caracteres para conectar o celular do jogador. Vale 10 minutos e uma vez só.';

create table public.aparelhos (
  id              uuid primary key default gen_random_uuid(),
  guilda_id       uuid not null references public.guildas (id) on delete cascade,
  nome            text not null default 'Celular' check (char_length(trim(nome)) between 1 and 60),
  uso             public.uso_aparelho not null,
  token_hash      text not null unique,
  conectado_por   uuid references auth.users (id) on delete set null,
  criado_em       timestamptz not null default now(),
  ultimo_uso_em   timestamptz,
  desconectado_em timestamptz
);
create index aparelhos_guilda_idx on public.aparelhos (guilda_id);
comment on table public.aparelhos is 'Celular ligado a uma guilda. O token fica só no celular; aqui vai o hash (sha256).';
comment on column public.aparelhos.uso is 'jogadores = celular do jogador; so_meu = do Guardião; familia = do Guardião e das crianças.';

alter table public.codigos_conexao
  add constraint codigos_conexao_aparelho_fk
  foreign key (aparelho_id) references public.aparelhos (id) on delete set null;

-- Segredo do jogador numa tabela própria: a tabela jogadores fica como está.
create table public.credenciais_jogador (
  jogador_id    uuid primary key references public.jogadores (id) on delete cascade,
  usuario_id    uuid unique references auth.users (id) on delete set null,
  segredo_hash  text,
  atualizado_em timestamptz not null default now()
);
comment on table public.credenciais_jogador is
  'Figuras (até 10) ou PIN de 4 números (11+), só como hash bcrypt. usuario_id é a conta interna do Auth do jogador (app_metadata.tipo = jogador), criada pela Edge Function.';

create table public.pins_guardiao (
  usuario_id    uuid primary key references auth.users (id) on delete cascade,
  pin_hash      text not null,
  atualizado_em timestamptz not null default now()
);
comment on table public.pins_guardiao is 'PIN de 6 números da conta do Guardião (hash bcrypt). Vale em qualquer celular da guilda.';

create table public.tentativas_acesso (
  chave         text primary key,
  erros         int not null default 0,
  bloqueado_ate timestamptz,
  atualizado_em timestamptz not null default now()
);
comment on table public.tentativas_acesso is 'Erros seguidos por chave (jogador:<id>, guardiao:<id>). Contado no servidor.';

-- ---------------------------------------------------------------------------
-- Permissões e RLS
-- ---------------------------------------------------------------------------

revoke all on public.codigos_conexao, public.aparelhos, public.credenciais_jogador,
              public.pins_guardiao, public.tentativas_acesso
  from anon, authenticated;

-- O painel lista os aparelhos da guilda (sem o hash do token). Desconectar é por RPC.
grant select (id, guilda_id, nome, uso, conectado_por, criado_em, ultimo_uso_em, desconectado_em)
  on public.aparelhos to authenticated;

alter table public.codigos_conexao     enable row level security;
alter table public.aparelhos           enable row level security;
alter table public.credenciais_jogador enable row level security;
alter table public.pins_guardiao       enable row level security;
alter table public.tentativas_acesso   enable row level security;

create policy aparelhos_select on public.aparelhos
  for select to authenticated
  using (public.eh_guardiao(guilda_id));

-- codigos_conexao, credenciais_jogador, pins_guardiao e tentativas_acesso: sem política,
-- ou seja, nenhum cliente lê nem escreve. Tudo passa pelas funções abaixo.

-- ---------------------------------------------------------------------------
-- Auxiliares internas
-- ---------------------------------------------------------------------------

create function public._hash_token(p_token text)
returns text
language sql
immutable
set search_path = ''
as $$
  select encode(extensions.digest(p_token, 'sha256'), 'hex');
$$;
revoke execute on function public._hash_token(text) from public, anon, authenticated;

-- Cria o aparelho e devolve o token em texto (a única vez que ele aparece).
create function public._criar_aparelho(
  p_guilda_id uuid, p_nome text, p_uso public.uso_aparelho, p_conectado_por uuid,
  out aparelho_id uuid, out token text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  token := encode(extensions.gen_random_bytes(32), 'hex');
  insert into public.aparelhos (guilda_id, nome, uso, token_hash, conectado_por)
  values (p_guilda_id, coalesce(nullif(left(trim(p_nome), 60), ''), 'Celular'), p_uso,
          public._hash_token(token), p_conectado_por)
  returning id into aparelho_id;
end;
$$;
revoke execute on function public._criar_aparelho(uuid, text, public.uso_aparelho, uuid) from public, anon, authenticated;

-- Aparelho ativo pelo token, ou erro aparelho_invalido. Marca o último uso.
create function public._aparelho_pelo_token(p_token text)
returns public.aparelhos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v public.aparelhos;
begin
  select * into v
  from public.aparelhos
  where token_hash = public._hash_token(coalesce(p_token, ''))
    and desconectado_em is null;
  if not found then
    perform public._erro('aparelho_invalido', 'Este celular não está conectado a uma guilda. Peça um novo QR code ao Guardião.');
  end if;
  update public.aparelhos set ultimo_uso_em = now() where id = v.id;
  return v;
end;
$$;
revoke execute on function public._aparelho_pelo_token(text) from public, anon, authenticated;

-- Bloqueio em vigor para a chave, ou null.
create function public._bloqueado_ate(p_chave text)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select bloqueado_ate from public.tentativas_acesso
  where chave = p_chave and bloqueado_ate > now();
$$;
revoke execute on function public._bloqueado_ate(text) from public, anon, authenticated;

-- Soma um erro. Ao chegar no limite, bloqueia por 1 minuto e zera o contador.
create function public._registrar_erro(
  p_chave text, p_limite int,
  out bloqueado_ate timestamptz, out restantes int
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_erros int;
begin
  insert into public.tentativas_acesso as t (chave, erros, atualizado_em)
  values (p_chave, 1, now())
  on conflict (chave) do update
    set erros = case when t.bloqueado_ate is not null then 1 else t.erros + 1 end,
        bloqueado_ate = null,
        atualizado_em = now()
  returning erros into v_erros;

  if v_erros >= p_limite then
    update public.tentativas_acesso
      set erros = 0, bloqueado_ate = now() + interval '1 minute'
      where chave = p_chave
      returning tentativas_acesso.bloqueado_ate into bloqueado_ate;
    restantes := 0;
  else
    restantes := p_limite - v_erros;
  end if;
end;
$$;
revoke execute on function public._registrar_erro(text, int) from public, anon, authenticated;

create function public._limpar_erros(p_chave text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.tentativas_acesso where chave = p_chave;
$$;
revoke execute on function public._limpar_erros(text) from public, anon, authenticated;

-- Figuras: 3 nomes de figura separados por vírgula (ex.: "gato,sol,bola"). PIN: 4 números.
create function public._normalizar_segredo(p_modo public.modo_entrada, p_segredo text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := lower(regexp_replace(coalesce(p_segredo, ''), '\s', '', 'g'));
begin
  if p_modo = 'pin' and v ~ '^[0-9]{4}$' then
    return v;
  end if;
  if p_modo = 'figuras' and v ~ '^[a-z_]{1,20},[a-z_]{1,20},[a-z_]{1,20}$' then
    return v;
  end if;
  return null;
end;
$$;
revoke execute on function public._normalizar_segredo(public.modo_entrada, text) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Painel (Guardião logado)
-- ---------------------------------------------------------------------------

-- Gera o QR / código para conectar o celular de um jogador. Cancela os anteriores ainda válidos.
create function public.gerar_codigo_conexao(p_guilda_id uuid)
returns table (codigo text, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  if not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  update public.codigos_conexao c
    set expira_em = now()
    where c.guilda_id = p_guilda_id and c.usado_em is null and c.expira_em > now();

  return query
    insert into public.codigos_conexao as c (guilda_id, criado_por)
    values (p_guilda_id, v_uid)
    returning c.codigo, c.expira_em;
end;
$$;
revoke execute on function public.gerar_codigo_conexao(uuid) from public, anon;
grant execute on function public.gerar_codigo_conexao(uuid) to authenticated;

-- Guardião registra o próprio celular numa guilda ("Este celular é de qual guilda?").
create function public.registrar_aparelho_guardiao(p_guilda_id uuid, p_nome text, p_uso public.uso_aparelho)
returns table (aparelho_id uuid, token text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  if not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if p_uso is null or p_uso = 'jogadores' then
    perform public._erro('uso_invalido', 'Diga se o celular é só seu ou também das crianças.');
  end if;
  return query select a.aparelho_id, a.token from public._criar_aparelho(p_guilda_id, p_nome, p_uso, v_uid) a;
end;
$$;
revoke execute on function public.registrar_aparelho_guardiao(uuid, text, public.uso_aparelho) from public, anon;
grant execute on function public.registrar_aparelho_guardiao(uuid, text, public.uso_aparelho) to authenticated;

-- Desconectar um aparelho da guilda (lista "Aparelhos" na Minha conta / Este celular).
create function public.desconectar_aparelho(p_aparelho_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_guilda uuid;
begin
  perform public._exigir_guardiao_logado();
  select guilda_id into v_guilda from public.aparelhos where id = p_aparelho_id;
  if v_guilda is null or not public.eh_guardiao(v_guilda) then
    perform public._erro('sem_permissao', 'Você não é Guardião da guilda deste celular.');
  end if;
  update public.aparelhos
    set desconectado_em = coalesce(desconectado_em, now())
    where id = p_aparelho_id;
end;
$$;
revoke execute on function public.desconectar_aparelho(uuid) from public, anon;
grant execute on function public.desconectar_aparelho(uuid) to authenticated;

-- Guardião define ou troca as figuras / o PIN do jogador ("esqueceu, o Guardião troca").
create function public.definir_segredo_jogador(p_jogador_id uuid, p_segredo text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador public.jogadores;
  v_segredo text;
begin
  perform public._exigir_guardiao_logado();
  select * into v_jogador from public.jogadores where id = p_jogador_id;
  if not found or not public.eh_guardiao(v_jogador.guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião deste jogador.');
  end if;

  v_segredo := public._normalizar_segredo(v_jogador.modo_entrada, p_segredo);
  if v_segredo is null then
    perform public._erro('segredo_invalido', case v_jogador.modo_entrada
      when 'pin' then 'O PIN precisa ter 4 números.'
      else 'Escolha 3 figuras.' end);
  end if;

  insert into public.credenciais_jogador (jogador_id, segredo_hash, atualizado_em)
  values (p_jogador_id, extensions.crypt(v_segredo, extensions.gen_salt('bf', 8)), now())
  on conflict (jogador_id) do update
    set segredo_hash = excluded.segredo_hash, atualizado_em = now();

  perform public._limpar_erros('jogador:' || p_jogador_id);
end;
$$;
revoke execute on function public.definir_segredo_jogador(uuid, text) from public, anon;
grant execute on function public.definir_segredo_jogador(uuid, text) to authenticated;

-- PIN de 6 números da conta do Guardião.
create function public.definir_meu_pin(p_pin text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  if coalesce(p_pin, '') !~ '^[0-9]{6}$' then
    perform public._erro('pin_invalido', 'O PIN precisa ter 6 números.');
  end if;
  insert into public.pins_guardiao (usuario_id, pin_hash, atualizado_em)
  values (v_uid, extensions.crypt(p_pin, extensions.gen_salt('bf', 8)), now())
  on conflict (usuario_id) do update set pin_hash = excluded.pin_hash, atualizado_em = now();
  perform public._limpar_erros('guardiao:' || v_uid);
end;
$$;
revoke execute on function public.definir_meu_pin(text) from public, anon;
grant execute on function public.definir_meu_pin(text) to authenticated;

create function public.tenho_pin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.pins_guardiao where usuario_id = (select auth.uid()));
$$;
revoke execute on function public.tenho_pin() from public, anon;
grant execute on function public.tenho_pin() to authenticated;

-- Confere o PIN do Guardião. 3 erros seguidos bloqueiam por 1 minuto.
-- status: ok | pin_errado | bloqueado | sem_pin
create function public.conferir_meu_pin(p_pin text)
returns table (status text, bloqueado_ate timestamptz, tentativas_restantes int)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid   uuid := public._exigir_guardiao_logado();
  v_chave text := 'guardiao:' || v_uid;
  v_hash  text;
  v_bloq  timestamptz := public._bloqueado_ate(v_chave);
  e       record;
begin
  if v_bloq is not null then
    return query select 'bloqueado', v_bloq, 0;
    return;
  end if;
  select pin_hash into v_hash from public.pins_guardiao where usuario_id = v_uid;
  if v_hash is null then
    return query select 'sem_pin', null::timestamptz, null::int;
    return;
  end if;
  if v_hash = extensions.crypt(coalesce(p_pin, ''), v_hash) then
    perform public._limpar_erros(v_chave);
    return query select 'ok', null::timestamptz, null::int;
    return;
  end if;
  select * into e from public._registrar_erro(v_chave, 3);
  return query select case when e.bloqueado_ate is null then 'pin_errado' else 'bloqueado' end,
                      e.bloqueado_ate, e.restantes;
end;
$$;
revoke execute on function public.conferir_meu_pin(text) from public, anon;
grant execute on function public.conferir_meu_pin(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Celular do jogador (só service_role, chamadas pelas Edge Functions)
-- ---------------------------------------------------------------------------

-- Troca o código por um aparelho. Devolve o token (guardar com segurança no celular).
create function public.conectar_aparelho(p_codigo text, p_nome text)
returns table (aparelho_id uuid, token text, guilda_id uuid, guilda_nome text)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_codigo public.codigos_conexao;
  v_novo   record;
begin
  select * into v_codigo
  from public.codigos_conexao c
  where c.codigo = upper(regexp_replace(coalesce(p_codigo, ''), '\s', '', 'g'))
  for update;

  if not found then
    perform public._erro('codigo_invalido', 'Código não encontrado. Confira as letras e os números.');
  end if;
  if v_codigo.usado_em is not null then
    perform public._erro('codigo_ja_usado', 'Este código já foi usado. Peça um novo ao Guardião.');
  end if;
  if v_codigo.expira_em <= now() then
    perform public._erro('codigo_expirado', 'O código passou dos 10 minutos. Peça um novo ao Guardião.');
  end if;

  select * into v_novo from public._criar_aparelho(v_codigo.guilda_id, p_nome, 'jogadores', v_codigo.criado_por);

  update public.codigos_conexao
    set usado_em = now(), aparelho_id = v_novo.aparelho_id
    where id = v_codigo.id;

  return query
    select v_novo.aparelho_id, v_novo.token, g.id, g.nome
    from public.guildas g where g.id = v_codigo.guilda_id;
end;
$$;
revoke execute on function public.conectar_aparelho(text, text) from public, anon, authenticated;
grant execute on function public.conectar_aparelho(text, text) to service_role;

-- "Quem vai jogar?": jogadores da guilda do aparelho.
create function public.jogadores_do_aparelho(p_token text)
returns table (id uuid, nome text, versao text, estilo_heroi public.estilo_heroi,
               modo_entrada public.modo_entrada, tem_segredo boolean)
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
                   where cj.jogador_id = j.id and cj.segredo_hash is not null)
    from public.jogadores j
    where j.guilda_id = v_aparelho.guilda_id
    order by j.nome;
end;
$$;
revoke execute on function public.jogadores_do_aparelho(text) from public, anon, authenticated;
grant execute on function public.jogadores_do_aparelho(text) to service_role;

-- Confere figuras / PIN do jogador num aparelho da guilda. 5 erros seguidos bloqueiam por 1 minuto.
-- status: ok | segredo_errado | bloqueado | sem_segredo
-- Com ok, usuario_id é a conta interna do jogador (null se a Edge Function ainda precisa criá-la).
create function public.conferir_segredo_jogador(p_token text, p_jogador_id uuid, p_segredo text)
returns table (status text, usuario_id uuid, bloqueado_ate timestamptz, tentativas_restantes int)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_aparelho public.aparelhos := public._aparelho_pelo_token(p_token);
  v_jogador  public.jogadores;
  v_cred     public.credenciais_jogador;
  v_chave    text := 'jogador:' || p_jogador_id;
  v_bloq     timestamptz;
  v_segredo  text;
  e          record;
begin
  select * into v_jogador from public.jogadores
  where id = p_jogador_id and guilda_id = v_aparelho.guilda_id;
  if not found then
    perform public._erro('jogador_nao_encontrado', 'Este jogador não é da guilda deste celular.');
  end if;

  v_bloq := public._bloqueado_ate(v_chave);
  if v_bloq is not null then
    return query select 'bloqueado', null::uuid, v_bloq, 0;
    return;
  end if;

  select * into v_cred from public.credenciais_jogador where jogador_id = p_jogador_id;
  if v_cred.segredo_hash is null then
    return query select 'sem_segredo', null::uuid, null::timestamptz, null::int;
    return;
  end if;

  v_segredo := coalesce(public._normalizar_segredo(v_jogador.modo_entrada, p_segredo), '');
  if v_cred.segredo_hash = extensions.crypt(v_segredo, v_cred.segredo_hash) then
    perform public._limpar_erros(v_chave);
    return query select 'ok', v_cred.usuario_id, null::timestamptz, null::int;
    return;
  end if;

  select * into e from public._registrar_erro(v_chave, 5);
  return query select case when e.bloqueado_ate is null then 'segredo_errado' else 'bloqueado' end,
                      null::uuid, e.bloqueado_ate, e.restantes;
end;
$$;
revoke execute on function public.conferir_segredo_jogador(text, uuid, text) from public, anon, authenticated;
grant execute on function public.conferir_segredo_jogador(text, uuid, text) to service_role;

-- A Edge Function cria a conta interna do jogador no Auth e liga aqui (uma vez só).
create function public.vincular_conta_jogador(p_jogador_id uuid, p_usuario_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.credenciais_jogador
    set usuario_id = p_usuario_id, atualizado_em = now()
    where jogador_id = p_jogador_id and usuario_id is null;
  if not found then
    perform public._erro('jogador_nao_encontrado', 'Jogador sem figuras/PIN ou já vinculado.');
  end if;
end;
$$;
revoke execute on function public.vincular_conta_jogador(uuid, uuid) from public, anon, authenticated;
grant execute on function public.vincular_conta_jogador(uuid, uuid) to service_role;

-- O Auth insere a conta e só depois, na mesma transação, grava o app_metadata. No INSERT o
-- gatilho criar_perfil_guardiao ainda não vê tipo = jogador e cria um perfil de Guardião;
-- aqui ele é desfeito assim que o tipo chega. Só o servidor escreve em app_metadata.
create function public.remover_perfil_guardiao_de_jogador()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.guardioes where id = new.id;
  return new;
end;
$$;
revoke execute on function public.remover_perfil_guardiao_de_jogador() from public, anon, authenticated;

create trigger remover_perfil_guardiao_de_jogador
  after update of raw_app_meta_data on auth.users
  for each row
  when (new.raw_app_meta_data ->> 'tipo' = 'jogador'
        and old.raw_app_meta_data ->> 'tipo' is distinct from 'jogador')
  execute function public.remover_perfil_guardiao_de_jogador();

-- ---------------------------------------------------------------------------
-- Leitura pelo próprio jogador logado
-- ---------------------------------------------------------------------------

-- Id do jogador da sessão atual (conta interna), ou null para Guardiões.
create function public.meu_jogador_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select jogador_id from public.credenciais_jogador where usuario_id = (select auth.uid());
$$;
revoke execute on function public.meu_jogador_id() from public, anon;
grant execute on function public.meu_jogador_id() to authenticated;

-- O jogador lê o próprio cadastro (nome, faixa, estilo do herói).
create policy jogadores_select_proprio on public.jogadores
  for select to authenticated
  using (id = (select public.meu_jogador_id()));
