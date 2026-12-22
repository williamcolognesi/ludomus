-- US-B07 · Conexão de aparelho, figuras/PIN do jogador e PIN do Guardião.
-- Depende do seed (Guilda Souza b0..01; Ana a0..01; Lia c0..01 com figuras; Theo c0..02 com PIN).
begin;
select plan(51);

-- ---------------------------------------------------------------------------
-- Preparação (como postgres)
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data) values
  ('e0000000-0000-4000-8000-000000000031', 'authenticated', 'authenticated', 'bruno31@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000031', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000031');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000031', 'e0000000-0000-4000-8000-000000000031', 'pai');
insert into public.jogadores (id, guilda_id, nome, faixa_idade, criado_por)
values ('c0000000-0000-4000-8000-000000000031', 'f0000000-0000-4000-8000-000000000031', 'Bia', '9_10',
        'e0000000-0000-4000-8000-000000000031');

-- Conta interna do Theo (a Edge Function cria no Auth; aqui simulamos).
-- O teste começa sem vínculo, mesmo que o seed já ligue uma conta.
update public.credenciais_jogador set usuario_id = null
  where jogador_id = 'c0000000-0000-4000-8000-000000000002';
insert into auth.users (id, aud, role, email, raw_app_meta_data)
values ('e0000000-0000-4000-8000-000000000032', 'authenticated', 'authenticated', null, '{"tipo":"jogador"}');

-- O Auth de verdade insere a conta sem o tipo e só depois grava o app_metadata
insert into auth.users (id, aud, role, email, raw_app_meta_data) values
  ('e0000000-0000-4000-8000-000000000033', 'authenticated', 'authenticated', 'jogador-33@jogadores.ludomus.app', '{}');
update auth.users set raw_app_meta_data = '{"provider":"email","providers":["email"]}'
  where id = 'e0000000-0000-4000-8000-000000000033';
select isnt_empty($$ select 1 from public.guardioes where id = 'e0000000-0000-4000-8000-000000000033' $$,
  'Sem o tipo, a conta nova nasce com perfil de Guardião');
update auth.users set raw_app_meta_data = raw_app_meta_data || '{"tipo":"jogador"}'
  where id = 'e0000000-0000-4000-8000-000000000033';
select is_empty($$ select 1 from public.guardioes where id = 'e0000000-0000-4000-8000-000000000033' $$,
  'Quando o tipo jogador chega, o perfil de Guardião some');
update auth.users set raw_app_meta_data = raw_app_meta_data || '{"provider":"email"}'
  where id = 'a0000000-0000-4000-8000-000000000001';
select isnt_empty($$ select 1 from public.guardioes where id = 'a0000000-0000-4000-8000-000000000001' $$,
  'Atualizar a conta da Ana não mexe no perfil de Guardiã');

create temp table t (chave text primary key, valor text);
grant all on t to authenticated, service_role;

