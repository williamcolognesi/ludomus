-- US-B04 · Chefe da semana e baú: rodízio, vida, derrota no envio e 5 estrelas fixas.
-- Depende do seed (Guilda Souza, Ana a0..01, Lia c0..01, Theo c0..02).
-- Todas as missões são de hoje, para valer em qualquer dia da semana.
begin;
select plan(76);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia', 'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

create function pg_temp.lia_id() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo_id() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.seg() returns date language sql stable as $$ select public.inicio_semana(public.hoje_sp()) $$;
create function pg_temp.id(n int) returns uuid language sql immutable as $$
  select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mis(n int) returns uuid language sql immutable as $$
  select ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- Missões p_de a p_ate, cada uma com uma ocorrência.
create function pg_temp.oc(p_de int, p_ate int, p_hab text default 'cuidado', p_jog uuid default pg_temp.lia_id(),
                           p_data date default public.hoje_sp(), p_uma boolean default false,
                           p_conf public.confirmacao_missao default 'na_hora') returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, habilidade, periodo, repeticao, data_unica, confirmacao)
  select pg_temp.mis(n), 'b0000000-0000-4000-8000-000000000001', 'M' || n, 'bed', p_hab, 'manha',
         case when p_uma then 'uma_vez' else 'todo_dia' end::public.repeticao_missao, case when p_uma then p_data end, p_conf
    from generate_series(p_de, p_ate) n;
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select pg_temp.mis(n), p_jog, 'b0000000-0000-4000-8000-000000000001' from generate_series(p_de, p_ate) n;
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  confirmacao, xp, moedas, uma_vez)
  select pg_temp.id(n), 'b0000000-0000-4000-8000-000000000001', pg_temp.mis(n), p_jog, p_data, 'M' || n,
         'bed', p_hab, 'manha', p_conf, 10, 5, p_uma from generate_series(p_de, p_ate) n;
$$;
create function pg_temp.limpa() returns void language sql as $$
  delete from public.chefes_semana; delete from public.missoes; delete from public.novidades;
  delete from public.lancamentos_estrelas $$;
create function pg_temp.ana() returns void language sql as $$
  select set_config('request.jwt.claims', '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}', true) $$;
