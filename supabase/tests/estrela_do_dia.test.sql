-- US-B03 · Estrela do dia: 75% das missões, conta no envio, uma por dia, e nunca é tirada.
-- Depende do seed (Guilda Souza, Ana a0..01, Lia c0..01, Theo c0..02).
begin;
select plan(37);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia', 'jogadores', 'teste-lia');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour');
delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';
delete from public.lancamentos_estrelas;

create function pg_temp.lia_id() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.id(n int) returns uuid language sql immutable as $$
  select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mis(n int) returns uuid language sql immutable as $$
  select ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- Uma missão com uma ocorrência da Lia.
create function pg_temp.oc(n int, p_data date default public.hoje_sp(), p_uma boolean default false,
                           p_conf public.confirmacao_missao default 'na_hora') returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, data_unica, confirmacao)
  values (pg_temp.mis(n), 'b0000000-0000-4000-8000-000000000001', 'M' || n, 'bed', 'manha',
          case when p_uma then 'uma_vez' else 'todo_dia' end::public.repeticao_missao,
          case when p_uma then p_data end, p_conf);
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  values (pg_temp.mis(n), pg_temp.lia_id(), 'b0000000-0000-4000-8000-000000000001');
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  confirmacao, xp, moedas, uma_vez)
  values (pg_temp.id(n), 'b0000000-0000-4000-8000-000000000001', pg_temp.mis(n), pg_temp.lia_id(), p_data, 'M' || n,
          'bed', 'cuidado', 'manha', p_conf, 10, 5, p_uma);
$$;
create function pg_temp.ana() returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}', true) $$;
create function pg_temp.lia() returns void language sql as $$
  select set_config('request.jwt.claims',
    '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true) $$;
create function pg_temp.dia(p_data date default null) returns text language sql as $$
  select feitas || '/' || meta || case when ganhou then ' ganhou' else '' end
    from public.estrela_do_dia(pg_temp.lia_id(), p_data) $$;
create function pg_temp.limpa() returns void language sql as $$
  delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';
  delete from public.lancamentos_estrelas $$;

-- ---------------------------------------------------------------------------
-- Meta
-- ---------------------------------------------------------------------------
select is(pg_temp.dia(), '0/0', 'dia livre: sem estrela para ganhar');
do $$ begin perform pg_temp.oc(1); end $$;
select is(pg_temp.dia(), '0/1', '1 missão: meta 1');
do $$ begin perform pg_temp.oc(2); end $$;
select is(pg_temp.dia(), '0/2', '2 missões: meta 2');
do $$ begin perform pg_temp.oc(3); end $$;
select is(pg_temp.dia(), '0/2', '3 missões: meta 2');
do $$ begin perform pg_temp.oc(4, public.hoje_sp(), false, 'guardiao'); end $$;
select is(pg_temp.dia(), '0/3', '4 missões: meta 3');
do $$ begin perform pg_temp.oc(5); end $$;
select is(pg_temp.dia(), '0/4', '5 missões: meta 4');
do $$ begin perform pg_temp.oc(6); end $$;
select is(pg_temp.dia(), '0/5', '6 missões: meta 5');
delete from public.missoes where id in (pg_temp.mis(5), pg_temp.mis(6));

-- ---------------------------------------------------------------------------
-- Ganhar: 4 missões, meta 3
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select public.concluir_missao(pg_temp.id(2));
select is(pg_temp.dia(), '2/3', '2 de 3');
select is(public.saldo_estrelas(pg_temp.lia_id()), 0, 'antes da meta, sem estrela');
select is(public.concluir_missao(pg_temp.id(4)), 'aguardando'::public.status_ocorrencia, 'a terceira espera o Guardião');
select is(pg_temp.dia(), '3/3 ganhou', 'conta já no envio, sem esperar a aprovação');
select is(public.saldo_estrelas(pg_temp.lia_id()), 1, '1 estrela no saldo');

select pg_temp.ana();
select public.devolver_missao(pg_temp.id(4), 'Falta um pouco');
select is(pg_temp.dia(), '3/3 ganhou', 'devolver não tira a estrela');
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(4));
select public.concluir_missao(pg_temp.id(3));
select is(pg_temp.dia(), '3/3 ganhou', 'passou da meta: o contador para em 3 de 3');
select is((select feitas_no_dia from public.estrela_do_dia(pg_temp.lia_id())), 4, 'refazer não conta de novo');
select is(public.saldo_estrelas(pg_temp.lia_id()), 1, 'não dá segunda estrela');

reset role;
do $$ begin for i in 11..18 loop perform pg_temp.oc(i); end loop; end $$;
select is(pg_temp.dia(), '9/9 ganhou', 'missões novas no mesmo dia não tiram a estrela ganha');