create function pg_temp.entrar(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.token() returns text language sql as $$ select valor from t where chave = 'token' $$;
grant execute on function pg_temp.entrar(uuid), pg_temp.token() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Quem pode chamar o quê
-- ---------------------------------------------------------------------------
set local role anon;
select throws_ok($$ select public.gerar_codigo_conexao('b0000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'anon não gera código');

set local role authenticated;
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.conectar_aparelho('ABCDEF', 'x') $$,
  '42501', null, 'O app não chama conectar_aparelho direto (só a Edge Function)');
select throws_ok($$ select token_hash from public.aparelhos $$,
  '42501', null, 'Ninguém lê o hash do token');

-- ---------------------------------------------------------------------------
-- Painel: código de conexão e figuras/PIN
-- ---------------------------------------------------------------------------
select lives_ok($$
  insert into t select 'codigo', codigo from public.gerar_codigo_conexao('b0000000-0000-4000-8000-000000000001') $$,
  'Ana gera um código para a Guilda Souza');
select is((select char_length(valor) from t where chave = 'codigo'), 6, 'O código tem 6 caracteres');

select lives_ok($$ select public.definir_segredo_jogador('c0000000-0000-4000-8000-000000000001', 'gato,sol,bola') $$,
  'Ana define as figuras da Lia');
select throws_ok($$ select public.definir_segredo_jogador('c0000000-0000-4000-8000-000000000002', '12') $$,
  'P0001', 'segredo_invalido', 'PIN do Theo precisa ter 4 números');
select lives_ok($$ select public.definir_segredo_jogador('c0000000-0000-4000-8000-000000000002', '1234') $$,
  'Ana define o PIN do Theo');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000031');
select throws_ok($$ select public.gerar_codigo_conexao('b0000000-0000-4000-8000-000000000001') $$,
  'P0001', 'sem_permissao', 'Bruno não gera código para a Guilda Souza');
select throws_ok($$ select public.definir_segredo_jogador('c0000000-0000-4000-8000-000000000001', 'a,b,c') $$,
  'P0001', 'sem_permissao', 'Bruno não troca as figuras da Lia');

-- ---------------------------------------------------------------------------
-- Celular do jogador (Edge Function = service_role)
-- ---------------------------------------------------------------------------
set local role service_role;

select throws_ok($$ select public.conectar_aparelho('ZZZZZZ', 'x') $$,
  'P0001', 'codigo_invalido', 'Código inexistente é recusado');
select lives_ok($$
  insert into t select 'token', token from public.conectar_aparelho(
    ' ' || lower((select valor from t where chave = 'codigo')) || ' ', 'Celular da Lia')
  $$, 'Celular conecta com o código (sem diferença de maiúsculas e espaços)');
select is(char_length(pg_temp.token()), 64, 'O token tem 64 caracteres');
select is((select uso::text from public.aparelhos where token_hash = public._hash_token(pg_temp.token())),
  'jogadores', 'O aparelho ficou como celular do jogador');
select throws_ok($$ select public.conectar_aparelho((select valor from t where chave = 'codigo'), 'x') $$,
  'P0001', 'codigo_ja_usado', 'O mesmo código não conecta outro celular');

insert into public.codigos_conexao (guilda_id, codigo, expira_em)
values ('b0000000-0000-4000-8000-000000000001', 'VELHO1', now() - interval '1 minute');
select throws_ok($$ select public.conectar_aparelho('VELHO1', 'x') $$,
  'P0001', 'codigo_expirado', 'Código com mais de 10 minutos é recusado');

select results_eq($$ select nome from public.jogadores_do_aparelho(pg_temp.token()) $$,
  array['Lia', 'Theo'], 'Quem vai jogar? mostra só os jogadores da Souza');
select is((select tem_segredo from public.jogadores_do_aparelho(pg_temp.token()) where nome = 'Lia'), true,
  'A Lia já tem figuras');
select throws_ok($$ select * from public.jogadores_do_aparelho('token-errado') $$,
  'P0001', 'aparelho_invalido', 'Token desconhecido é recusado');
select throws_ok($$ select * from public.conferir_segredo_jogador(pg_temp.token(), 'c0000000-0000-4000-8000-000000000031', '1234') $$,
  'P0001', 'jogador_nao_encontrado', 'Jogador de outra guilda não entra neste celular');

-- Figuras da Lia: certo, depois 5 erros, bloqueio
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', ' Gato, SOL ,bola ')), 'ok', 'Lia entra com as figuras certas');
select is((select tentativas_restantes from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'sol,gato,bola')), 4, 'Figuras na ordem errada: restam 4 tentativas');
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'x,y,z')), 'segredo_errado', '2º erro');
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'x,y,z')), 'segredo_errado', '3º erro');
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'x,y,z')), 'segredo_errado', '4º erro');
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'x,y,z')), 'bloqueado', '5º erro bloqueia por 1 minuto');
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000001', 'gato,sol,bola')), 'bloqueado', 'Bloqueada, nem o certo entra');

