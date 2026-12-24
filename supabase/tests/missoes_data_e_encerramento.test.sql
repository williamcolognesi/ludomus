-- US-B03 · Data, "Vale só neste dia" e encerramento.
-- Sem prazo: fica até ser feita ou removida. Com prazo: encerra no fim do dia, sem tirar nada.
-- Depende do seed (Guilda Souza, Ana a0..01, Lia c0..01, Theo c0..02).
begin;
select plan(42);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia', 'jogadores', 'teste-lia');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour');
delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';

create temp table m (nome text primary key, id uuid not null) on commit drop;
grant all on m to authenticated;
create function pg_temp.mid(p text) returns uuid language sql as $$ select id from m where nome = p $$;
create function pg_temp.oc(p text) returns uuid language sql as $$
  select id from public.missoes_dia where missao_id = pg_temp.mid(p)
     and jogador_id = 'c0000000-0000-4000-8000-000000000001' order by data desc limit 1 $$;
create function pg_temp.ana() returns void language sql as $$
  select set_config('request.jwt.claims',
    '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}', true) $$;
create function pg_temp.lia() returns void language sql as $$
  select set_config('request.jwt.claims',
    '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true) $$;
create function pg_temp.salvar(p_titulo text, p_data date, p_so boolean default false, p_id uuid default null,
  p_rep public.repeticao_missao default 'uma_vez', p_dois boolean default false)
returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => p_titulo,
    p_icone => 'plant', p_periodo => 'tarde', p_repeticao => p_rep, p_data_unica => p_data, p_so_neste_dia => p_so,
    p_confirmacao => 'guardiao', p_missao_id => p_id,
    p_jogadores => case when p_dois
      then array['c0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002']::uuid[]
      else array['c0000000-0000-4000-8000-000000000001']::uuid[] end) $$;
-- Faz de conta que a missão foi marcada há alguns dias (como postgres).
create function pg_temp.volta(p text, p_dias int) returns void language sql as $$
  update public.missoes set data_unica = data_unica - p_dias where id = pg_temp.mid(p) and data_unica is not null;
  update public.missoes_dia set data = data - p_dias where missao_id = pg_temp.mid(p) $$;

set local role authenticated;
select pg_temp.ana();

-- ---------------------------------------------------------------------------
-- Data
-- ---------------------------------------------------------------------------
select throws_ok($$select pg_temp.salvar('X', (public.hoje_sp() + interval '3 months')::date + 1)$$, 'P0001',
  'repeticao_invalida', 'mais de 3 meses à frente é recusado');
insert into m values ('Longe', pg_temp.salvar('Longe', (public.hoje_sp() + interval '3 months')::date));
select results_eq($$select data from public.missoes_dia where missao_id = pg_temp.mid('Longe')$$,
  $$select (public.hoje_sp() + interval '3 months')::date$$, 'até 3 meses: nasce já na data, sem esperar a rotina');
select ok((select uma_vez and not so_neste_dia from public.missoes_dia where id = pg_temp.oc('Longe')),
  'por padrão é sem prazo');
select throws_ok($$select pg_temp.salvar('X', null, true, null, 'todo_dia')$$, 'P0001', 'repeticao_invalida',
  '"só neste dia" não vale para missão que se repete');

insert into m values ('Vizinha', pg_temp.salvar('Vizinha', public.hoje_sp()));
select pg_temp.lia();
select is_empty($$select 1 from public.missoes where id = (select id from m where nome = 'Longe')$$,
  'antes da data, a Lia não vê a missão');
select is_empty($$select 1 from public.missoes_dia where missao_id = (select id from m where nome = 'Longe')$$,
  'antes da data, a Lia não vê a ocorrência');
select isnt_empty($$select 1 from public.missoes_dia where missao_id = (select id from m where nome = 'Vizinha')$$,
  'na data, a Lia vê');

-- ---------------------------------------------------------------------------
-- Sem prazo: ficou de antes
-- ---------------------------------------------------------------------------
select pg_temp.ana();
insert into m values ('Muda', pg_temp.salvar('Plantar', public.hoje_sp(), false, null, 'uma_vez', true));
reset role;
select pg_temp.volta('Muda', 30);
set local role authenticated;
select pg_temp.ana();
select is((select public.situacao_missao(o) from public.missoes_dia o where o.id = pg_temp.oc('Muda')), 'pendente',
  'sem prazo: 30 dias depois continua pendente');

