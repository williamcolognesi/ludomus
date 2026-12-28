-- US-B03 · Autonomia: dá XP, para de dar moedas, dá o selo e dá para desfazer sem tirar nada.
-- Depende do seed (Ana é a mãe, Lia c0..01, Theo c0..02).
begin;
create extension if not exists pgtap with schema extensions;
select plan(43);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('fa100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Aut', 'jogadores', 'aut-1');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('fa100000-0000-4000-8000-000000000001', 'fa200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour');
delete from public.chefes_semana; delete from public.missoes; delete from public.novidades;

create function pg_temp.lia() returns uuid language sql as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana' then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia' then '{"role":"authenticated","sessao_id":"fa200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated"}' end, true) $$;
create function pg_temp.salva(p_titulo text, p_auto boolean, p_id uuid default null, p_quem uuid[] default null,
                              p_conf public.confirmacao_missao default 'na_hora',
                              p_rep public.repeticao_missao default 'todo_dia') returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => p_titulo, p_icone => 'bed',
    p_jogadores => coalesce(p_quem, array[pg_temp.lia()]), p_periodo => 'manha', p_repeticao => p_rep, p_confirmacao => p_conf,
    p_moedas => 10, p_data_unica => case when p_rep = 'uma_vez' then public.hoje_sp() end, p_missao_id => p_id, p_autonomia => p_auto) $$;
create temp table m (nome text primary key, id uuid);
grant all on m to authenticated;
create function pg_temp.mid(p text) returns uuid language sql as $$ select id from m where nome = p $$;
create function pg_temp.hoje(p text, p_quem uuid default 'c0000000-0000-4000-8000-000000000001') returns uuid language sql as $$
  select id from public.missoes_dia where missao_id = (select id from m where nome = p) and jogador_id = p_quem and data = public.hoje_sp() $$;

set local role authenticated;
select pg_temp.entra('ana');

-- Ligar --------------------------------------------------------------------
insert into m values ('banho', pg_temp.salva('Tomar banho', null)), ('cama', pg_temp.salva('Arrumar a cama', null, p_conf => 'guardiao')),
                     ('tenis', pg_temp.salva('Calçar o tênis', null));
select is((select bool_or(autonomia) from public.missoes_dia where missao_id = pg_temp.mid('banho')), false, 'missão nova não é autonomia');
select is((select count(*)::int from public.ja_sei_fazer(pg_temp.lia())), 0, 'sem selo ainda');

select pg_temp.salva('Tomar banho', true, pg_temp.mid('banho'));
select results_eq($$select distinct autonomia, moedas, xp from public.missoes_dia where missao_id = pg_temp.mid('banho')$$,
  $$values (true, 0, 10)$$, 'de hoje em diante: sem moedas, com o mesmo XP');
select is((select moedas from public.missoes where id = pg_temp.mid('banho')), 10, 'o valor em moedas fica guardado');
select results_eq($$select titulo, desde from public.ja_sei_fazer(pg_temp.lia())$$,
  $$values ('Tomar banho', public.hoje_sp())$$, 'ganha o selo com a data');
select is((select count(*)::int from public.novidades where jogador_id = pg_temp.lia() and tipo::text = 'missao_sozinho'), 1,
  'a jogadora recebe a novidade');
select is((select texto from public.novidades where jogador_id = pg_temp.lia() and tipo::text = 'missao_sozinho'),
  'Novo selo “Já sei fazer sozinho”: Tomar banho. Ela continua no seu dia e dá XP.', 'com o texto do doc');

-- Fazer --------------------------------------------------------------------
reset role;
create temp table antes as select public.saldo_moedas(pg_temp.lia()) as moedas,
  (select coalesce(sum(xp), 0)::bigint from public.lancamentos_xp where jogador_id = pg_temp.lia()) as xp;
grant all on antes to authenticated;
set local role authenticated;
select pg_temp.entra('lia');
select is((select x -> 'autonomia' from jsonb_array_elements(public.meu_dia() -> 'missoes') x where x ->> 'titulo' = 'Tomar banho'),
  'true'::jsonb, 'Meu dia diz que é autonomia');
select is((select x -> 'autonomia' from jsonb_array_elements(public.meu_dia() -> 'missoes') x where x ->> 'titulo' = 'Arrumar a cama'),
  'false'::jsonb, 'e que a outra não é');
