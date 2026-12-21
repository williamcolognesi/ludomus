-- Correções da revisão do PR #2 (US-B02): e-mail nulo ou não confirmado, vazamento por
-- mensagem de erro, validações com chave estável, reenviar e lacunas de cobertura.
-- Depende do seed (Guilda Souza; Ana a0..01, Carlos a0..02; convite d0..01 para tia@exemplo.example).
begin;
select plan(26);

create temp table t (chave text primary key, valor text);
grant all on t to authenticated;

create function pg_temp.entrar(p_uid uuid, p_email text default null) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated', 'email', p_email)::text, true);
$$;

create function pg_temp.hint_ja_e_guardiao() returns text language plpgsql as $$
declare v text;
begin
  perform * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'carlos@souza.example', 'pai');
  return null;
exception when others then
  get stacked diagnostics v = pg_exception_hint;
  return v;
end $$;

-- Contas de teste
insert into auth.users (id, aud, role, email, email_confirmed_at, raw_user_meta_data) values
  ('e0000000-0000-4000-8000-000000000021', 'authenticated', 'authenticated', 'tia@exemplo.example',          now(), '{"nome":"Tia"}'),
  ('e0000000-0000-4000-8000-000000000022', 'authenticated', 'authenticated', 'semconfirmar@exemplo.example', null,  '{"nome":"Sem Confirmar"}'),
  ('e0000000-0000-4000-8000-000000000024', 'authenticated', 'authenticated', 'outra@exemplo.example',        now(), '{"nome":"Outra"}');
-- Conta só com telefone (sem e-mail), que não é de jogador
insert into auth.users (id, aud, role, phone, phone_confirmed_at, raw_user_meta_data)
values ('e0000000-0000-4000-8000-000000000023', 'authenticated', 'authenticated', '5511999990000', now(), '{"nome":"Telefone"}');

insert into t select 'codigo_tia', codigo from public.convites where id = 'd0000000-0000-4000-8000-000000000001';
insert into t select 'token_tia', token::text from public.convites where id = 'd0000000-0000-4000-8000-000000000001';

-- ---------------------------------------------------------------------------
-- Crítico: conta sem e-mail não aceita nem recusa convite
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entrar('e0000000-0000-4000-8000-000000000023');
select throws_ok(format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_tia')),
  'P0001', 'email_nao_confirmado', 'Conta sem e-mail não aceita convite');
select is(public.eh_guardiao('b0000000-0000-4000-8000-000000000001'), false, 'Conta sem e-mail não entrou na Souza');
select throws_ok($$ select public.recusar_convite('d0000000-0000-4000-8000-000000000001') $$,
  'P0001', 'email_nao_confirmado', 'Conta sem e-mail não recusa convite');
select is_empty($$ select 1 from public.listar_meus_convites() $$, 'Conta sem e-mail não lista convites');

-- ---------------------------------------------------------------------------
-- E-mail não confirmado não aceita nem vê o convite
-- ---------------------------------------------------------------------------
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001', 'ana@souza.example');
insert into t select 'codigo_sc', codigo
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'semconfirmar@exemplo.example', 'outro');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000022', 'semconfirmar@exemplo.example');
select throws_ok(format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_sc')),
  'P0001', 'email_nao_confirmado', 'E-mail não confirmado não aceita convite');
select is_empty($$ select 1 from public.convites $$, 'E-mail não confirmado não lê convites pela tabela');
select is_empty($$ select 1 from public.listar_meus_convites() $$, 'E-mail não confirmado não lista convites');

-- ---------------------------------------------------------------------------
-- Mensagem de erro não revela se o código de outra pessoa existe
-- ---------------------------------------------------------------------------
select pg_temp.entrar('e0000000-0000-4000-8000-000000000024', 'outra@exemplo.example');
select throws_ok(format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_tia')),
  'P0001', 'convite_nao_encontrado', 'Código de outro e-mail responde como inexistente');

reset role;
update public.convites set expira_em = now() - interval '1 minute' where id = 'd0000000-0000-4000-8000-000000000001';
set local role authenticated;
select throws_ok(format('select public.aceitar_convite(%L)', (select valor from t where chave = 'codigo_tia')),
  'P0001', 'convite_nao_encontrado', 'Código vencido de outro e-mail também responde como inexistente');
select throws_ok($$ select public.recusar_convite('d0000000-0000-4000-8000-000000000001') $$,
  'P0001', 'convite_nao_encontrado', 'Outro e-mail não recusa o convite');
reset role;
update public.convites set expira_em = now() + interval '7 days' where id = 'd0000000-0000-4000-8000-000000000001';
set local role authenticated;

