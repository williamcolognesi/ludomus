-- US-B14 · Preferências do jogador.
-- Depende do seed (Guilda Souza b0..01; Ana a0..01; Lia c0..01; Theo c0..02).
begin;
select plan(28);

-- Preparação (como postgres): outra guilda com um jogador e as sessões da Lia e do Theo
insert into auth.users (id, aud, role, email, raw_user_meta_data) values
  ('e0000000-0000-4000-8000-000000000051', 'authenticated', 'authenticated', 'bruno51@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000051', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000051');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000051', 'e0000000-0000-4000-8000-000000000051', 'pai');
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000051', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', public._hash_token('prefs-lia')),
  ('f1000000-0000-4000-8000-000000000052', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', public._hash_token('prefs-theo'));
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000051', 'f2000000-0000-4000-8000-000000000051',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000052', 'f2000000-0000-4000-8000-000000000052',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

create function pg_temp.entrar(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.jogar(p_sessao uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('role', 'authenticated', 'sessao_id', p_sessao)::text, true);
$$;
create function pg_temp.padrao() returns jsonb language sql as $$
  select '{"tamanho_letra":"padrao","tipo_letra":"padrao","tema":"claro","alto_contraste":false,
           "modo_simples":false,"menos_movimento":false,"sons":true}'::jsonb;
$$;
grant execute on function pg_temp.entrar(uuid), pg_temp.jogar(uuid), pg_temp.padrao() to authenticated;

-- anon
set local role anon;
select throws_ok($$ select * from public.preferencias_jogador $$, '42501', null, 'anon não lê preferências');
select throws_ok($$ select public.minhas_preferencias() $$, '42501', null, 'anon não chama minhas_preferencias');

-- Sem linha salva: o padrão
set local role authenticated;
select pg_temp.jogar('f2000000-0000-4000-8000-000000000051');
select is(public.minhas_preferencias(), pg_temp.padrao(), 'Jogador sem linha salva recebe o padrão');

-- A Ana salva como o painel faz (upsert); a guilda errada é ignorada
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select lives_ok($$ insert into public.preferencias_jogador (jogador_id, guilda_id)
  values ('c0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000051') $$,
  'Ana cria a linha do Theo');
select is((select guilda_id from public.preferencias_jogador where jogador_id = 'c0000000-0000-4000-8000-000000000002'),
  'b0000000-0000-4000-8000-000000000001'::uuid, 'A guilda vem sempre do jogador');
select lives_ok($$ insert into public.preferencias_jogador as p (jogador_id, guilda_id, tema, tipo_letra, tamanho_letra, sons)
  values ('c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'claro', 'leituraFacil', 'maior', false)
  on conflict (jogador_id) do update set jogador_id = excluded.jogador_id, guilda_id = excluded.guilda_id, tema = excluded.tema $$,
  'Ana salva as preferências da Lia');
select lives_ok($$ insert into public.preferencias_jogador as p (jogador_id, guilda_id, tema)
  values ('c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'escuro')
  on conflict (jogador_id) do update set jogador_id = excluded.jogador_id, guilda_id = excluded.guilda_id, tema = excluded.tema $$,
  'Ana salva de novo');
select is((select count(*)::int from public.preferencias_jogador where jogador_id = 'c0000000-0000-4000-8000-000000000001'), 1,
  'Continua uma linha por jogador');
select throws_ok($$ update public.preferencias_jogador set tema = 'roxo' $$, '22P02', null, 'Tema desconhecido é recusado');
select throws_ok($$ delete from public.preferencias_jogador $$, '42501', null, 'Ninguém apaga a linha direto');
select is(public.minhas_preferencias(), null, 'minhas_preferencias é nula para a Ana');
select throws_ok($$ select public._preferencias_do_jogador('c0000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'O cliente não chama a função interna');

-- A Lia lê só as dela e não altera nada
select pg_temp.jogar('f2000000-0000-4000-8000-000000000051');
select is(public.minhas_preferencias(), pg_temp.padrao()
  || '{"tema":"escuro","tipo_letra":"leituraFacil","tamanho_letra":"maior","sons":false}',
  'A Lia recebe o que a Ana salvou');
select results_eq($$ select jogador_id from public.preferencias_jogador $$,
  $$ values ('c0000000-0000-4000-8000-000000000001'::uuid) $$, 'A Lia não vê a linha do Theo');
select is_empty($$ update public.preferencias_jogador set tema = 'claro' returning 1 $$, 'A Lia não altera as dela');
select throws_ok($$ insert into public.preferencias_jogador (jogador_id, guilda_id, tema)
  values ('c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'claro')
  on conflict (jogador_id) do update set tema = excluded.tema $$, '42501', null, 'Nem com upsert');

-- O padrão da tabela é o mesmo de quem não tem linha
select pg_temp.jogar('f2000000-0000-4000-8000-000000000052');
select is(public.minhas_preferencias(), pg_temp.padrao(), 'Linha só com os padrões da tabela = jogador sem linha');

-- Bruno, Guardião de outra guilda
select pg_temp.entrar('e0000000-0000-4000-8000-000000000051');
select is_empty($$ select 1 from public.preferencias_jogador $$, 'Bruno não lê as da Souza');
select is_empty($$ update public.preferencias_jogador set tema = 'claro' returning 1 $$, 'Bruno não altera as da Souza');
select throws_ok($$ insert into public.preferencias_jogador (jogador_id, guilda_id, tema)
  values ('c0000000-0000-4000-8000-000000000001', 'f0000000-0000-4000-8000-000000000051', 'claro')
  on conflict (jogador_id) do update set tema = excluded.tema $$, '42501', null, 'Bruno não altera dizendo que é da guilda dele');
reset role;
delete from public.preferencias_jogador where jogador_id = 'c0000000-0000-4000-8000-000000000002';
set local role authenticated;
select throws_ok($$ insert into public.preferencias_jogador (jogador_id, guilda_id)
  values ('c0000000-0000-4000-8000-000000000002', 'f0000000-0000-4000-8000-000000000051') $$,
  '42501', null, 'Bruno não cria linha para jogador da Souza');

-- A lista do aparelho traz as preferências (Edge Function, service_role)
select throws_ok($$ select * from public.jogadores_do_aparelho('prefs-lia') $$, '42501', null,
  'O cliente não chama jogadores_do_aparelho');
set local role service_role;
select is((select preferencias ->> 'tema' from public.jogadores_do_aparelho('prefs-lia') where nome = 'Lia'), 'escuro',
  'A lista do aparelho traz as da Lia');
select is((select preferencias from public.jogadores_do_aparelho('prefs-lia') where nome = 'Theo'), pg_temp.padrao(),
  'E o padrão para o Theo, que não tem linha');

-- Sessão encerrada e aparelho desconectado
reset role;
update public.aparelhos set desconectado_em = now() where id = 'f1000000-0000-4000-8000-000000000051';
set local role authenticated;
select pg_temp.jogar('f2000000-0000-4000-8000-000000000051');
select is(public.minhas_preferencias(), null, 'Aparelho desconectado não lê preferências');
select is_empty($$ select 1 from public.preferencias_jogador $$, 'Nem pela tabela');

-- Excluir o jogador leva as preferências junto (LGPD, US-B09)
reset role;
select is((select count(*)::int from public.preferencias_jogador where jogador_id = 'c0000000-0000-4000-8000-000000000001'), 1,
  'A Lia tem preferências salvas');
delete from public.jogadores where id = 'c0000000-0000-4000-8000-000000000001';
select is_empty($$ select 1 from public.preferencias_jogador where jogador_id = 'c0000000-0000-4000-8000-000000000001' $$,
  'Excluir a Lia apaga as preferências dela');

select * from finish();
rollback;
