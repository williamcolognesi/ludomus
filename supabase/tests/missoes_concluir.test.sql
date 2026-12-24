-- US-B03 · Jogador conclui a missão: na hora lança XP e moedas; com confirmação vai para a fila do Guardião.
-- Missão que se repete encerra no fim do dia; removida e futura não podem ser concluídas.
-- Depende do seed (Guilda Souza, Ana a0..01, Lia c0..01, Theo c0..02).
begin;
select plan(22);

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
-- Preparação (como postgres): uma missão por tipo de confirmação, ocorrências com ids fixos
-- ---------------------------------------------------------------------------
insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, confirmacao, moedas, removida_em) values
  ('e2000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Na hora',  'bed',  'manha', 'todo_dia', 'na_hora',  5, null),
  ('e2000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Guardião', 'box',  'manha', 'todo_dia', 'guardiao', 5, null),
  ('e2000000-0000-4000-8000-000000000003', 'b0000000-0000-4000-8000-000000000001', 'Frase',    'book', 'tarde', 'todo_dia', 'frase',    5, null),
  ('e2000000-0000-4000-8000-000000000004', 'b0000000-0000-4000-8000-000000000001', 'Foto',     'bag',  'tarde', 'todo_dia', 'foto',     5, null),
  ('e2000000-0000-4000-8000-000000000005', 'b0000000-0000-4000-8000-000000000001', 'Removida', 'run',  'noite', 'todo_dia', 'na_hora',  5, now()),
  ('e2000000-0000-4000-8000-000000000006', 'b0000000-0000-4000-8000-000000000001', 'Grátis',   'calc', 'noite', 'todo_dia', 'na_hora',  0, null),
  ('e2000000-0000-4000-8000-000000000007', 'b0000000-0000-4000-8000-000000000001', 'Refazer',  'box',  'noite', 'todo_dia', 'guardiao', 5, null);

create function pg_temp.oc(p_id text, p_missao text, p_data date, p_conf public.confirmacao_missao,
                           p_moedas int default 5, p_status public.status_ocorrencia default 'pendente',
                           p_jogador uuid default 'c0000000-0000-4000-8000-000000000001')
returns void language sql as $$
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  confirmacao, xp, moedas, status)
  values (('e3000000-0000-4000-8000-0000000000' || p_id)::uuid, 'b0000000-0000-4000-8000-000000000001',
          ('e2000000-0000-4000-8000-0000000000' || p_missao)::uuid, p_jogador, p_data, 'X', 'bed', 'cuidado',
          'manha', p_conf, 10, p_moedas, p_status);
$$;

select pg_temp.oc('01', '01', public.hoje_sp(),      'na_hora');
select pg_temp.oc('02', '02', public.hoje_sp(),      'guardiao');
select pg_temp.oc('03', '03', public.hoje_sp(),      'frase');
select pg_temp.oc('04', '04', public.hoje_sp(),      'foto');
select pg_temp.oc('05', '01', public.hoje_sp() + 1,  'na_hora');
select pg_temp.oc('06', '01', public.hoje_sp() - 30, 'na_hora');
select pg_temp.oc('07', '05', public.hoje_sp() - 1,  'na_hora');
select pg_temp.oc('08', '07', public.hoje_sp(),      'guardiao', 5, 'devolvida');
select pg_temp.oc('09', '06', public.hoje_sp(),      'na_hora', 0);
select pg_temp.oc('10', '01', public.hoje_sp() - 1,  'na_hora', 5, 'pendente', 'c0000000-0000-4000-8000-000000000002');

create function pg_temp.id(p text) returns uuid language sql as $$ select ('e3000000-0000-4000-8000-0000000000' || p)::uuid $$;

set local role authenticated;
select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);

-- ---------------------------------------------------------------------------
-- Na hora
-- ---------------------------------------------------------------------------
select is(public.concluir_missao(pg_temp.id('01')), 'concluida'::public.status_ocorrencia, 'na hora: conclui');
select results_eq($$select habilidade, xp from public.lancamentos_xp where ocorrencia_id = pg_temp.id('01')$$,
  $$values ('cuidado', 10)$$, 'na hora: 10 XP em cuidado');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 5, 'na hora: 5 moedas no saldo');