-- ---------------------------------------------------------------------------
-- Devolver antes da meta e refazer não conta duas vezes
-- ---------------------------------------------------------------------------
select pg_temp.limpa();
do $$ begin perform pg_temp.oc(1, public.hoje_sp(), false, 'guardiao'); perform pg_temp.oc(2); end $$;
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select pg_temp.ana();
select public.devolver_missao(pg_temp.id(1), 'De novo');
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select is(pg_temp.dia(), '1/2', 'a mesma missão conta uma vez');

-- ---------------------------------------------------------------------------
-- O Guardião remove a que faltava: a meta diminui e a estrela sai na hora
-- ---------------------------------------------------------------------------
select pg_temp.ana();
select public.remover_missao(pg_temp.mis(2));
select is(pg_temp.dia(), '1/1 ganhou', 'remover a que faltava dá a estrela de quem já tinha feito o resto');

-- Editar não dá estrela antes da hora: 4 missões, 2 feitas, edita uma pendente
reset role;
select pg_temp.limpa();
do $$ begin for i in 1..4 loop perform pg_temp.oc(i); end loop; end $$;
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select public.concluir_missao(pg_temp.id(2));
select pg_temp.ana();
select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'M3 editada',
  p_icone => 'bed', p_jogadores => array[pg_temp.lia_id()], p_periodo => 'noite', p_repeticao => 'todo_dia',
  p_missao_id => pg_temp.mis(3));
select is(pg_temp.dia(), '2/3', 'editar uma pendente não muda a conta');
select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'M3 editada',
  p_icone => 'bed', p_jogadores => array['c0000000-0000-4000-8000-000000000002']::uuid[], p_periodo => 'noite',
  p_repeticao => 'todo_dia', p_missao_id => pg_temp.mis(3));
select is(pg_temp.dia(), '2/2 ganhou', 'passar a missão para o Theo diminui a meta da Lia');
reset role;

-- ---------------------------------------------------------------------------
-- Ficou de antes: extra
-- ---------------------------------------------------------------------------
select pg_temp.limpa();
do $$ begin for i in 1..4 loop perform pg_temp.oc(i); end loop; perform pg_temp.oc(9, public.hoje_sp() - 1, true); end $$;
select is(pg_temp.dia(), '0/3', '4 de hoje e a muda de ontem: meta 3 sobre 4');
select is((select total from public.estrela_do_dia(pg_temp.lia_id())), 4, 'a de antes não entra no total');
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(9));
select is(pg_temp.dia(), '1/3', 'feita, a de antes ajuda');
select is(pg_temp.dia(public.hoje_sp() - 1), '0/1', 'no dia marcado, ficou 0/1');
reset role;

select pg_temp.limpa();
do $$ begin perform pg_temp.oc(1, public.hoje_sp() - 3, true); perform pg_temp.oc(2, public.hoje_sp() - 1, true); end $$;
select is(pg_temp.dia(), '0/1', 'só com as de antes: meta 1, não é dia livre');
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select is(pg_temp.dia(), '1/1 ganhou', 'a primeira feita já dá a estrela');
select public.concluir_missao(pg_temp.id(2));
select is(public.saldo_estrelas(pg_temp.lia_id()), 1, 'a segunda não dá outra');
reset role;
select is(pg_temp.dia(public.hoje_sp() - 2), '0/1', 'ontem e anteontem ficaram neutros, sem perder nada');

-- ---------------------------------------------------------------------------
-- Sem internet: vale o dia em que fez, pela hora do servidor
-- ---------------------------------------------------------------------------
select pg_temp.limpa();
do $$ begin perform pg_temp.oc(1, public.hoje_sp() - 1); perform pg_temp.oc(2); end $$;
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1), null,
  extract(epoch from now() - (public.hoje_sp() - 1 + time '20:00') at time zone 'America/Sao_Paulo')::int);
select is(pg_temp.dia(public.hoje_sp() - 1), '1/1 ganhou', 'feita ontem sem internet: a estrela é de ontem');
select is(pg_temp.dia(), '0/1', 'e não conta para hoje');
select is(public.concluir_missao(pg_temp.id(2), null, -86400), 'concluida'::public.status_ocorrencia,
  'tempo negativo é ignorado: vale agora');
select is(pg_temp.dia(), '1/1 ganhou', 'e conta para hoje');

-- ---------------------------------------------------------------------------
-- Quem lê e quem escreve
-- ---------------------------------------------------------------------------
select is_empty($$select 1 from public.lancamentos_estrelas where jogador_id <> pg_temp.lia_id()$$,
  'a Lia só vê as dela');
select throws_ok($$insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data)
  values ('b0000000-0000-4000-8000-000000000001', pg_temp.lia_id(), 1, 'dia', public.hoje_sp() - 5)$$,
  '42501', null, 'o jogador não se dá estrela');
select throws_ok($$select public._conferir_estrela(pg_temp.lia_id(), public.hoje_sp())$$, '42501', null,
  'a função interna é fechada');
select set_config('request.jwt.claims', '{"sub":"e0000000-0000-4000-8000-0000000000ff","role":"authenticated"}', true);
select is(pg_temp.dia(), '0/0', 'quem não é da guilda não vê nada');

select * from finish();
rollback;
