-- US-B02 · Convites e US-W04 · Criar guilda: RPCs.
-- Depende do seed (Guilda Souza; Ana a0..01, Carlos a0..02).
begin;
select plan(35);

-- ---------------------------------------------------------------------------
-- Preparação: contas novas (o gatilho cria o perfil de Guardião)
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data) values
  ('e0000000-0000-4000-8000-000000000011', 'authenticated', 'authenticated', 'nova@exemplo.example',    '{"nome":"Nova"}'),
  ('e0000000-0000-4000-8000-000000000012', 'authenticated', 'authenticated', 'intrusa@exemplo.example', '{"nome":"Intrusa"}'),
  ('e0000000-0000-4000-8000-000000000013', 'authenticated', 'authenticated', 'tio@exemplo.example',     '{"nome":"Tio"}');
update auth.users set email_confirmed_at = now() where id::text like 'e0000000-0000-4000-8000-00000000001%';

-- Conta de jogador (US-B07) não vira Guardião
insert into auth.users (id, aud, role, email, raw_app_meta_data)
values ('e0000000-0000-4000-8000-000000000014', 'authenticated', 'authenticated', null, '{"tipo":"jogador"}');

create temp table t (chave text primary key, valor text);
grant all on t to authenticated;

-- Troca de usuário simulando o JWT do PostgREST
create function pg_temp.entrar(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
$$;

-- ---------------------------------------------------------------------------
-- Sem login
-- ---------------------------------------------------------------------------
set local role anon;
select throws_ok($$ select public.criar_guilda('X', 'mae') $$, '42501', null, 'anon não executa criar_guilda');
select throws_ok($$ select public.aceitar_convite('ABCDEF') $$, '42501', null, 'anon não executa aceitar_convite');

-- ---------------------------------------------------------------------------
-- criar_guilda
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entrar('e0000000-0000-4000-8000-000000000011');

select lives_ok($$ insert into t values ('martins', public.criar_guilda('  Guilda Martins  ', 'mae')::text) $$,
  'Nova cria a Guilda Martins');
select results_eq($$ select nome from public.guildas $$, array['Guilda Martins'],
  'Nova vê só a guilda criada, com o nome sem espaços');
select results_eq($$ select papel::text from public.guardioes_guildas $$, array['mae'],
  'Nova ficou vinculada com o papel escolhido');
select throws_ok($$ select public.criar_guilda('', 'mae') $$, 'P0001', 'nome_invalido', 'Nome vazio é recusado');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000014');
select throws_ok($$ select public.criar_guilda('Guilda do Jogador', 'outro') $$,
  'P0001', 'nao_e_guardiao_conta', 'Conta de jogador não cria guilda');

-- ---------------------------------------------------------------------------
-- convidar_guardiao (Ana, Guilda Souza)
-- ---------------------------------------------------------------------------
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');

select lives_ok($$
  insert into t select 'convite_tio', convite_id::text
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', '  TIO@Exemplo.example ', 'tio') $$,
  'Ana convida o tio');
insert into t select 'codigo_tio', codigo from public.convites where id = (select valor::uuid from t where chave = 'convite_tio');
insert into t select 'token_tio', token::text from public.convites where id = (select valor::uuid from t where chave = 'convite_tio');
select is((select length(codigo) from public.convites where id = (select valor::uuid from t where chave = 'convite_tio')),
  6, 'Convite tem código de 6 caracteres');
select is((select email from public.convites where id = (select valor::uuid from t where chave = 'convite_tio')),
  'tio@exemplo.example', 'E-mail do convite normalizado');
select ok((select expira_em between now() + interval '7 days' - interval '1 minute' and now() + interval '7 days'
           from public.convites where id = (select valor::uuid from t where chave = 'convite_tio')),
  'Convite vale 7 dias');

select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'tio@exemplo.example', 'tio') $$,
  'P0001', 'convite_ja_pendente', 'Não duplica convite pendente');
select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'carlos@souza.example', 'pai') $$,
  'P0001', 'ja_e_guardiao', 'Não convida quem já é Guardião');
select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'sem-arroba', 'outro') $$,
  'P0001', 'email_invalido', 'E-mail inválido é recusado');
select throws_ok($$ insert into public.convites (familia_id, email, papel)
                    values ('b0000000-0000-4000-8000-000000000001', 'x@exemplo.example', 'outro') $$,
  '42501', null, 'Insert direto em convites não é mais permitido');