create function pg_temp.lia() returns void language sql as $$
  select set_config('request.jwt.claims',
    '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true) $$;
create function pg_temp.theo() returns void language sql as $$
  select set_config('request.jwt.claims',
    '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}', true) $$;
create function pg_temp.chefe(p_jog uuid default pg_temp.lia_id(), p_semana date default null) returns text language sql as $$
  select situacao || coalesce(' ' || chefe || ' ' || vida || '/' || vida_total, '') from public.chefe_da_semana(p_jog, p_semana) $$;
-- Vida definida para uma semana com n missões de Cuidado.
create function pg_temp.vida_com(n int) returns int language plpgsql as $$
begin
  perform pg_temp.limpa();
  perform pg_temp.oc(1, n);
  perform public.definir_chefes(pg_temp.seg());
  return (select vida_total from public.chefes_semana where jogador_id = pg_temp.lia_id());
end $$;

-- ---------------------------------------------------------------------------
-- Vida: 80%, para cima, de 3 a 10
-- ---------------------------------------------------------------------------
select is(pg_temp.vida_com(2), null, '2 missões: descanso');
select is(pg_temp.chefe(), 'descanso', 'e a leitura diz descanso');
select is(pg_temp.vida_com(3), 3, '3 missões: vida 3');
select is(pg_temp.vida_com(4), 4, '4 missões: vida 4');
select is(pg_temp.vida_com(6), 5, '6 missões: vida 5');
select is(pg_temp.vida_com(7), 6, '7 missões: vida 6');
select is(pg_temp.vida_com(12), 10, '12 missões: vida 10');
select is(pg_temp.vida_com(20), 10, '20 missões: para em 10');

-- ---------------------------------------------------------------------------
-- Rodízio
-- ---------------------------------------------------------------------------
select pg_temp.limpa();
do $$
declare s int;
begin
  -- Seis semanas seguidas, com 3 missões de Cuidado e 3 de Estudos em cada; a 3ª é de descanso.
  for s in 1..6 loop
    if s <> 3 then
      perform pg_temp.oc(s * 10, s * 10 + 2, 'cuidado', pg_temp.lia_id(), pg_temp.seg() + 7 * s);
      perform pg_temp.oc(s * 10 + 3, s * 10 + 5, 'estudos', pg_temp.lia_id(), pg_temp.seg() + 7 * s);
    end if;
    perform public.definir_chefes(pg_temp.seg() + 7 * s);
  end loop;
end $$;
select results_eq('select chefe from public.chefes_semana where jogador_id = pg_temp.lia_id() order by semana',
  $$values ('cogumelo'), ('sofa'), (null), ('nuvem'), ('cogumelo'), ('sofa')$$,
  'pula a habilidade sem missões; o descanso não gasta a vez; depois do último volta ao primeiro');
select is((select vez from public.chefe_da_semana(pg_temp.lia_id(), pg_temp.seg() + 42)), 2, 'segunda vez do Sofá');
select is((select vez from public.chefe_da_semana(pg_temp.lia_id(), pg_temp.seg() + 14)), 1, 'primeira vez do Sofá');
select is(public.definir_chefes(pg_temp.seg() + 42), 0, 'rodar de novo não muda nada');
select throws_ok($$select public.definir_chefes(pg_temp.seg() + 1)$$, 'P0001', 'data_nao_e_segunda', 'só segunda-feira');

select pg_temp.limpa();
do $$ begin
  perform pg_temp.oc(1, 3, 'organizacao', pg_temp.lia_id());
  perform pg_temp.oc(11, 13, 'organizacao', pg_temp.theo_id());
  perform public.definir_chefes(pg_temp.seg());
end $$;
select is(pg_temp.chefe(), 'ativo monstro 3/3', 'Lia: o Cogumelo é de Cuidado, então vem o Monstro');
select is(pg_temp.chefe(pg_temp.theo_id()), 'ativo cogumelo 3/3', 'Theo: para 11+ o Cogumelo é de Ordem');

-- ---------------------------------------------------------------------------
-- Tirar vida
-- ---------------------------------------------------------------------------
select pg_temp.limpa();
do $$ begin
  perform pg_temp.oc(1, 4);
  perform pg_temp.oc(5, 5, 'cuidado', pg_temp.lia_id(), public.hoje_sp(), false, 'guardiao');
  perform pg_temp.oc(6, 6, 'estudos');
  perform public.definir_chefes(pg_temp.seg());
end $$;
set local role authenticated;
select pg_temp.lia();
select is(pg_temp.chefe(), 'ativo cogumelo 4/4', '5 missões: vida 4');
select ok((select public.conta_para_chefe(o) from public.missoes_dia o where id = pg_temp.id(1)), 'a de Cuidado conta para o chefe');
select ok(not (select public.conta_para_chefe(o) from public.missoes_dia o where id = pg_temp.id(6)), 'a de Estudos não conta');
select public.concluir_missao(pg_temp.id(6));
select is(pg_temp.chefe(), 'ativo cogumelo 4/4', 'outra habilidade não tira vida');
select public.concluir_missao(pg_temp.id(5));
select is(pg_temp.chefe(), 'ativo cogumelo 3/4', 'tira vida já no envio, sem esperar a aprovação');
select ok(not (select public.conta_para_chefe(o) from public.missoes_dia o where id = pg_temp.id(5)), 'a enviada já contou');
select pg_temp.ana();
select public.devolver_missao(pg_temp.id(5), 'Falta um pouco');
select is(pg_temp.chefe(), 'ativo cogumelo 3/4', 'devolver não devolve a vida');
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(5));
select is(pg_temp.chefe(), 'ativo cogumelo 3/4', 'refazer não tira de novo');
select throws_ok($$select public.abrir_bau((select id from public.chefe_da_semana(pg_temp.lia_id())))$$,
  'P0001', 'bau_nao_encontrado', 'sem vencer, sem baú');

select public.concluir_missao(pg_temp.id(1));
select public.concluir_missao(pg_temp.id(2));
select is(pg_temp.chefe(), 'ativo cogumelo 1/4', 'falta uma');
select public.concluir_missao(pg_temp.id(3));
select is(pg_temp.chefe(), 'derrotado cogumelo 0/4', 'derrotado');
select results_eq('select tipo::text, texto from public.minhas_novidades() where tipo = ''chefe_vencido''',
  $$values ('chefe_vencido', 'Você venceu o Cogumelo do Depois! O baú com 5 estrelas está esperando você.')$$, 'avisa em Novidades');
select ok(not (select public.conta_para_chefe(o) from public.missoes_dia o where id = pg_temp.id(4)), 'derrotado, nada mais conta para ele');
select public.concluir_missao(pg_temp.id(4));
select is((select count(*)::int from public.minhas_novidades() where tipo = 'chefe_vencido'), 1, 'um aviso só');

