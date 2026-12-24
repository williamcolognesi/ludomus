-- US-B01 · Um Guardião da Guilda Martins não lê nada da Guilda Souza, nem pela API.
-- Simula o PostgREST: papel `authenticated` + claims do JWT em request.jwt.claims.
-- Depende do seed (Guilda Souza com UUIDs fixos).
begin;
select plan(27);

-- ---------------------------------------------------------------------------
-- Preparação (como postgres): Guilda Martins com um Guardião só
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data)
values ('e0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
        'bruno@martins.example', '{"nome":"Bruno"}');

insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000001', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000001');

insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'pai');

-- Sanidade: o seed existe (senão os testes de "vazio" passariam à toa)
select is((select count(*)::int from public.jogadores where guilda_id = 'b0000000-0000-4000-8000-000000000001'),
          2, 'seed: Guilda Souza tem 2 jogadores');

-- ---------------------------------------------------------------------------
-- Como Bruno (Guilda Martins)
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"e0000000-0000-4000-8000-000000000001","role":"authenticated","email":"bruno@martins.example"}', true);

-- Leitura: nada da Souza
select is_empty($$ select 1 from public.guildas where id = 'b0000000-0000-4000-8000-000000000001' $$,
  'Martins não lê a Guilda Souza');
select is_empty($$ select 1 from public.guardioes_guildas where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  'Martins não lê os vínculos da Souza');
select is_empty($$ select 1 from public.convites where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  'Martins não lê os convites da Souza');
select is_empty($$ select 1 from public.jogadores where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  'Martins não lê os jogadores da Souza');
select is_empty($$ select 1 from public.guardioes where id::text like 'a0000000-%' $$,
  'Martins não lê o perfil de Ana, Carlos e Rosa');
select is(public.eh_guardiao('b0000000-0000-4000-8000-000000000001'), false,
  'eh_guardiao(Souza) é falso para Martins');

-- Leitura: vê só o que é dele
select results_eq($$ select nome from public.guildas $$, array['Guilda Martins'],
  'Martins vê só a própria guilda');
select results_eq($$ select nome from public.guardioes $$, array['Bruno'],
  'Martins vê só o próprio perfil');

-- Escrita na Souza: bloqueada
select throws_ok(
  $$ insert into public.jogadores (guilda_id, nome, faixa_idade)
     values ('b0000000-0000-4000-8000-000000000001', 'Intruso', '9_10') $$,
  '42501', null, 'Martins não cria jogador na Souza');
select throws_ok(
  $$ insert into public.convites (guilda_id, email, papel)
     values ('b0000000-0000-4000-8000-000000000001', 'bruno@martins.example', 'pai') $$,
  '42501', null, 'Martins não cria convite na Souza');
select throws_ok(
  $$ insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
     values ('b0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'pai') $$,
  '42501', null, 'Martins não se vincula sozinho à Souza');

-- Update na Souza não afeta nada (RLS filtra as linhas); conferido abaixo como postgres
update public.guildas set nome = 'Hackeada' where id = 'b0000000-0000-4000-8000-000000000001';
update public.jogadores set nome = 'Hackeado' where guilda_id = 'b0000000-0000-4000-8000-000000000001';
-- Excluir é só por função, com aviso e limpeza (US-B09)
select throws_ok(
  $$ delete from public.jogadores where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'Martins não exclui jogador da Souza');
select throws_ok(
  $$ delete from public.guardioes_guildas where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'Martins não tira Guardião da Souza');
select throws_ok(
  $$ update public.convites set status = 'cancelado' where guilda_id = 'b0000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'Martins não altera convites direto (só por RPC)');

-- Último Guardião não sai
select throws_ok(
  $$ select public.sair_da_guilda('f0000000-0000-4000-8000-000000000001') $$,
  'P0001', 'ultimo_guardiao', 'O último Guardião da Martins não pode sair');

-- ---------------------------------------------------------------------------
-- Conferência como postgres: a Souza ficou intacta
-- ---------------------------------------------------------------------------
reset role;
select is((select nome from public.guildas where id = 'b0000000-0000-4000-8000-000000000001'),
  'Guilda Souza', 'Nome da Souza não mudou');
select is((select count(*)::int from public.jogadores
           where guilda_id = 'b0000000-0000-4000-8000-000000000001' and nome in ('Lia', 'Theo')),
  2, 'Jogadores da Souza intactos');
select is((select count(*)::int from public.guardioes_guildas where guilda_id = 'b0000000-0000-4000-8000-000000000001'),
  3, 'Vínculos da Souza intactos');
select is((select status from public.convites where id = 'd0000000-0000-4000-8000-000000000001'),
  'pendente'::public.status_convite, 'Convite da Souza continua pendente');

-- ---------------------------------------------------------------------------
-- Controle positivo: Ana (Souza) vê a própria guilda
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated","email":"ana@souza.example"}', true);

select results_eq($$ select nome from public.guildas $$, array['Guilda Souza'], 'Ana vê a Guilda Souza');
select is((select count(*)::int from public.jogadores), 2, 'Ana vê os 2 jogadores');
select is((select count(*)::int from public.guardioes), 3, 'Ana vê os 3 Guardiões da Souza');
select is_empty($$ select 1 from public.guildas where id = 'f0000000-0000-4000-8000-000000000001' $$,
  'Ana não lê a Guilda Martins');
select throws_ok(
  $$ update public.jogadores set guilda_id = 'f0000000-0000-4000-8000-000000000001'
     where id = 'c0000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'Jogador não muda de guilda');

-- ---------------------------------------------------------------------------
-- Sem login (anon): nenhuma tabela é acessível
-- ---------------------------------------------------------------------------
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
select throws_ok($$ select 1 from public.jogadores $$, '42501', null, 'anon não lê jogadores');
select throws_ok($$ select 1 from public.guildas $$,   '42501', null, 'anon não lê guildas');

select * from finish();
rollback;