select is((select count(*)::int from public.ja_sei_fazer(pg_temp.lia())), 1, 'a jogadora vê o próprio selo');
select is((select count(*)::int from public.ja_sei_fazer(pg_temp.theo())), 0, 'e não vê o do irmão');
select public.concluir_missao(pg_temp.hoje('banho'));
select public.concluir_missao(pg_temp.hoje('tenis'));
select public.concluir_missao(pg_temp.hoje('cama'));
select is((select status::text from public.missoes_dia where id = pg_temp.hoje('banho')), 'concluida', 'conclui normalmente');
reset role;
select is((select sum(xp) from public.lancamentos_xp where jogador_id = pg_temp.lia()) - (select xp from antes), 20::bigint,
  'XP entra nas duas de só marcar');
select is(public.saldo_moedas(pg_temp.lia()) - (select moedas from antes)::int, 10, 'moedas só da que não é autonomia');
select is((select count(*)::int from public.lancamentos_moedas where ocorrencia_id = pg_temp.hoje('banho')), 0, 'sem lançamento vazio');
select ok((select ganhou from public.estrela_do_dia(pg_temp.lia(), public.hoje_sp()))
      and (select contou_em from public.missoes_dia where id = pg_temp.hoje('banho')) = public.hoje_sp(), 'conta para a estrela do dia');

-- O que já foi enviado não muda ---------------------------------------------
set local role authenticated;
select pg_temp.entra('ana');
select pg_temp.salva('Arrumar a cama', true, pg_temp.mid('cama'), p_conf => 'guardiao');
select is((select moedas from public.missoes_dia where id = pg_temp.hoje('cama')), 10, 'a que espera o Guardião mantém as moedas prometidas');
select public.aprovar_missao(pg_temp.hoje('cama'));
select is(public.saldo_moedas(pg_temp.lia()) - (select moedas from antes)::int, 20, 'e elas entram ao aprovar');

-- Manter, juntar outro jogador e desfazer -------------------------------------
reset role;
update public.missoes_jogadores set autonomia_desde = public.hoje_sp() - 5 where missao_id = pg_temp.mid('banho');
set local role authenticated;
select pg_temp.salva('Banho', null, pg_temp.mid('banho'));
select results_eq($$select titulo, desde from public.ja_sei_fazer(pg_temp.lia()) where missao_id = pg_temp.mid('banho')$$,
  $$values ('Banho', public.hoje_sp() - 5)$$, 'editar sem falar de autonomia mantém o selo e a data');
select pg_temp.salva('Banho', true, pg_temp.mid('banho'), array[pg_temp.lia(), pg_temp.theo()]);
select results_eq($$select jogador_id, autonomia_desde from public.missoes_jogadores where missao_id = pg_temp.mid('banho') order by 1$$,
  $$values (pg_temp.lia(), public.hoje_sp() - 5), (pg_temp.theo(), public.hoje_sp())$$, 'quem entra ganha o selo hoje; quem já tinha mantém');
select is((select count(*)::int from public.novidades where tipo::text = 'missao_sozinho' and jogador_id = pg_temp.lia()
             and referencia_id = pg_temp.mid('banho')), 1, 'sem repetir a novidade');
select is((select moedas from public.missoes_dia where id = pg_temp.hoje('banho', pg_temp.theo())), 0, 'o dia do Theo já vem sem moedas');

select pg_temp.salva('Banho', false, pg_temp.mid('banho'), array[pg_temp.lia(), pg_temp.theo()]);
select is((select moedas from public.missoes_dia where id = pg_temp.hoje('banho', pg_temp.theo())), 10, 'desfeito, volta a dar moedas');
select is((select count(*)::int from public.missoes_jogadores where missao_id = pg_temp.mid('banho') and autonomia_desde is not null), 0,
  'o selo sai');
reset role;
select is(public.saldo_moedas(pg_temp.lia()) - (select moedas from antes)::int, 20, 'desfazer não tira moedas');
select is((select sum(xp) from public.lancamentos_xp where jogador_id = pg_temp.lia()) - (select xp from antes), 30::bigint, 'nem XP');
set local role authenticated;

-- Uma vez só ---------------------------------------------------------------
select throws_ok($$select pg_temp.salva('Vacina', true, p_rep => 'uma_vez')$$, 'P0001', 'autonomia_invalida', 'uma vez só não vira autonomia');
select lives_ok($$select pg_temp.salva('Vacina', false, p_rep => 'uma_vez')$$, 'mas salva com a autonomia desligada');

-- Permissões ----------------------------------------------------------------
select throws_ok($$update public.missoes_jogadores set autonomia_desde = null$$, '42501', null, 'o cliente não mexe direto');
reset role;
select ok(not has_function_privilege('anon', 'public.ja_sei_fazer(uuid)', 'execute'), 'sem login, não lê os selos');

