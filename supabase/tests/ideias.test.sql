-- US-B05 · Ideias do jogador: 3 esperando, virar missão e ficar para outra vez.
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(48);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
-- Um Guardião de outra guilda.
insert into auth.users (id, email) values ('a9000000-0000-4000-8000-000000000001', 'fora@exemplo.example');
insert into public.guildas (id, nome) values ('b9000000-0000-4000-8000-000000000001', 'Outra');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('b9000000-0000-4000-8000-000000000001', 'a9000000-0000-4000-8000-000000000001', 'mae');

create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'    then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'carlos' then '{"sub":"a0000000-0000-4000-8000-000000000002","role":"authenticated"}'
    when 'fora'   then '{"sub":"a9000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia'    then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}'
    when 'theo'   then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}'
    else '{"role":"authenticated"}' end, true) $$;
create function pg_temp.guilda() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
delete from public.sugestoes;
create function pg_temp.s(p text) returns uuid language sql as $$ select id from public.sugestoes where titulo = p $$;

select pg_temp.entra('lia');
select lives_ok($$select public.sugerir_missao(E' Regar\nas  plantas ', 'cuidado', 'hoje')$$, 'a Lia sugere');
select is((select titulo from public.sugestoes), 'Regar as plantas', 'texto limpo');
select throws_ok($$select public.sugerir_missao('  ', 'cuidado', 'hoje')$$, 'titulo_invalido');
select throws_ok($$select public.sugerir_missao(repeat('a', 61), 'cuidado', 'hoje')$$, 'titulo_invalido');
select throws_ok($$select public.sugerir_missao('  Oi ', 'cuidado', 'hoje')$$, 'titulo_invalido');
select throws_ok($$select public.sugerir_missao('Ler', 'nada', 'hoje')$$, 'habilidade_invalida');
select throws_ok($$select public.sugerir_missao('Ler', 'cuidado', null)$$, 'quando_invalido');
select is((public.minhas_ideias() ->> 'pode_sugerir')::boolean, true, 'ainda pode');
select public.sugerir_missao('Bolo', 'organizacao', 'semana');
select public.sugerir_missao('Bolo', 'organizacao', 'semana');
select is((public.minhas_ideias() ->> 'esperando')::int, 3, 'ideia repetida não é bloqueada');
select is((public.minhas_ideias() ->> 'pode_sugerir')::boolean, false, 'cheio');
select throws_ok($$select public.sugerir_missao('Mais uma', 'cuidado', 'hoje')$$, 'muitas_ideias');
select pg_temp.entra('theo');
select lives_ok($$select public.sugerir_missao('Violão', 'estudos', 'amanha')$$, 'o limite é por jogador');
select throws_ok($$select public.aprovar_sugestao(pg_temp.s('Violão'), 'facil', 5, public.hoje_sp(), 'tarde')$$, 'P0001', 'nao_autenticado', 'jogador não aprova a própria ideia');

select pg_temp.entra('fora');
select throws_ok($$select public.aprovar_sugestao(pg_temp.s('Violão'), 'facil', 5, public.hoje_sp(), 'tarde')$$, 'sugestao_nao_encontrada');
select throws_ok($$select public.deixar_para_depois(pg_temp.s('Violão'))$$, 'sugestao_nao_encontrada');

select pg_temp.entra('ana');
select throws_ok($$select public.aprovar_sugestao(pg_temp.s('Regar as plantas'), 'media', 10, public.hoje_sp() - 1, 'tarde')$$, 'P0001', 'repeticao_invalida', 'data que já passou');
select throws_ok($$select public.aprovar_sugestao(pg_temp.s('Regar as plantas'), null, 10, public.hoje_sp(), 'tarde')$$, 'dificuldade_invalida');
select throws_ok($$select public.aprovar_sugestao(pg_temp.s('Regar as plantas'), 'media', 10, public.hoje_sp(), 'tarde', repeat('a', 281))$$, 'recado_invalido');
select is((select status::text from public.sugestoes where titulo = 'Regar as plantas'), 'esperando', 'erro não muda nada');
select lives_ok($$select public.aprovar_sugestao(pg_temp.s('Regar as plantas'), 'media', 10, public.hoje_sp(), 'tarde', 'Boa!')$$, 'Ana aprova');
select results_eq($$select titulo, xp, moedas, periodo::text, data, jogador_id from public.missoes_dia where missao_id = (select missao_id from public.sugestoes where titulo = 'Regar as plantas')$$,
  $$values ('Regar as plantas', 15, 10, 'tarde', public.hoje_sp(), pg_temp.lia())$$, 'virou missão de hoje, com o que a Ana escolheu');
