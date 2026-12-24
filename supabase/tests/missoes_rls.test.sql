-- US-B03 · Tabelas de missões, ocorrências e lançamentos: RLS e regras das colunas.
-- O jogador só vê o que é dele; o Guardião vê a guilda; ninguém de fora vê nada; cliente não grava direto.
-- Depende do seed (Guilda Souza, Ana a0..01, Lia c0..01, Theo c0..02).
begin;
select plan(29);

-- Sessões da Lia e do Theo (US-B07): o passe leva só o sessao_id, sem sub.
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

-- Começa sem as missões do seed: este teste monta os próprios dados (o delete leva ocorrências e lançamentos).
delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';

-- ---------------------------------------------------------------------------
-- Preparação (como postgres)
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data)
values ('e0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
        'bruno@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000001', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000001');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'pai');
insert into public.jogadores (id, guilda_id, nome, faixa_idade)
values ('c0000000-0000-4000-8000-0000000000f1', 'f0000000-0000-4000-8000-000000000001', 'Davi', '9_10');

insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, criado_por) values
  ('e2000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Arrumar a cama', 'bed',
   'manha', 'todo_dia', 'a0000000-0000-4000-8000-000000000001'),
  ('e2000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Treino', 'run',
   'tarde', 'todo_dia', 'a0000000-0000-4000-8000-000000000001');
insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values
  ('e2000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001'),
  ('e2000000-0000-4000-8000-000000000002', 'c0000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001');
insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                confirmacao, xp, moedas) values
  ('e3000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'e2000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', public.hoje_sp(), 'Arrumar a cama', 'bed', 'cuidado', 'manha', 'na_hora', 10, 5),
  ('e3000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'e2000000-0000-4000-8000-000000000002',
   'c0000000-0000-4000-8000-000000000002', public.hoje_sp(), 'Treino', 'run', 'cuidado', 'tarde', 'na_hora', 10, 5);
insert into public.lancamentos_xp (guilda_id, jogador_id, habilidade, xp, ocorrencia_id) values
  ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'cuidado', 10,
   'e3000000-0000-4000-8000-000000000001');
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id) values
  ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 5, 'missao',
   'e3000000-0000-4000-8000-000000000001');

-- ---------------------------------------------------------------------------
-- Regras das colunas (como postgres, sem RLS)
-- ---------------------------------------------------------------------------
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao, dias_semana)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'dias_semana', '{}')$$,
  '23514', null, 'dias_semana vazio é recusado');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao, dias_semana)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'dias_semana', '{1,7}')$$,
  '23514', null, 'dia da semana fora de 0–6 é recusado');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'uma_vez')$$,
  '23514', null, 'uma_vez sem data é recusado');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao, etapas)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'todo_dia', '{a,b,c,d,e,f,g}')$$,
  '23514', null, 'mais de 6 etapas é recusado');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao, moedas)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'todo_dia', 1001)$$,
  '23514', null, 'mais de 1000 moedas é recusado');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao)
  values ('b0000000-0000-4000-8000-000000000001', '   ', 'bed', 'manha', 'todo_dia')$$,
  '23514', null, 'título só com espaços é recusado');
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id)
  values ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', -5, 'missao',
          'e3000000-0000-4000-8000-000000000002')$$,
  '23514', null, 'lançamento de missão negativo é recusado');
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id)
  values ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 5, 'missao',
          'e3000000-0000-4000-8000-000000000001')$$,
  '23505', null, 'a mesma ocorrência não credita moedas duas vezes');
select throws_ok($$insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  values ('e2000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-0000000000f1',
          'b0000000-0000-4000-8000-000000000001')$$,
  '23503', null, 'jogador de outra guilda não entra numa missão');

-- ---------------------------------------------------------------------------
-- Como Lia
-- ---------------------------------------------------------------------------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);

select results_eq('select titulo from public.missoes', $$values ('Arrumar a cama')$$, 'Lia vê só a missão dela');
select is((select count(*)::int from public.missoes_jogadores), 1, 'Lia vê só o próprio vínculo');
select results_eq('select id from public.missoes_dia', $$values ('e3000000-0000-4000-8000-000000000001'::uuid)$$,
  'Lia vê só a própria ocorrência');
select is((select count(*)::int from public.lancamentos_xp), 1, 'Lia vê o próprio XP');
select is((select count(*)::int from public.lancamentos_moedas), 1, 'Lia vê o próprio extrato');
select is((select count(*)::int from public.xp_por_habilidade), 3, 'Lia vê as 3 habilidades dela');
select is((select xp_total::int from public.xp_por_habilidade where habilidade = 'cuidado'), 10, 'Lia tem 10 XP em cuidado');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 5, 'saldo da Lia é 5');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000002'), 0, 'Lia não enxerga o saldo do Theo');
select throws_ok('select 1 from public.semanas_geradas', '42501', null, 'cliente não lê semanas_geradas');

-- ---------------------------------------------------------------------------
-- Como Theo
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}', true);
select is_empty($$select 1 from public.missoes_dia where jogador_id = 'c0000000-0000-4000-8000-000000000001'$$,
  'Theo não vê ocorrências da Lia');
select is_empty('select 1 from public.lancamentos_moedas', 'Theo não vê o extrato da Lia');

-- ---------------------------------------------------------------------------
-- Como Ana (Guardiã da Souza)
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated","email":"ana@souza.example"}', true);
select is((select count(*)::int from public.missoes), 2, 'Ana vê as 2 missões da guilda');
select is((select count(*)::int from public.missoes_dia), 2, 'Ana vê as 2 ocorrências');
select throws_ok($$insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao)
  values ('b0000000-0000-4000-8000-000000000001', 'X', 'bed', 'manha', 'todo_dia')$$,
  '42501', null, 'Ana não insere missão direto');
select throws_ok($$update public.missoes_dia set status = 'concluida'$$, '42501', null, 'Ana não altera ocorrência direto');
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id)
  values ('b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', 5, 'missao',
          'e3000000-0000-4000-8000-000000000002')$$,
  '42501', null, 'Ana não lança moedas direto');

-- ---------------------------------------------------------------------------
-- Como Bruno (Guilda Martins)
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claims',
  '{"sub":"e0000000-0000-4000-8000-000000000001","role":"authenticated","email":"bruno@martins.example"}', true);
select is((select count(*)::int from public.missoes) + (select count(*)::int from public.missoes_jogadores)
        + (select count(*)::int from public.missoes_dia) + (select count(*)::int from public.lancamentos_xp)
        + (select count(*)::int from public.lancamentos_moedas)
        + (select count(*)::int from public.xp_por_habilidade where guilda_id = 'b0000000-0000-4000-8000-000000000001'),
  0, 'Guardião de outra guilda não vê nada da Souza');

-- ---------------------------------------------------------------------------
-- anon
-- ---------------------------------------------------------------------------
reset role;
set local role anon;
select throws_ok('select 1 from public.missoes', '42501', null, 'anon não lê missões');
select throws_ok('select 1 from public.missoes_dia', '42501', null, 'anon não lê ocorrências');

select * from finish();
rollback;