-- Quase lá -----------------------------------------------------------------
delete from public.missoes;
-- Missão n: veio nos últimos p_total dias e foi feita no dia nos p_feitas mais recentes.
create function pg_temp.hab(n int, p_titulo text, p_total int, p_feitas int) returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao)
  values (('fa300000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid, 'b0000000-0000-4000-8000-000000000001', p_titulo, 'bed', 'manha', 'todo_dia');
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select id, pg_temp.lia(), guilda_id from public.missoes where titulo = p_titulo;
  insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas,
                                  status, feita_em, contou_em)
  select m.guilda_id, m.id, pg_temp.lia(), public.hoje_sp() - d, m.titulo, 'bed', 'cuidado', 'manha', 'na_hora', 10, 5,
         case when d <= p_feitas then 'concluida' else 'pendente' end::public.status_ocorrencia,
         case when d <= p_feitas then now() - d * interval '1 day' end, case when d <= p_feitas then public.hoje_sp() - d end
    from public.missoes m, generate_series(1, p_total) d where m.titulo = p_titulo;
$$;
create function pg_temp.id(p text) returns uuid language sql as $$ select id from public.missoes where titulo = p $$;
create function pg_temp.dia(p text, d int) returns uuid language sql as $$
  select id from public.missoes_dia where titulo = p and data = public.hoje_sp() - d $$;
create function pg_temp.quase() returns text language sql as $$ select titulo || ' ' || vezes || '/' || de from public.quase_la(pg_temp.lia()) $$;
select pg_temp.hab(1, 'Cama', 20, 11), pg_temp.hab(2, 'Ler', 9, 9), pg_temp.hab(3, 'Dentes', 20, 20);
insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas)
select guilda_id, id, pg_temp.lia(), public.hoje_sp(), titulo, 'bed', 'cuidado', 'manha', 'na_hora', 10, 5 from public.missoes;

set local role authenticated;
select pg_temp.entra('lia');
select is(pg_temp.quase(), 'Dentes 14/14', 'mostra a mais perto de 14, só das últimas 14, sem contar a de hoje por fazer');
select is((select count(*)::int from public.sem_ajuda_da_missao(pg_temp.id('Cama'))), 0, 'a lista por jogador é do Guardião');
reset role;
update public.missoes_jogadores set autonomia_desde = public.hoje_sp() where missao_id = pg_temp.id('Dentes');
set local role authenticated;
select is(pg_temp.quase(), 'Cama 11/14', 'a que já é autonomia não aparece');
select is((select count(*)::int from public.quase_la(pg_temp.theo())), 0, 'não vê a do irmão');
select pg_temp.entra('ana');
select results_eq($$select nome, vezes, de from public.sem_ajuda_da_missao(pg_temp.id('Cama'))$$, $$values ('Lia', 11, 14)$$,
  'o Guardião vê o mesmo número');
select results_eq($$select vezes from public.sem_ajuda_da_missao(pg_temp.id('Ler'))$$, $$values (9)$$, 'e vê também abaixo de 10');
reset role;
update public.missoes_dia set devolvido_em = now() where id = pg_temp.dia('Cama', 1);
select is(pg_temp.quase(), 'Cama 10/14', 'devolvida não soma, e nada zera');
insert into public.pedidos_ajuda (guilda_id, jogador_id, ocorrencia_id, motivo)
select guilda_id, jogador_id, id, (enum_range(null::public.motivo_ajuda))[1] from public.missoes_dia where id = pg_temp.dia('Cama', 2);
select is(pg_temp.quase(), null, 'com pedido de ajuda não soma; abaixo de 10 não aparece');
update public.missoes_dia set status = 'concluida', feita_em = now(), contou_em = public.hoje_sp() where id = pg_temp.dia('Cama', 0);
select is(pg_temp.quase(), 'Cama 10/14', 'a de hoje soma assim que é feita');
update public.missoes_dia set contou_em = data + 1 where id = pg_temp.dia('Cama', 3);
select is(pg_temp.quase(), null, 'feita em outro dia não soma');
update public.missoes_dia set contou_em = data where id = pg_temp.dia('Cama', 3);
update public.missoes set repeticao = 'uma_vez', data_unica = public.hoje_sp() where id = pg_temp.id('Cama');
select is(pg_temp.quase(), null, 'missão de uma vez só não aparece');
update public.missoes set repeticao = 'todo_dia', data_unica = null, removida_em = now() where id = pg_temp.id('Cama');
select is(pg_temp.quase(), null, 'nem missão apagada');
select ok(not has_function_privilege('anon', 'public.quase_la(uuid)', 'execute')
  and not has_function_privilege('anon', 'public.sem_ajuda_da_missao(uuid)', 'execute'), 'sem login, não lê');

select * from finish();
rollback;
