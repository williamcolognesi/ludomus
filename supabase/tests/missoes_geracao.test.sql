-- US-B03 · Geração das ocorrências da semana: segue a regra de repetição, copia os valores e roda de novo sem duplicar.
-- As expectativas são relativas a hoje_sp(), para o teste valer em qualquer dia da semana.
-- Depende do seed (Guilda Souza, Lia c0..01, Theo c0..02).
begin;
select plan(20);

create temp table m (nome text primary key, id uuid not null) on commit drop;

-- Missões de teste (como postgres). Ids gerados; guardados na tabela temporária pelo nome.
with nova as (
  insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao, dias_semana, data_unica, dificuldade, moedas, removida_em)
  values
    ('b0000000-0000-4000-8000-000000000001', 'Todo dia',   'bed',  'manha', 'todo_dia',    null,      null,                 'dificil', 7, null),
    ('b0000000-0000-4000-8000-000000000001', 'Do passado', 'book', 'tarde', 'todo_dia',    null,      null,                 'facil',   5, null),
    ('b0000000-0000-4000-8000-000000000001', 'Seg qua sex','run',  'tarde', 'dias_semana', '{1,3,5}', null,                 'facil',   5, null),
    ('b0000000-0000-4000-8000-000000000001', 'Uma vez',    'box',  'noite', 'uma_vez',     null,      public.hoje_sp() + 1, 'facil',   5, null),
    ('b0000000-0000-4000-8000-000000000001', 'Removida',   'bag',  'noite', 'todo_dia',    null,      null,                 'facil',   5, now())
  returning id, titulo
)
insert into m select titulo, id from nova;

insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
select m.id, 'c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001' from m;
insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
select m.id, 'c0000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001' from m where nome = 'Uma vez';

create function pg_temp.mid(p text) returns uuid language sql as $$ select id from m where nome = p $$;
create function pg_temp.seg() returns date language sql as $$ select public.inicio_semana(public.hoje_sp()) $$;

-- ---------------------------------------------------------------------------
-- todo_dia
-- ---------------------------------------------------------------------------
select is(public.gerar_ocorrencias(pg_temp.mid('Todo dia'), public.hoje_sp(), pg_temp.seg() + 6),
          (pg_temp.seg() + 6 - public.hoje_sp() + 1)::int, 'todo_dia: um dia por data de hoje até domingo');
select is(public.gerar_ocorrencias(pg_temp.mid('Todo dia'), public.hoje_sp(), pg_temp.seg() + 6),
          0, 'rodar de novo não gera nada');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Todo dia')),
          (pg_temp.seg() + 6 - public.hoje_sp() + 1)::int, 'rodar de novo não duplica');
select results_eq(
  $$select distinct xp, moedas, titulo, icone, habilidade, periodo::text, confirmacao::text, status::text
    from public.missoes_dia where missao_id = pg_temp.mid('Todo dia')$$,
  $$values (20, 7, 'Todo dia', 'bed', 'cuidado', 'manha', 'na_hora', 'pendente')$$,
  'copia título, ícone, habilidade, período, confirmação e moedas; difícil dá 20 XP; nasce pendente');

-- ---------------------------------------------------------------------------
-- Passado
-- ---------------------------------------------------------------------------
do $$ begin perform public.gerar_ocorrencias(pg_temp.mid('Do passado'), pg_temp.seg(), pg_temp.seg() + 6); end $$;
select is((select min(data) from public.missoes_dia where missao_id = pg_temp.mid('Do passado')),
          public.hoje_sp(), 'sem permissão, não gera antes de hoje');
select is(public.gerar_ocorrencias(pg_temp.mid('Do passado'), pg_temp.seg(), pg_temp.seg() + 6, true),
          (public.hoje_sp() - pg_temp.seg())::int, 'com permissão (só o seed), completa os dias passados');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Do passado')),
          7, 'semana inteira com permissão');

-- ---------------------------------------------------------------------------
-- dias_semana, uma_vez, vários jogadores, removida
-- ---------------------------------------------------------------------------
select is(public.gerar_ocorrencias(pg_temp.mid('Seg qua sex'), pg_temp.seg(), pg_temp.seg() + 6, true),
          3, 'dias_semana {1,3,5}: 3 dias na semana');
select is_empty($$select 1 from public.missoes_dia
                  where missao_id = pg_temp.mid('Seg qua sex') and extract(dow from data) not in (1, 3, 5)$$,
  'só segunda, quarta e sexta');
select is(public.gerar_ocorrencias(pg_temp.mid('Uma vez'), public.hoje_sp(), public.hoje_sp() + 7),
          2, 'uma_vez: um dia para cada um dos 2 jogadores');
select results_eq($$select distinct data from public.missoes_dia where missao_id = pg_temp.mid('Uma vez')$$,
  $$select public.hoje_sp() + 1$$, 'uma_vez: só na data marcada');
select is((select count(distinct jogador_id)::int from public.missoes_dia where missao_id = pg_temp.mid('Uma vez')),
          2, 'gera para Lia e Theo');
select is(public.gerar_ocorrencias(pg_temp.mid('Removida'), public.hoje_sp(), pg_temp.seg() + 6),
          0, 'missão removida não gera');

-- ---------------------------------------------------------------------------
-- gerar_semana e janela
-- ---------------------------------------------------------------------------
select is(public._fim_janela(), pg_temp.seg() + 6, 'sem semana gerada, a janela vai até este domingo');
select throws_ok(format('select public.gerar_semana(%L)', pg_temp.seg() + 1),
  'P0001', 'data_nao_e_segunda', 'gerar_semana só aceita segunda');
select cmp_ok(public.gerar_semana(pg_temp.seg() + 7), '>', 0, 'gerar_semana gera a semana seguinte');
select is(public.gerar_semana(pg_temp.seg() + 7), 0, 'gerar_semana de novo não gera nada');
select is(public._fim_janela(), pg_temp.seg() + 13, 'com a semana seguinte gerada, a janela vai até o domingo dela');

-- ---------------------------------------------------------------------------
-- Clientes não chamam a geração
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated","email":"ana@souza.example"}', true);
select throws_ok(format('select public.gerar_semana(%L)', pg_temp.seg() + 14), '42501', null,
  'Guardião não chama gerar_semana');
select throws_ok(format('select public.gerar_ocorrencias(%L, %L, %L)', gen_random_uuid(), current_date, current_date),
  '42501', null, 'Guardião não chama gerar_ocorrencias');

select * from finish();
rollback;