-- ---------------------------------------------------------------------------
-- Confirmado: vê pela tabela e aceita pelo link (token)
-- ---------------------------------------------------------------------------
select pg_temp.entrar('e0000000-0000-4000-8000-000000000021', 'tia@exemplo.example');
select results_eq($$ select email from public.convites $$, array['tia@exemplo.example'],
  'E-mail confirmado lê o próprio convite pela tabela');
select is(public.aceitar_convite(p_token => (select valor::uuid from t where chave = 'token_tia')),
  'b0000000-0000-4000-8000-000000000001'::uuid, 'Tia aceita pelo link (token)');
select is(public.eh_guardiao('b0000000-0000-4000-8000-000000000001'), true, 'Tia agora é Guardiã da Souza');

-- ---------------------------------------------------------------------------
-- Validações com chave estável
-- ---------------------------------------------------------------------------
select throws_ok($$ select public.criar_guilda('   ', 'mae') $$, 'P0001', 'nome_invalido', 'Nome em branco');
select throws_ok(format('select public.criar_guilda(%L, %L)', repeat('a', 61), 'mae'),
  'P0001', 'nome_invalido', 'Nome com mais de 60 caracteres');
select throws_ok($$ select public.criar_guilda('Guilda Nova', null) $$, 'P0001', 'papel_invalido', 'Papel nulo ao criar guilda');

select pg_temp.entrar('a0000000-0000-4000-8000-000000000001', 'ana@souza.example');
select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'x@exemplo.example', null) $$,
  'P0001', 'papel_invalido', 'Papel nulo ao convidar');
select throws_ok(format('select * from public.convidar_guardiao(%L, %L, %L)',
                        'b0000000-0000-4000-8000-000000000001', repeat('a', 250) || '@x.example', 'outro'),
  'P0001', 'email_invalido', 'E-mail com mais de 254 caracteres');

-- ---------------------------------------------------------------------------
-- Convidar de novo depois de vencido
-- ---------------------------------------------------------------------------
insert into t select 'venc_1', convite_id::text
  from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'outra@exemplo.example', 'outro');
reset role;
update public.convites set expira_em = now() - interval '1 minute' where id = (select valor::uuid from t where chave = 'venc_1');
set local role authenticated;
select lives_ok($$ insert into t select 'venc_2', convite_id::text
                   from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'outra@exemplo.example', 'outro') $$,
  'Convite vencido não impede convidar de novo');
select is((select status::text from public.convites where id = (select valor::uuid from t where chave = 'venc_1')),
  'cancelado', 'O convite vencido foi cancelado');

-- ---------------------------------------------------------------------------
-- Reenviar: renova prazo e link, registra quem reenviou, só Guardião da guilda
-- ---------------------------------------------------------------------------
reset role;
update public.convites set expira_em = now() + interval '1 day' where id = (select valor::uuid from t where chave = 'venc_2');
insert into t select 'token_venc_2', token::text from public.convites where id = (select valor::uuid from t where chave = 'venc_2');
set local role authenticated;

select pg_temp.entrar('e0000000-0000-4000-8000-000000000024', 'outra@exemplo.example');
select throws_ok($$ select * from public.reenviar_convite((select valor::uuid from t where chave = 'venc_2')) $$,
  'P0001', 'convite_nao_encontrado', 'Quem não é Guardião da guilda não reenvia');

select pg_temp.entrar('a0000000-0000-4000-8000-000000000002', 'carlos@souza.example');
insert into t select 'reenvio', token::text || '|' || expira_em::text
  from public.reenviar_convite((select valor::uuid from t where chave = 'venc_2'));
select isnt(split_part((select valor from t where chave = 'reenvio'), '|', 1), (select valor from t where chave = 'token_venc_2'),
  'Reenviar gera link (token) novo');
select is(split_part((select valor from t where chave = 'reenvio'), '|', 2)::timestamptz, now() + interval '7 days',
  'Reenviar renova o prazo para 7 dias');

select pg_temp.entrar('e0000000-0000-4000-8000-000000000024', 'outra@exemplo.example');
select results_eq($$ select convidado_por_nome from public.listar_meus_convites() $$, array['Carlos'],
  'Quem reenviou passa a aparecer como quem convidou');

-- ---------------------------------------------------------------------------
-- Já é Guardião: mensagem sem gênero fixo
-- ---------------------------------------------------------------------------
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001', 'ana@souza.example');
select throws_ok($$ select * from public.convidar_guardiao('b0000000-0000-4000-8000-000000000001', 'carlos@souza.example', 'pai') $$,
  'P0001', 'ja_e_guardiao', 'Convidar quem já é Guardião');
select is(pg_temp.hint_ja_e_guardiao(), 'Essa pessoa já faz parte desta guilda.', 'Mensagem sem gênero fixo');

select * from finish();
rollback;