select ok((select feita_em is not null and aprovado_por is null from public.missoes_dia where id = pg_temp.id('01')),
  'na hora: feita_em gravado, sem aprovador');
select throws_ok($$select public.concluir_missao(pg_temp.id('01'))$$, 'P0001', 'missao_nao_pendente',
  'concluir de novo é recusado');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 5, 'concluir de novo não credita');

-- ---------------------------------------------------------------------------
-- Com confirmação
-- ---------------------------------------------------------------------------
select is(public.concluir_missao(pg_temp.id('02')), 'aguardando'::public.status_ocorrencia,
  'confirmação do Guardião: vai para a fila');
select is_empty($$select 1 from public.lancamentos_xp where ocorrencia_id = pg_temp.id('02')$$,
  'na fila: ainda sem XP');
select throws_ok($$select public.concluir_missao(pg_temp.id('03'))$$, 'P0001', 'frase_obrigatoria',
  'missão de frase sem frase é recusada');
select throws_ok($$select public.concluir_missao(pg_temp.id('03'), '   ')$$, 'P0001', 'frase_obrigatoria',
  'frase só com espaços é recusada');
select throws_ok(format('select public.concluir_missao(%L, %L)', pg_temp.id('03'), repeat('a', 281)),
  'P0001', 'frase_invalida', 'frase com mais de 280 letras é recusada');
select is(public.concluir_missao(pg_temp.id('03'), 'Li 10 páginas'), 'aguardando'::public.status_ocorrencia,
  'missão de frase com frase vai para a fila');
select is((select frase from public.missoes_dia where id = pg_temp.id('03')), 'Li 10 páginas', 'a frase fica gravada');
select throws_ok($$select public.concluir_missao(pg_temp.id('04'))$$, 'P0001', 'prova_obrigatoria',
  'foto sem a foto é recusada (o envio está em provas.test.sql)');

-- ---------------------------------------------------------------------------
-- Datas, removida, devolvida, moedas zero
-- ---------------------------------------------------------------------------
select throws_ok($$select public.concluir_missao(pg_temp.id('05'))$$, 'P0001', 'missao_futura',
  'missão de amanhã não pode ser concluída');
select throws_ok($$select public.concluir_missao(pg_temp.id('06'))$$, 'P0001', 'missao_encerrada',
  'missão que se repete, de 30 dias atrás, já encerrou');
select throws_ok($$select public.concluir_missao(pg_temp.id('07'))$$, 'P0001', 'missao_removida',
  'pendente passada de missão removida não pode ser concluída');
select is(public.concluir_missao(pg_temp.id('08')), 'aguardando'::public.status_ocorrencia,
  'devolvida no mesmo dia pode ser feita de novo');
select is(public.concluir_missao(pg_temp.id('09')), 'concluida'::public.status_ocorrencia, 'missão de 0 moedas conclui');
select ok((select count(*) = 1 from public.lancamentos_xp where ocorrencia_id = pg_temp.id('09'))
      and not exists (select 1 from public.lancamentos_moedas where ocorrencia_id = pg_temp.id('09')),
  '0 moedas: lança XP e nenhum lançamento de moedas');

-- ---------------------------------------------------------------------------
-- Quem pode concluir
-- ---------------------------------------------------------------------------
select throws_ok($$select public.concluir_missao(pg_temp.id('10'))$$, 'P0001', 'ocorrencia_nao_encontrada',
  'Lia não conclui ocorrência do Theo');

select set_config('request.jwt.claims',
  '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated","email":"ana@souza.example"}', true);
select throws_ok($$select public.concluir_missao(pg_temp.id('10'))$$, 'P0001', 'nao_e_jogador',
  'Guardião não conclui missão pelo jogador');

select * from finish();
rollback;