select lives_ok($$select pg_temp.salvar('Plantar feijão', public.hoje_sp() - 30, false, pg_temp.mid('Muda'), 'uma_vez', true)$$,
  'edita a que ficou de antes mantendo a data');
select results_eq($$select titulo, data from public.missoes_dia where missao_id = pg_temp.mid('Muda')$$,
  $$values ('Plantar feijão', public.hoje_sp() - 30), ('Plantar feijão', public.hoje_sp() - 30)$$,
  'o título novo vale, e cada jogador continua com uma só');
select throws_ok($$select pg_temp.salvar('Plantar', public.hoje_sp() - 5, false, pg_temp.mid('Muda'))$$, 'P0001',
  'repeticao_invalida', 'trocar para outra data que já passou é recusado');
select throws_ok($$select pg_temp.salvar('Plantar', public.hoje_sp() - 30, true, pg_temp.mid('Muda'))$$, 'P0001',
  'repeticao_invalida', '"só neste dia" numa data que já passou é recusado');
select lives_ok($$select pg_temp.salvar('Plantar', public.hoje_sp(), false, pg_temp.mid('Muda'), 'uma_vez', true)$$,
  'troca a data para hoje');
select results_eq($$select data from public.missoes_dia where missao_id = pg_temp.mid('Muda')$$,
  $$values (public.hoje_sp()), (public.hoje_sp())$$, 'trocar a data não deixa duas iguais');

reset role;
select pg_temp.volta('Muda', 10);
set local role authenticated;
select pg_temp.lia();
select is(public.concluir_missao(pg_temp.oc('Muda')), 'aguardando'::public.status_ocorrencia,
  'sem prazo: feita 10 dias depois');
select pg_temp.ana();
select lives_ok($$select public.devolver_missao(pg_temp.oc('Muda'), 'Falta regar')$$, 'Ana devolve');
select ok(public.pode_refazer(pg_temp.oc('Muda')), 'sem prazo: devolvida pode ser refeita em qualquer dia');
select lives_ok($$select pg_temp.salvar('Plantar', public.hoje_sp(), false, pg_temp.mid('Muda'), 'uma_vez', true)$$,
  'edita com a da Lia devolvida');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Muda')
            and jogador_id = 'c0000000-0000-4000-8000-000000000001'), 1, 'a Lia não ganha outra igual');
reset role;
select is(public.gerar_ocorrencias(pg_temp.mid('Muda'), public.hoje_sp(), public.hoje_sp() + 6), 0,
  'gerar de novo não duplica a de uma vez só');
set local role authenticated;
select pg_temp.ana();
select throws_ok($$select public.concluir_missao(pg_temp.oc('Muda'))$$, 'P0001', 'nao_e_jogador',
  'Guardião não refaz pelo jogador');

-- Remover tira a que ficou de antes
insert into m values ('Tirar', pg_temp.salvar('Tirar', public.hoje_sp()));
reset role;
select pg_temp.volta('Tirar', 3);
set local role authenticated;
select pg_temp.ana();
select public.remover_missao(pg_temp.mid('Tirar'));
select is_empty($$select 1 from public.missoes_dia where missao_id = pg_temp.mid('Tirar')$$,
  'remover tira do Meu dia a que ficou de antes');

-- Concluída fica no histórico
select pg_temp.lia();
select is(public.concluir_missao(pg_temp.oc('Vizinha')), 'aguardando'::public.status_ocorrencia, 'a Lia faz a Vizinha');
select pg_temp.ana();
select lives_ok($$select * from public.aprovar_missao(pg_temp.oc('Vizinha'))$$, 'Ana aprova');
select throws_ok($$select public.remover_missao(pg_temp.mid('Vizinha'))$$, 'P0001', 'missao_concluida',
  'de uma vez só concluída não se remove');
select throws_ok($$select pg_temp.salvar('Vizinha', public.hoje_sp(), false, pg_temp.mid('Vizinha'))$$, 'P0001',
  'missao_concluida', 'de uma vez só concluída não se edita');

