-- Nome do Guardião para o jogador, nível do herói e "Pedido para o jogador".
-- Depende do seed (Guilda Souza: Ana a0..01 mãe, Carlos a0..02 pai, Rosa a0..03 avó; Lia c0..01, Theo c0..02).
begin;
select plan(24);

create function pg_temp.g(n int) returns uuid language sql immutable as $$
  select ('a0000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.nome(n int) returns text language sql as $$
  select public.guardiao_para_o_jogador('b0000000-0000-4000-8000-000000000001', pg_temp.g(n)) $$;
create function pg_temp.salva(p_conf public.confirmacao_missao, p_pedido text, p_id uuid default null) returns uuid language sql as $$
  select public.salvar_missao('b0000000-0000-4000-8000-000000000001', 'Teste do pedido', 'bed',
    array['c0000000-0000-4000-8000-000000000001']::uuid[], 'manha', 'todo_dia', p_conf,
    p_pedido => p_pedido, p_missao_id => p_id) $$;
create function pg_temp.pedido() returns text language sql as $$
  select pedido from public.missoes where titulo = 'Teste do pedido' $$;

-- ---------------------------------------------------------------------------
-- Relação + primeiro nome
-- ---------------------------------------------------------------------------
select is(pg_temp.nome(1), 'Mãe Ana', 'mãe');
select is(pg_temp.nome(2), 'Pai Carlos', 'pai');
select is(pg_temp.nome(3), 'Avó Rosa', 'avó');
update public.guardioes set nome = 'José Carlos Souza' where id = pg_temp.g(2);
select is((select string_agg(n, ', ' order by i) from (
  select i, p, public.guardiao_para_o_jogador(gg.guilda_id, gg.usuario_id) n
    from public.guardioes_guildas gg cross join lateral (select 1 i, gg.papel p) x where gg.usuario_id = pg_temp.g(2)) t),
  'Pai José', 'só o primeiro nome');
create function pg_temp.com(p public.papel_guardiao) returns text language plpgsql as $$ begin
  update public.guardioes_guildas set papel = p where usuario_id = pg_temp.g(2);
  return pg_temp.nome(2); end $$;
select is(pg_temp.com('avo_masc'), 'Avô José', 'avô');
select is(pg_temp.com('tia'), 'Tia José', 'tia');
select is(pg_temp.com('tio'), 'Tio José', 'tio');
select is(pg_temp.com('professora'), 'Professora José', 'professora');
select is(pg_temp.com('professor'), 'Professor José', 'professor');
select is(pg_temp.com('outro'), 'José', 'com Outro, só o nome');
select is(pg_temp.nome(99), null, 'quem não está na guilda: nulo');

-- ---------------------------------------------------------------------------
-- Nível
-- ---------------------------------------------------------------------------
select results_eq($$ select x, n.numero, n.xp, n.xp_do_proximo
    from unnest(array[0, 99, 100, 299, 300, 599, 600, 920, 2099, 2100, 4499, 4500, 6599, 6600, 1000000]) x,
         lateral public.nivel_do_xp(x, 100) n $$,
  $$ values (0, 1, 0, 100), (99, 1, 99, 100), (100, 2, 0, 200), (299, 2, 199, 200), (300, 3, 0, 300), (599, 3, 299, 300),
            (600, 4, 0, 400), (920, 4, 320, 400), (2099, 6, 599, 600), (2100, 7, 0, 700), (4499, 9, 899, 900),
            (4500, 10, 0, 1000), (6599, 11, 1099, 1100), (6600, 12, 0, 1200), (1000000, 141, 13000, 14100) $$,
  'os limites do documento, e a conta não para no 12');
select results_eq($$ select n.numero, n.xp, n.xp_do_proximo from public.nivel_do_xp(150, 50) n $$,
  $$ values (3, 0, 150) $$, 'habilidade: 50 × n');
select is((select count(*)::int from generate_series(1, 300) k, lateral public.nivel_do_xp(50 * k * (k - 1), 100) n
            where n.numero <> k or n.xp <> 0), 0, 'sem erro de arredondamento na virada de cada nível');

delete from public.lancamentos_xp;
create function pg_temp.xp(p_total int) returns text language plpgsql as $$ begin
  delete from public.lancamentos_xp;
  insert into public.lancamentos_xp (guilda_id, jogador_id, ocorrencia_id, habilidade, xp)
  select o.guilda_id, o.jogador_id, o.id, o.habilidade, p_total from (
    select distinct on (jogador_id) * from public.missoes_dia order by jogador_id, id) o;
  return (select string_agg(n.titulo || ' ' || n.numero, ', ' order by j.nome)
            from public.jogadores j, lateral public.nivel_do_heroi(j.id) n where j.nome in ('Lia', 'Theo')); end $$;
select is((select n.numero from public.nivel_do_heroi('c0000000-0000-4000-8000-000000000001') n), 1, 'sem XP: nível 1');
select is(pg_temp.xp(300), 'Aprendiz 3, Novato 3', 'títulos 1 a 3');
select is(pg_temp.xp(600), 'Aventureiro 4, Veterano 4', 'títulos 4 a 6');
select is(pg_temp.xp(2100), 'Campeão 7, Elite 7', 'títulos 7 a 9');
select is(pg_temp.xp(4500), 'Lenda 10, Lenda 10', 'títulos 10 em diante');

-- ---------------------------------------------------------------------------
-- Pedido para o jogador
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}', true);
select pg_temp.salva('foto', '  Tire uma foto da cama arrumada ');
select is(pg_temp.pedido(), 'Tire uma foto da cama arrumada', 'guarda o pedido, sem espaços sobrando');
select pg_temp.salva('foto', '   ', (select id from public.missoes where titulo = 'Teste do pedido'));
select is(pg_temp.pedido(), null, 'vazio: o app usa o padrão');
select pg_temp.salva('frase', 'Conta do livro', (select id from public.missoes where titulo = 'Teste do pedido'));
select is(pg_temp.pedido(), 'Conta do livro', 'editar muda o pedido');
select pg_temp.salva('na_hora', 'Conta do livro', (select id from public.missoes where titulo = 'Teste do pedido'));
select is(pg_temp.pedido(), null, 'sem prova, sem pedido');
select throws_ok($$ select pg_temp.salva('foto', repeat('a', 81)) $$, 'P0001', 'pedido_invalido', 'até 80 letras');

select * from finish();
rollback;
