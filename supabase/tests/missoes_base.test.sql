-- US-B03 · Base das missões: habilidades, datas no fuso de São Paulo, XP por dificuldade e sessão do jogador.
-- A sessão do jogador é um usuário do Auth com app_metadata {"tipo":"jogador","jogador_id":...}.
-- Depende do seed (Guilda Souza, Lia c0..01, Theo c0..02).
begin;
select plan(22);

-- ---------------------------------------------------------------------------
-- Datas
-- ---------------------------------------------------------------------------
select is(public.inicio_semana('2026-12-21'), '2026-12-21'::date, 'segunda é o início da própria semana');
select is(public.inicio_semana('2026-12-23'), '2026-12-21'::date, 'quarta volta para a segunda');
select is(public.inicio_semana('2026-12-27'), '2026-12-21'::date, 'domingo é o fim da semana que começou na segunda');
select is(public.inicio_semana('2026-12-28'), '2026-12-28'::date, 'a segunda seguinte começa outra semana');
select is(public.hoje_sp(), (now() at time zone 'America/Sao_Paulo')::date, 'hoje é a data de São Paulo');

-- ---------------------------------------------------------------------------
-- XP e habilidades
-- ---------------------------------------------------------------------------
select is(public.xp_da_dificuldade('facil'), 10, 'fácil dá 10 XP');
select is(public.xp_da_dificuldade('media'), 15, 'média dá 15 XP');
select is(public.xp_da_dificuldade('dificil'), 20, 'difícil dá 20 XP');
select is(public.xp_da_dificuldade('desafio'), 25, 'desafio dá 25 XP');

select results_eq(
  'select codigo, nome_kid, nome_teen from public.habilidades order by ordem',
  $$values ('cuidado', 'Cuidado', 'Vigor'), ('organizacao', 'Organização', 'Ordem'), ('estudos', 'Estudos', 'Intelecto')$$,
  'as 3 habilidades com o nome de cada faixa');

-- ---------------------------------------------------------------------------
-- Sessão da Lia (jogadora)
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"99000000-0000-4000-8000-000000000001","role":"authenticated",'
  '"app_metadata":{"tipo":"jogador","jogador_id":"c0000000-0000-4000-8000-000000000001"}}', true);

select is(public.meu_jogador_id(), 'c0000000-0000-4000-8000-000000000001'::uuid, 'Lia: meu_jogador_id é o dela');
select results_eq('select nome from public.jogadores', $$values ('Lia')$$, 'Lia só vê a própria linha em jogadores');
select results_eq('select nome from public.guardioes order by nome',
  $$values ('Ana'), ('Carlos'), ('Rosa')$$, 'Lia vê o nome dos Guardiões da guilda dela');
select is((select count(*)::int from public.guardioes_guildas), 3, 'Lia vê o papel dos 3 Guardiões');
select is_empty('select 1 from public.guildas', 'Lia não lê a tabela de guildas');
select is((select count(*)::int from public.habilidades), 3, 'Lia lê as habilidades');

-- ---------------------------------------------------------------------------
-- Sessões que não são de jogador válido
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated","email":"ana@souza.example"}', true);
select ok(public.meu_jogador_id() is null, 'Ana (Guardiã) não tem jogador');

select set_config('request.jwt.claims',
  '{"sub":"99000000-0000-4000-8000-000000000002","role":"authenticated",'
  '"app_metadata":{"tipo":"jogador","jogador_id":"c0000000-0000-4000-8000-0000000000ff"}}', true);
select ok(public.meu_jogador_id() is null, 'jogador excluído ou inexistente: sem jogador');
select is_empty('select 1 from public.jogadores', 'jogador inexistente não lê jogadores');
select is_empty('select 1 from public.guardioes', 'jogador inexistente não lê Guardiões');

select set_config('request.jwt.claims',
  '{"sub":"99000000-0000-4000-8000-000000000003","role":"authenticated",'
  '"app_metadata":{"jogador_id":"c0000000-0000-4000-8000-000000000001"}}', true);
select ok(public.meu_jogador_id() is null, 'sem tipo jogador no app_metadata: sem jogador');

-- ---------------------------------------------------------------------------
-- anon
-- ---------------------------------------------------------------------------
reset role;
set local role anon;
select throws_ok('select 1 from public.habilidades', '42501', null, 'anon não lê habilidades');

select * from finish();
rollback;
