-- US-B11 · Segurança da conta e dos aparelhos
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

create function pg_temp.entrar(p_usuario uuid, p_sessao uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_usuario, 'role', 'authenticated',
                                                            'session_id', p_sessao)::text, true);
$$;
create function pg_temp.sessao(p_usuario uuid, p_sessao uuid, p_ua text default 'Chrome') returns void language sql as $$
  insert into auth.sessions (id, user_id, created_at, updated_at, user_agent) values (p_sessao, p_usuario, now(), now(), p_ua);
$$;

insert into auth.users (id, email, raw_user_meta_data, created_at, email_confirmed_at) values
  ('e1100000-0000-4000-8000-000000000001', 'gui@b11.example', '{"nome":"Gui"}', now() - interval '30 days', now()),
  ('e1100000-0000-4000-8000-000000000002', 'nina@b11.example', '{"nome":"Nina"}', now(), now());
insert into public.guildas (id, nome) values ('e1200000-0000-4000-8000-000000000001', 'Guilda B11');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel) values
  ('e1200000-0000-4000-8000-000000000001', 'e1100000-0000-4000-8000-000000000001', 'pai'),
  ('e1200000-0000-4000-8000-000000000001', 'e1100000-0000-4000-8000-000000000002', 'mae');

-- Registro da entrada ------------------------------------------------------
select pg_temp.sessao('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000001');
select pg_temp.sessao('e1100000-0000-4000-8000-000000000002', 'e1300000-0000-4000-8000-000000000011');
select is((select avisar from public.entradas_da_conta where sessao_id = 'e1300000-0000-4000-8000-000000000001'), true,
  'conta antiga: a entrada nasce para avisar');
select is((select avisar from public.entradas_da_conta where sessao_id = 'e1300000-0000-4000-8000-000000000011'), false,
  'a entrada que cria a conta não avisa');
select is((select navegador from public.entradas_da_conta where sessao_id = 'e1300000-0000-4000-8000-000000000001'), 'Chrome',
  'guarda o navegador');
select pg_temp.sessao('e1100000-0000-4000-8000-000000000002', 'e1300000-0000-4000-8000-000000000012');
select is((select avisar from public.entradas_da_conta where sessao_id = 'e1300000-0000-4000-8000-000000000012'), true,
  'a segunda entrada da conta nova já avisa');
select is((select count(*)::int from public.entradas_para_avisar() where email like '%@b11.example'), 0,
  'espera 5 minutos o aparelho se identificar');

create temp table t (nome text, token text, novo boolean);
grant all on t to authenticated;
select pg_temp.entrar('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000001');
set local role authenticated;
insert into t select 'a', * from public.registrar_entrada(null, '  Notebook  ');
reset role;
select is((select novo from t where nome = 'a'), true, 'sem token, o aparelho é novo');
select is((select char_length(token) from t where nome = 'a'), 64, 'recebe um token para guardar');
select is((select count(*)::int from public.aparelhos_da_conta where token_hash = (select token from t where nome = 'a')), 0,
  'o banco guarda só o hash');
select results_eq($$select email, nome_do_guardiao, aparelho, navegador from public.entradas_para_avisar() where email like '%@b11.example'$$,
  $$values ('gui@b11.example', 'Gui', 'Notebook', 'Chrome')$$, 'aparelho novo entra na fila do e-mail');
