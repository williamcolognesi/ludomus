-- US-B13 · Novidades do jogador.
-- Depende do seed (Guilda Souza b0..01; Ana a0..01; Lia c0..01; Theo c0..02).
begin;
select plan(24);

-- Começa com o sino vazio: o seed das missões aprova e devolve pelas funções da US-B03, que já avisam no sino.
delete from public.novidades;

-- Preparação (como postgres): outra guilda e as sessões da Lia e do Theo (passe só com sessao_id)
insert into auth.users (id, aud, role, email, raw_user_meta_data) values
  ('e0000000-0000-4000-8000-000000000041', 'authenticated', 'authenticated', 'bruno41@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000041', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000041');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000041', 'e0000000-0000-4000-8000-000000000041', 'pai');
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000041', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'novidades-lia'),
  ('f1000000-0000-4000-8000-000000000042', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'novidades-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000041', 'f2000000-0000-4000-8000-000000000041',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000042', 'f2000000-0000-4000-8000-000000000042',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

create temp table t (chave text primary key, id uuid);
grant select on t to authenticated;
create function pg_temp.entrar(p_uid uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.jogar(p_sessao uuid) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('role', 'authenticated', 'sessao_id', p_sessao)::text, true);
$$;
create function pg_temp.id(p text) returns uuid language sql as $$ select id from t where chave = p $$;
grant execute on function pg_temp.entrar(uuid), pg_temp.jogar(uuid), pg_temp.id(text) to authenticated;

-- Criar
insert into t values
  ('lia', public._criar_novidade('c0000000-0000-4000-8000-000000000001', 'missao_para_revisar',
    'O Guardião pediu para revisar: Arrumar a cama', '90000000-0000-4000-8000-000000000001')),
  ('theo', public._criar_novidade('c0000000-0000-4000-8000-000000000002', 'missao_confirmada', 'Missão confirmada: Ler 20 minutos'));
select is((select guilda_id from public.novidades where id = pg_temp.id('lia')),
  'b0000000-0000-4000-8000-000000000001'::uuid, 'A guilda da novidade vem do jogador');
select is((select vista_em from public.novidades where id = pg_temp.id('lia')), null, 'A novidade nasce não vista');
select throws_ok($$ select public._criar_novidade('c0000000-0000-4000-8000-0000000000ff', 'missao_confirmada', 'x') $$,
  'P0001', 'jogador_nao_encontrado', 'Jogador inexistente é recusado');
select throws_ok($$ select public._criar_novidade('c0000000-0000-4000-8000-000000000001', 'missao_confirmada', '  ') $$,
  '23514', null, 'Novidade sem texto é recusada');

-- Idades diferentes, para o filtro do sino (todas da Lia)
insert into public.novidades (id, guilda_id, jogador_id, tipo, texto, criado_em, vista_em)
select v.id::uuid, 'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001',
       'missao_confirmada', v.texto, now() - v.criada, now() - v.vista
from (values
  ('91000000-0000-4000-8000-000000000001', 'vista recente',         interval '2 days',  interval '1 day'),
  ('91000000-0000-4000-8000-000000000002', 'antiga vista ontem',    interval '10 days', interval '1 day'),
  ('91000000-0000-4000-8000-000000000003', 'vista ha 8 dias',       interval '9 days',  interval '8 days'),
  ('91000000-0000-4000-8000-000000000004', 'nao vista de 20 dias',  interval '20 days', null),
  ('91000000-0000-4000-8000-000000000005', 'nao vista de 31 dias',  interval '31 days', null)
) as v (id, texto, criada, vista);

-- Quem pode o quê
set local role anon;
select throws_ok($$ select * from public.novidades $$, '42501', null, 'anon não lê novidades');
select throws_ok($$ select * from public.minhas_novidades() $$, '42501', null, 'anon não abre o sino');
select throws_ok($$ select public.marcar_novidades_vistas('{}') $$, '42501', null, 'anon não marca como vista');

set local role authenticated;
select pg_temp.jogar('f2000000-0000-4000-8000-000000000041');
select is((select count(distinct jogador_id)::int from public.novidades), 1, 'A Lia só lê as novidades dela');
select results_eq($$ select texto from public.minhas_novidades() $$,
  array['O Guardião pediu para revisar: Arrumar a cama', 'vista recente', 'nao vista de 20 dias', 'nao vista de 31 dias'],
  'O sino traz os últimos 7 dias e as não vistas, da mais nova para a mais antiga');
select throws_ok($$ insert into public.novidades (guilda_id, jogador_id, tipo, texto)
  values ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'missao_confirmada', 'x') $$,
  '42501', null, 'O jogador não cria novidade');
select throws_ok($$ update public.novidades set texto = 'x' $$, '42501', null, 'O jogador não muda o texto');
select throws_ok($$ delete from public.novidades $$, '42501', null, 'O jogador não apaga novidades');
select throws_ok($$ select public._criar_novidade('c0000000-0000-4000-8000-000000000001', 'missao_confirmada', 'x') $$,
  '42501', null, 'O app não chama _criar_novidade');

-- Marcar como vista
select is(public.marcar_novidades_vistas(array[pg_temp.id('lia'), pg_temp.id('theo')]), 1,
  'A Lia marca a dela; a do Theo é ignorada');
select is(public.marcar_novidades_vistas(array[pg_temp.id('lia')]), 0, 'Marcar de novo não muda nada');
select is(public.marcar_novidades_vistas(null), 0, 'Lista nula não dá erro');
select isnt((select vista_em from public.novidades where id = pg_temp.id('lia')), null, 'A novidade ficou vista');

select pg_temp.jogar('f2000000-0000-4000-8000-000000000042');
select results_eq($$ select id, vista_em is null from public.minhas_novidades() $$,
  $$ select pg_temp.id('theo'), true $$, 'O Theo vê só a dele, ainda não vista');

-- Guardiões
select pg_temp.entrar('a0000000-0000-4000-8000-000000000001');
select is((select count(distinct jogador_id)::int from public.novidades), 2, 'Ana lê as novidades da Lia e do Theo');
select is_empty($$ select 1 from public.minhas_novidades() $$, 'O sino do jogador fica vazio para a Ana');
select is(public.marcar_novidades_vistas(array[pg_temp.id('theo')]), 0, 'Guardião não marca a do jogador como vista');
select pg_temp.entrar('e0000000-0000-4000-8000-000000000041');
select is_empty($$ select 1 from public.novidades $$, 'Bruno, de outra guilda, não lê nada');

-- Excluir o jogador leva as novidades junto (LGPD, US-B09)
reset role;
delete from public.jogadores where id = 'c0000000-0000-4000-8000-000000000001';
select is_empty($$ select 1 from public.novidades where jogador_id = 'c0000000-0000-4000-8000-000000000001' $$,
  'Excluir a Lia apaga as novidades dela');
select is((select count(*)::int from public.novidades where id = pg_temp.id('theo')), 1, 'As do Theo ficam');

select * from finish();
rollback;