select is((select texto from public.novidades where tipo = 'ideia_aprovada'), 'Sua ideia virou missão: Regar as plantas', 'a Lia é avisada');
select pg_temp.entra('carlos');
select is(public.aprovar_sugestao(pg_temp.s('Regar as plantas'), 'desafio', 99, public.hoje_sp(), 'noite'), (select missao_id from public.sugestoes where titulo = 'Regar as plantas'), 'aprovar de novo devolve a mesma missão');
select is((select count(*)::int from public.missoes where titulo = 'Regar as plantas'), 1, 'sem criar outra');
select lives_ok($$select public.deixar_para_depois(pg_temp.s('Regar as plantas'), 'Não')$$, 'recusar depois não dá erro');
select is((select status::text from public.sugestoes where titulo = 'Regar as plantas'), 'virou_missao', 'nem muda');
select public.deixar_para_depois((select id from public.sugestoes where titulo = 'Bolo' limit 1), 'No sábado a gente faz!');
select is((select count(*)::int from public.novidades where tipo = 'ideia_para_depois'), 1, 'avisa que fica para outra vez');

select pg_temp.entra('lia');
select is((public.minhas_ideias() ->> 'esperando')::int, 1, 'as vagas voltam');
select is((select x -> 'missao' ->> 'xp' from jsonb_array_elements(public.minhas_ideias() -> 'ideias') x where x ->> 'status' = 'virou_missao'), '15', 'mostra o XP da missão');
select is((select x ->> 'de' from jsonb_array_elements(public.minhas_ideias() -> 'ideias') x where x ->> 'status' = 'para_depois'), 'Pai Carlos', 'e quem respondeu');
update public.sugestoes set respondido_em = now() - interval '31 days', criado_em = now() - interval '60 days' where status <> 'esperando';
update public.sugestoes set criado_em = now() - interval '60 days' where status = 'esperando';
select is(jsonb_array_length(public.minhas_ideias() -> 'ideias'), 1, 'respondida sai em 30 dias; a que espera fica');

set local role authenticated;
select is((select count(*)::int from public.sugestoes), 3, 'a Lia vê só as dela');
select throws_ok($$update public.sugestoes set status = 'virou_missao'$$, '42501', null, 'ninguém grava direto');
select pg_temp.entra('ana');
select is((select count(*)::int from public.sugestoes), 4, 'a Ana vê as da guilda');
select pg_temp.entra('fora');
select is((select count(*)::int from public.sugestoes), 0, 'outra guilda não vê');

-- Como está a missão que a ideia virou, com o papel que o app usa -------------
reset role;
delete from public.sugestoes;
create function pg_temp.m(p text) returns jsonb language sql as $$
  select x -> 'missao' from jsonb_array_elements(public.minhas_ideias() -> 'ideias') x where x ->> 'titulo' = p $$;
grant execute on function pg_temp.m(text), pg_temp.s(text), pg_temp.entra(text) to authenticated;
set local role authenticated;
select pg_temp.entra('lia');
select public.sugerir_missao('De hoje', 'cuidado', 'hoje');
select public.sugerir_missao('De depois', 'cuidado', 'semana');
select pg_temp.entra('ana');
select public.aprovar_sugestao(pg_temp.s('De hoje'), 'media', 10, public.hoje_sp(), 'tarde');
select public.aprovar_sugestao(pg_temp.s('De depois'), 'facil', 5, public.hoje_sp() + 3, 'noite');
select pg_temp.entra('lia');
select is(pg_temp.m('De depois') - 'feita_em', jsonb_build_object('data', public.hoje_sp() + 3, 'periodo', 'noite', 'moedas', 5, 'xp', 10, 'situacao', 'vai_aparecer'),
  'a de outro dia já diz quando vai aparecer');
select is((select count(*)::int from public.missoes where titulo = 'De depois'), 0, 'mas a missão em si continua escondida até o dia');
select is(pg_temp.m('De hoje') ->> 'situacao', 'no_meu_dia', 'a de hoje já está no Meu dia');
select pg_temp.entra('theo');
select is(jsonb_array_length(public.minhas_ideias() -> 'ideias'), 0, 'o Theo não vê as ideias da Lia');
reset role;
update public.missoes_dia set status = 'aguardando', feita_em = now(), contou_em = public.hoje_sp() where titulo = 'De hoje';
select pg_temp.entra('lia');
select is(pg_temp.m('De hoje') ->> 'situacao', 'feita', 'feita, mesmo esperando o Guardião');
select is(pg_temp.m('De hoje') ->> 'feita_em', public.hoje_sp()::text, 'e quando');
update public.missoes_dia set status = 'devolvida', devolvido_em = now() where titulo = 'De hoje';
select is(pg_temp.m('De hoje') ->> 'situacao', 'no_meu_dia', 'devolvida volta ao Meu dia');
select is(pg_temp.m('De hoje') -> 'feita_em', 'null'::jsonb, 'e deixa de estar feita');
update public.missoes set removida_em = now() where titulo = 'De hoje';
select is(pg_temp.m('De hoje'), 'null'::jsonb, 'missão que saiu do app: nula');
select ok(not has_function_privilege('anon', 'public.minhas_ideias()', 'execute'), 'só quem entrou chama');
select ok(not has_function_privilege('anon', 'public.sugerir_missao(text, text, public.quando_sugestao)', 'execute'), 'nem sugere');

set local role authenticated;
select pg_temp.entra('ninguem');
select is(public.minhas_ideias(), null, 'sessão acabada: nulo');
select throws_ok($$select public.sugerir_missao('X', 'cuidado', 'hoje')$$, 'nao_e_jogador');
reset role;

select * from finish();
rollback;