select public.marcar_entrada_avisada('e1300000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.entradas_para_avisar() where email like '%@b11.example'), 0, 'avisado sai da fila');

select pg_temp.sessao('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000002');
select pg_temp.entrar('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000002');
set local role authenticated;
insert into t select 'b', * from public.registrar_entrada((select token from t where nome = 'a'));
reset role;
select is((select novo from t where nome = 'b'), false, 'com o token, o aparelho é conhecido');
select is((select token from t where nome = 'b'), (select token from t where nome = 'a'), 'e continua com o mesmo token');
select is((select count(*)::int from public.entradas_para_avisar() where email like '%@b11.example'), 0, 'conhecido não avisa');

select results_eq($$select novo from public.entradas_da_conta where usuario_id = 'e1100000-0000-4000-8000-000000000001' order by sessao_id$$,
  $$values (true), (false)$$, 'o registro diz se o aparelho era novo');

-- O token de uma conta não serve para outra.
select pg_temp.entrar('e1100000-0000-4000-8000-000000000002', 'e1300000-0000-4000-8000-000000000012');
set local role authenticated;
insert into t select 'c', * from public.registrar_entrada((select token from t where nome = 'a'));
insert into t select 'd', * from public.registrar_entrada((select token from t where nome = 'c'));
reset role;
select is((select novo from t where nome = 'c'), true, 'token de outra conta não vale');
select is((select count(*)::int from public.entradas_para_avisar() where email = 'nina@b11.example'), 1,
  'chamar de novo na mesma sessão não apaga o aviso');

-- Quem entrou e não se identificou.
select pg_temp.sessao('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000003', 'curl');
update public.entradas_da_conta set criado_em = now() - interval '6 minutes' where sessao_id = 'e1300000-0000-4000-8000-000000000003';
select is((select navegador from public.entradas_para_avisar() where email = 'gui@b11.example'), 'curl',
  'sem se identificar em 5 minutos, avisa');
delete from auth.sessions where id = 'e1300000-0000-4000-8000-000000000003';
select is((select count(*)::int from public.entradas_para_avisar() where email = 'gui@b11.example'), 1,
  'avisa mesmo se a sessão já acabou');
update public.entradas_da_conta set criado_em = now() - interval '25 hours' where sessao_id = 'e1300000-0000-4000-8000-000000000003';
select is((select count(*)::int from public.entradas_para_avisar() where email = 'gui@b11.example'), 0, 'aviso com mais de 1 dia não sai');

-- Sessão encerrada ---------------------------------------------------------
select pg_temp.entrar('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000003');
set local role authenticated;
select is(public.eh_guardiao('e1200000-0000-4000-8000-000000000001'), false, 'sessão encerrada: não é mais Guardião');
select throws_ok($$select public.meus_dados()$$, 'P0001', 'sessao_encerrada', 'sessão encerrada: funções recusam');
select throws_ok($$select * from public.registrar_entrada()$$, 'P0001', 'sessao_encerrada', 'e não registra aparelho');
select throws_ok($$select public.sair_de_todos_os_aparelhos()$$, 'P0001', 'sessao_encerrada', 'nem encerra as outras');
select is((select count(*)::int from public.guildas), 0, 'não lê a guilda');
select is((select count(*)::int from public.guardioes), 0, 'não lê nem o próprio perfil');
select is(public.meu_email_confirmado(), null, 'não vê convites');
with u as (update public.guardioes set nome = 'X' returning 1) select is((select count(*)::int from u), 0, 'não muda o próprio nome');
reset role;
select pg_temp.entrar('e1100000-0000-4000-8000-000000000002', 'e1300000-0000-4000-8000-000000000002');
select is(public.eh_guardiao('e1200000-0000-4000-8000-000000000001'), false, 'sessão de outra pessoa não vale');
select pg_temp.entrar('e1100000-0000-4000-8000-000000000001', 'e1300000-0000-4000-8000-000000000002');
set local role authenticated;
select is(public.eh_guardiao('e1200000-0000-4000-8000-000000000001'), true, 'as outras sessões continuam');
select is((select count(*)::int from public.guildas), 1, 'e leem a guilda');
select is(public.meus_dados() ? 'entradas', false, 'baixar meus dados não traz o registro de entradas');

-- Sair de todos os aparelhos ----------------------------------------------
reset role;
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash, conectado_por) values
  ('e1400000-0000-4000-8000-000000000001', 'e1200000-0000-4000-8000-000000000001', 'Meu', 'so_meu', 'b11-1', 'e1100000-0000-4000-8000-000000000001'),
  ('e1400000-0000-4000-8000-000000000002', 'e1200000-0000-4000-8000-000000000001', 'Sala', 'familia', 'b11-2', 'e1100000-0000-4000-8000-000000000001'),
  ('e1400000-0000-4000-8000-000000000003', 'e1200000-0000-4000-8000-000000000001', 'Lia', 'jogadores', 'b11-3', 'e1100000-0000-4000-8000-000000000001'),
  ('e1400000-0000-4000-8000-000000000004', 'e1200000-0000-4000-8000-000000000001', 'Nina', 'so_meu', 'b11-4', 'e1100000-0000-4000-8000-000000000002');
set local role authenticated;
select lives_ok($$select public.sair_de_todos_os_aparelhos()$$, 'sai de todos os aparelhos');
select is(public.eh_guardiao('e1200000-0000-4000-8000-000000000001'), false, 'inclusive deste');
reset role;
select is((select count(*)::int from auth.sessions where user_id = 'e1100000-0000-4000-8000-000000000001'), 0, 'nenhuma sessão sobra');
select is((select count(*)::int from auth.sessions where user_id = 'e1100000-0000-4000-8000-000000000002'), 2, 'as de outro Guardião ficam');
select results_eq($$select nome from public.aparelhos where token_hash like 'b11-%' and desconectado_em is not null$$,
  $$values ('Meu')$$, 'só o celular "Só meu" sai; o da família e o do jogador ficam');
select is((select count(*)::int from public.aparelhos_da_conta where usuario_id = 'e1100000-0000-4000-8000-000000000001'), 0,
  'os aparelhos conhecidos são esquecidos');

-- Guarda por 6 meses e permissões ------------------------------------------
update public.entradas_da_conta set criado_em = now() - interval '7 months' where sessao_id = 'e1300000-0000-4000-8000-000000000001';
update public.aparelhos_da_conta set ultimo_uso_em = now() - interval '7 months' where usuario_id = 'e1100000-0000-4000-8000-000000000002';
select public.apagar_dados_vencidos();
select is((select count(*)::int from public.entradas_da_conta where usuario_id = 'e1100000-0000-4000-8000-000000000001'), 2,
  'entrada com mais de 6 meses sai');
select is((select count(*)::int from public.aparelhos_da_conta where usuario_id = 'e1100000-0000-4000-8000-000000000002'), 0,
  'aparelho sem uso há 6 meses sai');
set local role authenticated;
select throws_ok($$select * from public.entradas_da_conta$$, '42501', null, 'cliente não lê as entradas');
select throws_ok($$select * from public.entradas_para_avisar()$$, '42501', null, 'cliente não lê a fila');
reset role;
select set_config('request.jwt.claims', '', true);
delete from auth.users where id = 'e1100000-0000-4000-8000-000000000002';
select is((select count(*)::int from public.entradas_da_conta where usuario_id = 'e1100000-0000-4000-8000-000000000002'), 0,
  'excluir a conta leva as entradas');

select * from finish();
rollback;