-- ---------------------------------------------------------------------------
-- Baú
-- ---------------------------------------------------------------------------
select is((select count(*)::int from public.lancamentos_estrelas where tipo = 'chefe'), 0, 'as estrelas entram ao abrir');
select pg_temp.theo();
reset role;
create temp table bau as select id from public.chefes_semana where jogador_id = pg_temp.lia_id();
grant select on bau to authenticated;
set local role authenticated;
select throws_ok('select public.abrir_bau((select id from bau))', 'P0001', 'bau_nao_encontrado', 'o Theo não abre o baú da Lia');
select pg_temp.ana();
select throws_ok('select public.abrir_bau((select id from bau))', 'P0001', 'nao_e_jogador', 'o Guardião também não');
select pg_temp.lia();
select is(public.abrir_bau((select id from bau)), 5, 'baú: 5 estrelas');
select is(public.abrir_bau((select id from bau)), 0, 'abrir de novo não dá mais');
select is((select sum(valor)::int from public.lancamentos_estrelas where tipo = 'chefe'), 5, '5 no extrato, uma vez');
select ok((select bau_aberto from public.chefe_da_semana(pg_temp.lia_id())), 'aparece como aberto');

-- ---------------------------------------------------------------------------
-- Mexer nas missões no meio da semana: a vida acompanha, o dano continua
-- ---------------------------------------------------------------------------
reset role;
create function pg_temp.nova(p_titulo text, p_hab text default 'cuidado', p_missao uuid default null) returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => p_titulo,
    p_icone => 'bed', p_jogadores => array[pg_temp.lia_id()], p_periodo => 'noite', p_repeticao => 'uma_vez',
    p_habilidade => p_hab, p_data_unica => public.hoje_sp(), p_missao_id => p_missao) $$;
select pg_temp.limpa();
do $$ begin perform pg_temp.oc(1, 10); perform public.definir_chefes(pg_temp.seg()); end $$;
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(1));
select is(pg_temp.chefe(), 'ativo cogumelo 7/8', '10 missões: vida 8, e uma já feita');
select pg_temp.ana();
select public.remover_missao(pg_temp.mis(n)) from generate_series(6, 10) n;
select is(pg_temp.chefe(), 'ativo cogumelo 3/4', 'ficaram 5 missões: vida 4, e o dano continua');
select pg_temp.nova('Nova 1'), pg_temp.nova('Nova 2');
select is(pg_temp.chefe(), 'ativo cogumelo 5/6', 'missão nova aumenta: 7 missões, vida 6');
select is((select missoes from public.chefe_da_semana(pg_temp.lia_id())), 7, 'a leitura mostra 7 missões');
select pg_temp.nova('Estudo', 'estudos');
select is(pg_temp.chefe(), 'ativo cogumelo 5/6', 'missão de outra habilidade não muda');
select pg_temp.nova('Editada', 'cuidado', pg_temp.mis(5));
select is(pg_temp.chefe(), 'ativo cogumelo 5/6', 'editar sem trocar a habilidade não muda');
select pg_temp.nova('Editada', 'estudos', pg_temp.mis(5));
select is(pg_temp.chefe(), 'ativo cogumelo 4/5', 'trocar a habilidade tira a missão da conta: 6 missões, vida 5');

select pg_temp.lia();
select public.concluir_missao(pg_temp.id(n)) from generate_series(2, 4) n;
select is(pg_temp.chefe(), 'ativo cogumelo 1/5', '4 feitas de 5');
select pg_temp.ana();
select public.remover_missao(o.missao_id) from public.missoes_dia o where o.titulo = 'Nova 2';
select is(pg_temp.chefe(), 'derrotado cogumelo 0/4', 'a vida ficou igual ao dano: derrotado');
select pg_temp.nova('Depois ' || n) from generate_series(1, 4) n;
select is(pg_temp.chefe(), 'derrotado cogumelo 0/4', 'derrotado não volta, nem com missões novas');