-- PIN do Theo e conta interna
select is((select status from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000002', '1234')), 'ok', 'Theo entra com o PIN (o bloqueio da Lia não afeta)');
select lives_ok($$ select public.vincular_conta_jogador('c0000000-0000-4000-8000-000000000002',
  'e0000000-0000-4000-8000-000000000032') $$, 'Edge Function liga a conta interna do Theo');
select is((select usuario_id from public.conferir_segredo_jogador(pg_temp.token(),
  'c0000000-0000-4000-8000-000000000002', '1234')), 'e0000000-0000-4000-8000-000000000032'::uuid,
  'Depois disso, o login devolve a conta do Theo');

-- ---------------------------------------------------------------------------
-- Sessão do jogador
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entrar('e0000000-0000-4000-8000-000000000032');
select results_eq($$ select nome from public.jogadores $$, array['Theo'], 'Theo lê só o próprio cadastro');
select is(public.meu_jogador_id(), 'c0000000-0000-4000-8000-000000000002'::uuid, 'meu_jogador_id devolve o Theo');
select throws_ok($$ select public.gerar_codigo_conexao('b0000000-0000-4000-8000-000000000001') $$,
  'P0001', 'nao_e_guardiao_conta', 'Conta de jogador não gera código');
select pg_temp.entrar('e0000000-0000-4000-8000-000000000033');
select throws_ok($$ select public.definir_meu_pin('123456') $$,
  'P0001', 'nao_e_guardiao_conta', 'Conta de jogador criada pelo Auth não cria PIN de Guardião');

-- ---------------------------------------------------------------------------
-- Aparelhos no painel
-- ---------------------------------------------------------------------------
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select results_eq($$ select nome from public.aparelhos $$, array['Celular da Lia'], 'Ana vê o celular da Lia');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000031');
select is_empty($$ select 1 from public.aparelhos $$, 'Bruno não vê aparelhos da Souza');
select throws_ok($$ select public.desconectar_aparelho((select id from public.aparelhos limit 1)) $$,
  'P0001', 'sem_permissao', 'Bruno não desconecta (nem acha) o celular da Lia');

select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.desconectar_aparelho((select id from public.aparelhos where nome = 'Celular da Lia')) $$,
  'Ana desconecta o celular da Lia');

set local role service_role;
select throws_ok($$ select * from public.jogadores_do_aparelho(pg_temp.token()) $$,
  'P0001', 'aparelho_invalido', 'Celular desconectado não lista mais os jogadores');

-- ---------------------------------------------------------------------------
-- PIN do Guardião e celular da família
-- ---------------------------------------------------------------------------
set local role authenticated;
select is(public.tenho_pin(), false, 'Ana ainda não tem PIN');
select throws_ok($$ select public.definir_meu_pin('123') $$, 'P0001', 'pin_invalido', 'PIN do Guardião tem 6 números');
select lives_ok($$ select public.definir_meu_pin('482913') $$, 'Ana cria o PIN');
select is((select status from public.conferir_meu_pin('482913')), 'ok', 'PIN certo abre a Área do Guardião');
select is((select tentativas_restantes from public.conferir_meu_pin('000000')), 2, 'PIN errado: restam 2');
select is((select status from public.conferir_meu_pin('111111')), 'pin_errado', '2º erro do PIN');
select is((select status from public.conferir_meu_pin('222222')), 'bloqueado', '3 erros bloqueiam por 1 minuto');
select lives_ok($$ select * from public.registrar_aparelho_guardiao('b0000000-0000-4000-8000-000000000001',
  'Celular da Ana', 'so_meu') $$, 'Ana registra o próprio celular na guilda');
select throws_ok($$ select * from public.registrar_aparelho_guardiao('b0000000-0000-4000-8000-000000000001',
  'X', 'jogadores') $$, 'P0001', 'uso_invalido', 'Celular do jogador só entra por código');

select * from finish();
rollback;