-- Guardião de outra guilda não convida para a Souza
select pg_temp.entrar('e0000000-0000-4000-8000-000000000011');
select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'a@exemplo.example', 'outro') $$,
  'P0001', 'sem_permissao', 'Martins não convida para a Souza');
select throws_ok($$ select public.cancelar_convite((select valor::uuid from t where chave = 'convite_tio')) $$,
  'P0001', 'convite_nao_encontrado', 'Martins não cancela convite da Souza');

-- ---------------------------------------------------------------------------
-- listar_meus_convites e aceitar_convite
-- ---------------------------------------------------------------------------
select pg_temp.entrar('e0000000-0000-4000-8000-000000000013');
select results_eq($$ select guilda_nome || ' / ' || convidado_por_nome || ' / ' || papel from public.listar_meus_convites() $$,
  array['Guilda Souza / Ana / tio'], 'Tio vê o convite com o nome da guilda e de quem convidou');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000012');
select is_empty($$ select 1 from public.listar_meus_convites() $$, 'Intrusa não vê o convite do tio');
select throws_ok(
  format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_tio')),
  'P0001', 'convite_nao_encontrado', 'Intrusa não aceita convite de outro e-mail (responde como inexistente)');
select throws_ok($$ select public.aceitar_convite('ZZZZZZ') $$, 'P0001', 'convite_nao_encontrado', 'Código inexistente');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000013');
select is(
  public.aceitar_convite(lower((select valor from t where chave = 'codigo_tio'))),
  'b0000000-0000-4000-8000-000000000001'::uuid, 'Tio aceita pelo código (minúsculas aceitas)');
select is(public.eh_guardiao('b0000000-0000-4000-8000-000000000001'), true, 'Tio agora é Guardião da Souza');
select is((select count(*)::int from public.jogadores), 2, 'Tio vê os jogadores da Souza');
select results_eq($$ select papel::text from public.guardioes_guildas where usuario_id = auth.uid() $$,
  array['tio'], 'Tio entrou com o papel do convite');
select throws_ok(
  format('select public.aceitar_convite(p_token => %L)', (select valor from t where chave = 'token_tio')),
  'P0001', 'convite_nao_pendente', 'Convite aceito não é aceito de novo');

-- ---------------------------------------------------------------------------
-- recusar, cancelar, reenviar e vencido (convites da Ana para a Intrusa)
-- ---------------------------------------------------------------------------
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
insert into t select 'convite_intrusa', convite_id::text
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'intrusa@exemplo.example', 'outro');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000012');
select lives_ok($$ select public.recusar_convite((select valor::uuid from t where chave = 'convite_intrusa')) $$,
  'Intrusa recusa o convite');
select is(public.eh_guardiao('b0000000-0000-4000-8000-000000000001'), false, 'Recusar não cria vínculo');

select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
insert into t select 'convite_2', convite_id::text
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'intrusa@exemplo.example', 'outro');
select lives_ok($$ select public.cancelar_convite((select valor::uuid from t where chave = 'convite_2')) $$,
  'Ana cancela o convite');
select throws_ok($$ select public.reenviar_convite((select valor::uuid from t where chave = 'convite_2')) $$,
  'P0001', 'convite_nao_pendente', 'Convite cancelado não é reenviado');

-- Convite vencido: aceitar falha, um novo convite é permitido e reenviar renova
insert into t select 'convite_3', convite_id::text
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'intrusa@exemplo.example', 'outro');
reset role;
update public.convites set expira_em = now() - interval '1 minute' where id = (select valor::uuid from t where chave = 'convite_3');
insert into t select 'codigo_3', codigo from public.convites where id = (select valor::uuid from t where chave = 'convite_3');
set local role authenticated;

select pg_temp.entrar('e0000000-0000-4000-8000-000000000012');
select throws_ok(format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_3')),
  'P0001', 'convite_expirado', 'Convite vencido não é aceito');
select is_empty($$ select 1 from public.listar_meus_convites() $$, 'Convite vencido some da lista');

select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select lives_ok($$ insert into t select 'codigo_3_novo', codigo
                   from public.reenviar_convite((select valor::uuid from t where chave = 'convite_3')) $$,
  'Ana reenvia o convite vencido');
select isnt((select valor from t where chave = 'codigo_3_novo'), (select valor from t where chave = 'codigo_3'),
  'Reenviar gera código novo');
select lives_ok($$ select public.cancelar_convite((select valor::uuid from t where chave = 'convite_3')) $$,
  'Ana cancela o reenviado');

select * from finish();
rollback;