-- ---------------------------------------------------------------------------
-- Sobraram menos de 3 missões
-- ---------------------------------------------------------------------------
reset role;
select pg_temp.limpa();
do $$ begin perform pg_temp.oc(1, 4); perform public.definir_chefes(pg_temp.seg()); end $$;
set local role authenticated;
select pg_temp.ana();
select public.remover_missao(pg_temp.mis(n)) from generate_series(3, 4) n;
select is(pg_temp.chefe(), 'ativo cogumelo 2/2', 'sobraram 2 missões: vida 2, dá para vencer');
select public.remover_missao(pg_temp.mis(2));
select is(pg_temp.chefe(), 'ativo cogumelo 1/1', 'sobrou 1: vida 1');
select public.remover_missao(pg_temp.mis(1));
select is(pg_temp.chefe(), 'descanso', 'não sobrou nenhuma e sem dano: volta a ficar sem chefe');
select is((select count(*)::int from public.novidades), 0, 'sem baú e sem aviso');
select pg_temp.nova(t) from unnest(array['A', 'B', 'C']) t;
select is(pg_temp.chefe(), 'ativo sofa 3/3', 'missões de Cuidado de novo: o Cogumelo não volta, vem o Sofá, que também é de Cuidado');

-- ---------------------------------------------------------------------------
-- Troca no meio da semana
-- ---------------------------------------------------------------------------
select pg_temp.lia();
select public.marcar_chefe_visto((select id from public.chefe_da_semana(pg_temp.lia_id())));
select pg_temp.ana();
select pg_temp.nova(t, 'organizacao') from unnest(array['G', 'H', 'I']) t;
select pg_temp.nova(t, 'estudos') from unnest(array['D', 'E', 'F']) t;
select is(pg_temp.chefe(), 'ativo sofa 3/3', 'missões de outras habilidades não trocam o chefe');
select public.remover_missao(o.missao_id) from public.missoes_dia o where o.titulo in ('A', 'B', 'C');
select is(pg_temp.chefe(), 'ativo nuvem 3/3', 'o Sofá sai: vem a Nuvem, a próxima dele no rodízio, antes do Monstro');
select results_eq('select tipo::text, texto from public.novidades', $$values ('chefe_novo', 'Novo chefe: Nuvem da Distração')$$,
  'a Lia tinha visto o Sofá hoje: Novidades avisa uma vez');
select public.remover_missao(o.missao_id) from public.missoes_dia o where o.titulo in ('D', 'E', 'F');
select is(pg_temp.chefe(), 'ativo monstro 3/3', 'a Nuvem sai: o rodízio dá a volta até o Monstro');
select is((select count(*)::int from public.novidades), 1, 'ela não chegou a ver a Nuvem: sem aviso');
select pg_temp.nova(t, 'estudos') from unnest(array['J', 'K', 'L']) t;
select public.remover_missao(o.missao_id) from public.missoes_dia o where o.titulo in ('G', 'H', 'I');
select is(pg_temp.chefe(), 'descanso', 'os 4 já saíram: sem chefe até a próxima semana');

-- Visto ontem não conta; a semana seguinte continua do chefe novo.
reset role;
select pg_temp.limpa();
do $$ begin
  perform pg_temp.oc(1, 3);
  perform pg_temp.oc(4, 6, 'estudos');
  perform public.definir_chefes(pg_temp.seg());
  update public.chefes_semana set visto_em = now() - interval '1 day';
end $$;
set local role authenticated;
select pg_temp.theo();
select public.marcar_chefe_visto(c.id) from public.chefes_semana c;
select pg_temp.ana();
select public.remover_missao(pg_temp.mis(n)) from generate_series(1, 3) n;
select is(pg_temp.chefe(), 'ativo nuvem 3/3', 'troca do Cogumelo pela Nuvem');
select is((select count(*)::int from public.novidades), 0, 'viu só ontem, e quem marcou hoje foi o Theo: sem aviso');
reset role;
do $$ begin
  perform pg_temp.oc(21, 23, 'cuidado', pg_temp.lia_id(), pg_temp.seg() + 7);
  perform pg_temp.oc(24, 26, 'organizacao', pg_temp.lia_id(), pg_temp.seg() + 7);
  perform pg_temp.oc(27, 29, 'estudos', pg_temp.lia_id(), pg_temp.seg() + 7);
  perform public.definir_chefes(pg_temp.seg() + 7);
end $$;
select is((select chefe from public.chefes_semana where jogador_id = pg_temp.lia_id() and semana = pg_temp.seg() + 7), 'cogumelo',
  'na semana seguinte, o rodízio continua depois da Nuvem, e quem saiu pode voltar');

-- A única que tirou vida ficou de antes; as da semana saíram todas: vale o que a criança fez.
reset role;
select pg_temp.limpa();
do $$ begin
  perform pg_temp.oc(1, 3);
  perform pg_temp.oc(9, 9, 'cuidado', pg_temp.lia_id(), pg_temp.seg() - 1, true);
  perform public.definir_chefes(pg_temp.seg());