-- ---------------------------------------------------------------------------
-- Vale só neste dia
-- ---------------------------------------------------------------------------
insert into m values ('Cartão', pg_temp.salvar('Cartão', public.hoje_sp(), true));
select ok((select uma_vez and so_neste_dia from public.missoes_dia where id = pg_temp.oc('Cartão')),
  'a ocorrência diz que é só hoje');
reset role;
select pg_temp.volta('Cartão', 1);
set local role authenticated;
select pg_temp.lia();
select throws_ok($$select public.concluir_missao(pg_temp.oc('Cartão'))$$, 'P0001', 'missao_encerrada',
  'no dia seguinte não dá mais para fazer');
select pg_temp.ana();
select is((select public.situacao_missao(o) from public.missoes_dia o where o.id = pg_temp.oc('Cartão')), 'nao_feita',
  'no histórico do Guardião: não feita');
select throws_ok($$select pg_temp.salvar('Cartão', public.hoje_sp() - 1, false, pg_temp.mid('Cartão'))$$, 'P0001',
  'repeticao_invalida', 'a que encerrou só volta com uma data nova');
select lives_ok($$select pg_temp.salvar('Cartão', public.hoje_sp() + 2, true, pg_temp.mid('Cartão'))$$,
  'data nova para a que encerrou');
select results_eq($$select data, public.situacao_missao(o) from public.missoes_dia o
                     where missao_id = pg_temp.mid('Cartão') order by data$$,
  $$values (public.hoje_sp() - 1, 'nao_feita'), (public.hoje_sp() + 2, 'pendente')$$,
  'ganha a data nova e o histórico fica');

-- ---------------------------------------------------------------------------
-- A que se repete: devolvida só no próprio dia; sem internet, vale o dia em que fez
-- ---------------------------------------------------------------------------
insert into m values ('Cama', pg_temp.salvar('Cama', null, false, null, 'todo_dia'));
insert into m values ('Dentes', pg_temp.salvar('Dentes', null, false, null, 'todo_dia'));
reset role;
delete from public.missoes_dia where missao_id in (pg_temp.mid('Cama'), pg_temp.mid('Dentes')) and data > public.hoje_sp();
select pg_temp.volta('Dentes', 1);
set local role authenticated;
select pg_temp.lia();
select is(public.concluir_missao(pg_temp.oc('Cama')), 'aguardando'::public.status_ocorrencia, 'Lia faz a Cama hoje');
select throws_ok($$select public.concluir_missao(pg_temp.oc('Dentes'))$$, 'P0001', 'missao_encerrada',
  'a de ontem encerrou');
select throws_ok($$select public.concluir_missao(pg_temp.oc('Dentes'), null, now() - interval '3 days')$$, 'P0001',
  'missao_futura', 'não dá para dizer que fez antes do dia da missão');
select is(public.concluir_missao(pg_temp.oc('Dentes'), null,
            (public.hoje_sp() - 1 + time '20:00') at time zone 'America/Sao_Paulo'),
  'aguardando'::public.status_ocorrencia, 'feita ontem sem internet e enviada hoje: vale');
select is((select (feita_em at time zone 'America/Sao_Paulo')::date from public.missoes_dia where id = pg_temp.oc('Dentes')),
  public.hoje_sp() - 1, 'fica gravado o dia em que ela fez');

select pg_temp.ana();
select public.devolver_missao(pg_temp.oc('Cama'), 'Falta o travesseiro');
select public.devolver_missao(pg_temp.oc('Dentes'), 'Escova de novo');
select ok(public.pode_refazer(pg_temp.oc('Cama')), 'devolvida hoje: pode refazer');
select ok(not public.pode_refazer(pg_temp.oc('Dentes')), 'a de ontem devolvida hoje: não volta');
select is((select public.situacao_missao(o) from public.missoes_dia o where o.id = pg_temp.oc('Dentes')), 'devolvida',
  'encerra como devolvida, nunca como não feita');
select pg_temp.lia();
select throws_ok($$select public.concluir_missao(pg_temp.oc('Dentes'), null, now() - interval '1 day')$$, 'P0001',
  'missao_encerrada', 'refazer conta depois da devolução, mesmo com hora antiga');
select ok(public.pode_refazer(pg_temp.oc('Cama')), 'a Lia também consulta pode_refazer');

select * from finish();
rollback;