end $$;
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(9));
select is(pg_temp.chefe(), 'ativo cogumelo 2/3', 'a que ficou de antes também tira vida');
select pg_temp.ana();
select public.remover_missao(pg_temp.mis(n)) from generate_series(1, 3) n;
select is(pg_temp.chefe(), 'derrotado cogumelo 0/1', 'saíram todas, mas já havia dano: derrotado');

-- ---------------------------------------------------------------------------
-- Sem chefe: aparece na hora em que uma habilidade chega a 3 missões no resto da semana
-- ---------------------------------------------------------------------------
reset role;
select pg_temp.limpa();
do $$ begin perform public.definir_chefes(pg_temp.seg()); end $$;
set local role authenticated;
select pg_temp.ana();
select pg_temp.nova('Um'), pg_temp.nova('Dois');
select is(pg_temp.chefe(), 'descanso', 'com 2 missões, ainda sem chefe');
select pg_temp.nova('Três');
select is(pg_temp.chefe(), 'ativo cogumelo 3/3', 'com a terceira, sai do descanso');
reset role;
select is((select count(*)::int from public.chefes_semana where jogador_id = pg_temp.lia_id()), 1, 'na mesma semana, sem linha repetida');

select pg_temp.limpa();
-- Jogador novo (sem semana definida) e missões de dias que já passaram, que não contam.
do $$ begin perform pg_temp.oc(1, 5, 'cuidado', pg_temp.lia_id(), pg_temp.seg() - 1); end $$;
set local role authenticated;
select pg_temp.nova(t, 'estudos') from unnest(array['A', 'B', 'C']) t;
select is(pg_temp.chefe(), 'ativo nuvem 3/3', 'primeiro cadastro no meio da semana: já ganha o chefe, na ordem do rodízio');
select is((select desde from public.chefes_semana where jogador_id = pg_temp.lia_id()), public.hoje_sp(), 'conta a partir de hoje');

-- ---------------------------------------------------------------------------
-- Semana que passou
-- ---------------------------------------------------------------------------
reset role;
select pg_temp.limpa();
do $$ begin
  perform pg_temp.oc(1, 3, 'cuidado', pg_temp.lia_id(), pg_temp.seg() - 1, true);
  perform public.definir_chefes(pg_temp.seg() - 7);
end $$;
select is(pg_temp.chefe(pg_temp.lia_id(), pg_temp.seg() - 7), 'descanso', 'semana que passou não ganha chefe');
update public.chefes_semana set chefe = 'cogumelo', habilidade = 'cuidado', desde = semana, missoes = 3, vida_total = 3
 where jogador_id = pg_temp.lia_id();
select is(pg_temp.chefe(pg_temp.lia_id(), pg_temp.seg() - 7), 'foi_embora cogumelo 3/3', 'não venceu até domingo: foi embora');
select is((select count(*)::int from public.novidades) + public.saldo_estrelas(pg_temp.lia_id()), 0, 'sem aviso e sem perder nada');
set local role authenticated;
select pg_temp.lia();
select public.concluir_missao(pg_temp.id(n), null,
  extract(epoch from now() - (pg_temp.seg() - 1 + time '20:00') at time zone 'America/Sao_Paulo')::int) from generate_series(1, 3) n;
select is(pg_temp.chefe(pg_temp.lia_id(), pg_temp.seg() - 7), 'derrotado cogumelo 0/3', 'feitas no domingo sem internet: valem para o chefe de domingo');
select is(public.abrir_bau((select id from public.chefe_da_semana(pg_temp.lia_id(), pg_temp.seg() - 7))), 5, 'e o baú antigo ainda abre');

-- ---------------------------------------------------------------------------
-- Quem lê e quem escreve
-- ---------------------------------------------------------------------------
select pg_temp.theo();
select is(pg_temp.chefe(pg_temp.lia_id(), pg_temp.seg() - 7), null, 'o Theo não vê o chefe da Lia');
select throws_ok($$update public.chefes_semana set derrotado_em = now()$$, '42501', null, 'ninguém escreve direto');
select throws_ok($$select public._conferir_chefe(pg_temp.lia_id(), pg_temp.seg())$$, '42501', null, 'a função interna é fechada');
select throws_ok($$select public.definir_chefes(pg_temp.seg())$$, '42501', null, 'só a rotina define o chefe');

select * from finish();
rollback;
