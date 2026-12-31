-- US-J08, US-D03 · Medalhas, Conquistas, Meu diário e Elogiar.
-- Depende do seed (Ana é a mãe, Lia c0..01 kid, Theo c0..02 teen) e dos 4 chefes.
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('fe100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'E1', 'jogadores', 'med-1'),
  ('fe100000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'E2', 'jogadores', 'med-2');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('fe100000-0000-4000-8000-000000000001', 'fe200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('fe100000-0000-4000-8000-000000000002', 'fe200000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
insert into auth.users (id, email, email_confirmed_at) values ('fe000000-0000-4000-8000-000000000009', 'outra-med@teste.dev', now());
delete from public.lancamentos_estrelas; delete from public.lancamentos_xp; delete from public.chefes_semana;
delete from public.missoes; delete from public.historico_guilda;

create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'   then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'outra' then '{"sub":"fe000000-0000-4000-8000-000000000009","role":"authenticated"}'
    when 'lia'   then '{"role":"authenticated","sessao_id":"fe200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated","sessao_id":"fe200000-0000-4000-8000-000000000002"}' end, true) $$;
delete from public.novidades; delete from public.sugestoes; delete from public.medalhas_jogador;
create function pg_temp.id(n int) returns uuid language sql immutable as $$ select ('fe300000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mes() returns date language sql stable as $$ select (date_trunc('month', public.hoje_sp()) - interval '1 month')::date $$;
create function pg_temp.seg() returns date language sql stable as $$ select public.inicio_semana(public.hoje_sp()) - 21 $$;
-- A missão n, numa data, no estado pedido.
create function pg_temp.oc(n int, p uuid, p_data date, p_status public.status_ocorrencia, p_hab text default 'cuidado', p_uma_vez boolean default false)
returns void language plpgsql security definer as $$
declare q timestamptz := (p_data + time '12:00') at time zone 'America/Sao_Paulo';
begin
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, data_unica, criado_em)
  values (pg_temp.id(n), pg_temp.g(), 'M' || n, 'bed', 'manha', case when p_uma_vez then 'uma_vez' else 'todo_dia' end::public.repeticao_missao,
          case when p_uma_vez then p_data end, q);
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values (pg_temp.id(n), p, pg_temp.g());
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, status, uma_vez, feita_em, contou_em, devolvido_em)
  values (pg_temp.id(n), pg_temp.g(), pg_temp.id(n), p, p_data, 'M' || n, 'bed', p_hab, 'manha', 'guardiao', 15, 0, p_status, p_uma_vez,
          case when p_status <> 'pendente' then q end, case when p_status <> 'pendente' then p_data end, case when p_status = 'devolvida' then q end);
  if p_status = 'concluida' then
    insert into public.lancamentos_xp (guilda_id, jogador_id, habilidade, xp, ocorrencia_id, criado_em) values (pg_temp.g(), p, p_hab, 15, pg_temp.id(n), q);
  end if;
end $$;
create function pg_temp.estrela(p uuid, p_data date) returns void language sql security definer as $$
  insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data) values (pg_temp.g(), p, 1, 'dia', p_data) $$;
create function pg_temp.chefe(p uuid, p_semana date, p_chefe text) returns void language plpgsql security definer as $$
begin
  insert into public.chefes_semana (guilda_id, jogador_id, semana, chefe, habilidade, desde, missoes, vida_total) values (pg_temp.g(), p, p_semana, p_chefe, 'cuidado', p_semana, 3, 3);
  update public.chefes_semana set dano = 3, derrotado_em = (p_semana + time '12:00') at time zone 'America/Sao_Paulo' where jogador_id = p and semana = p_semana;
end $$;
create function pg_temp.tem(p uuid) returns text[] language sql security definer as $$
  select coalesce(array_agg(t.medalha order by m.ordem), '{}') from public.medalhas_jogador t join public.medalhas m on m.codigo = t.medalha where t.jogador_id = p $$;
create function pg_temp.med(p text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.minhas_conquistas() -> 'medalhas') x where x ->> 'codigo' = p $$;
grant execute on all functions in schema pg_temp to authenticated;
-- Na vida real, as medalhas são conferidas no fim da transação.
set constraints all immediate;

select is((select meta::int from public.medalhas where codigo = 'cacador_chefes'), (select count(*)::int from public.chefes), 'o caçador precisa de todos os chefes');

-- Jogador novo ---------------------------------------------------------------
set local role authenticated;
select pg_temp.entra('lia');
select is(public.minhas_conquistas() -> 'novo', 'true'::jsonb, 'sem medalha: explica como ganhar');
select is(jsonb_array_length(public.minhas_conquistas() -> 'medalhas'), 8, 'as 8 aparecem');
select is(public.minhas_conquistas() -> 'recordes', '{"melhor_semana": null, "melhor_mes": null}'::jsonb, 'sem recordes');
select is(public.minhas_conquistas() -> 'chefes', '{"total": 4, "vencidos": []}'::jsonb, 'nenhum chefe ainda');
select is(public.minhas_conquistas() -> 'recado', 'null'::jsonb, 'sem recado');
select is(public.minhas_conquistas() #> '{habilidades,0}', '{"codigo": "cuidado", "nome": "Cuidado", "nivel": 1, "xp": 0, "xp_do_proximo": 50}'::jsonb, 'habilidade no nível 1');

-- Só missão confirmada -------------------------------------------------------
select pg_temp.oc(1, pg_temp.lia(), public.hoje_sp(), 'aguardando');
select is(pg_temp.tem(pg_temp.lia()), '{}', 'esperando o Guardião ainda não conta');
select pg_temp.entra('ana');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), 'Muito bem!')$$, 'P0001', 'missao_nao_concluida', 'elogio só depois de aprovar');
select public.aprovar_missao(pg_temp.id(1));
select is(pg_temp.tem(pg_temp.lia()), '{primeira_missao}', 'aprovou: primeira missão');
select results_eq($$select texto from public.novidades where tipo = 'medalha'$$, $$values ('Medalha nova: Primeira missão!')$$, 'avisa em Novidades');
select public.aprovar_missao(pg_temp.id(1));
select is((select count(*)::int from public.novidades where tipo = 'medalha'), 1, 'aprovar de novo não repete');

-- Elogiar --------------------------------------------------------------------
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), ' a ')$$, 'P0001', 'recado_invalido', 'recado curto');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), repeat('a', 281))$$, 'P0001', 'recado_invalido', 'recado longo');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), null)$$, 'P0001', 'recado_invalido', 'sem recado');
select public.elogiar_missao(pg_temp.id(1), ' Que  orgulho de você! ');
select public.elogiar_missao(pg_temp.id(1), 'Que orgulho de você!');
select results_eq($$select texto from public.novidades where tipo = 'elogio'$$, $$values ('Recado · Mãe Ana: “Que orgulho de você!”')$$, 'chega uma vez só');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), 'Outro recado')$$, 'P0001', 'missao_ja_elogiada', 'um recado por missão');
select ok(public.meus_dados()::text like '%elogiou_missao%', 'o elogio vai nos dados do Guardião');
select pg_temp.entra('lia');
select is(public.minhas_conquistas() -> 'recado' ->> 'texto', 'Que orgulho de você!', 'aparece em Conquistas');
select is(public.minhas_conquistas() -> 'recado' ->> 'de', 'Mãe Ana', 'com quem mandou');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), 'Eu mesma')$$, 'P0001', null, 'jogador não elogia');
select pg_temp.entra('outra');
select throws_ok($$select public.elogiar_missao(pg_temp.id(1), 'De fora')$$, 'P0001', 'ocorrencia_nao_encontrada', 'nem outra guilda');
select pg_temp.entra('ana');
select pg_temp.oc(2, pg_temp.lia(), public.hoje_sp(), 'aguardando');
select public.aprovar_missao(pg_temp.id(2), 'Valeu pelo capricho!');
select throws_ok($$select public.elogiar_missao(pg_temp.id(2), 'Mais um')$$, 'P0001', 'missao_ja_elogiada', 'o recado da aprovação já conta');

-- Contagens ------------------------------------------------------------------
select pg_temp.oc(n, pg_temp.lia(), pg_temp.mes() + 2, 'concluida', 'estudos') from generate_series(10, 18) n;
select pg_temp.entra('lia');
select is(pg_temp.med('dez_estudos') - 'codigo', '{"nome": "10 de estudos", "ganha_em": null, "faltam": 1}'::jsonb, 'falta 1 de estudos');
select is(pg_temp.med('cinquenta') -> 'faltam', '39'::jsonb, 'faltam 39 para as 50');
select is(pg_temp.med('semana_cheia') -> 'faltam', 'null'::jsonb, 'semana cheia não conta uma a uma');
select pg_temp.oc(19, pg_temp.lia(), pg_temp.mes() + 2, 'concluida', 'estudos');
select ok('dez_estudos' = any (pg_temp.tem(pg_temp.lia())), 'a décima dá a medalha');
select is(pg_temp.med('dez_estudos') -> 'faltam', 'null'::jsonb, 'ganha: não falta nada');
select is(public.minhas_conquistas() #> '{habilidades,2}', '{"codigo": "estudos", "nome": "Estudos", "nivel": 3, "xp": 0, "xp_do_proximo": 150}'::jsonb, '150 XP é o nível 3 da habilidade');

-- Estrelas -------------------------------------------------------------------
select pg_temp.estrela(pg_temp.lia(), pg_temp.seg() + n) from generate_series(3, 6) n;
select pg_temp.estrela(pg_temp.lia(), pg_temp.seg() + 7);
select ok(not 'semana_cheia' = any (pg_temp.tem(pg_temp.lia())), '5 dias seguidos em duas semanas não é semana cheia');
select pg_temp.estrela(pg_temp.lia(), pg_temp.seg());
select ok('semana_cheia' = any (pg_temp.tem(pg_temp.lia())), '5 dias na mesma semana, mesmo com buraco no meio');
select ok(not 'sete_estrelas' = any (pg_temp.tem(pg_temp.lia())), 'ainda são 6 estrelas');
select pg_temp.estrela(pg_temp.lia(), pg_temp.seg() + 9);
select ok('sete_estrelas' = any (pg_temp.tem(pg_temp.lia())), 'com 7, vem a medalha');
select is(public.minhas_conquistas() #> '{recordes,melhor_semana}', '5'::jsonb, 'recorde da semana');
select public.comprar_item('laco');
select is(array_length(pg_temp.tem(pg_temp.lia()), 1), 4, 'gastar estrela não tira medalha');

-- Chefes ---------------------------------------------------------------------
select pg_temp.chefe(pg_temp.lia(), pg_temp.seg() - 35, 'cogumelo');
select ok('primeiro_chefe' = any (pg_temp.tem(pg_temp.lia())), 'primeiro chefe');
select pg_temp.chefe(pg_temp.lia(), pg_temp.seg() - 28, 'cogumelo');
select pg_temp.chefe(pg_temp.lia(), pg_temp.seg() - 21, 'monstro');
select pg_temp.chefe(pg_temp.lia(), pg_temp.seg() - 14, 'sofa');
select is(pg_temp.med('cacador_chefes') -> 'faltam', '1'::jsonb, 'o mesmo chefe duas vezes conta uma');
select is(public.minhas_conquistas() #>> '{chefes,vencidos,0,vezes}', '2', 'cogumelo vencido 2 vezes');
select pg_temp.chefe(pg_temp.lia(), pg_temp.seg() - 7, 'nuvem');
select ok('cacador_chefes' = any (pg_temp.tem(pg_temp.lia())), 'caçador de chefes');

-- Ideia ----------------------------------------------------------------------
select public.sugerir_missao('Fazer um bolo', 'cuidado', (enum_range(null::public.quando_sugestao))[1]);
select ok(not 'ideia_aprovada' = any (pg_temp.tem(pg_temp.lia())), 'ideia esperando não conta');
select pg_temp.entra('ana');
select public.aprovar_sugestao((select id from public.sugestoes where titulo = 'Fazer um bolo'), 'facil', 5, public.hoje_sp() + 1, 'tarde');
select ok('ideia_aprovada' = any (pg_temp.tem(pg_temp.lia())), 'aprovada, sim');

-- 50 missões e a limpeza -------------------------------------------------------
select pg_temp.oc(n, pg_temp.lia(), public.hoje_sp() - 420, 'concluida', 'cuidado') from generate_series(100, 136) n;
select pg_temp.entra('lia');
select is(pg_temp.med('cinquenta') -> 'faltam', '1'::jsonb, '49 de 50');
create temp table antes as select public.minhas_conquistas() as c;
grant select on antes to authenticated;
reset role;
select public.apagar_dados_vencidos();
set local role authenticated;
select is((select count(*)::int from public.missoes_dia where data < public.hoje_sp() - 400), 0, 'as antigas saíram');
select is(public.minhas_conquistas(), (select c from antes), 'Conquistas continua igual depois da limpeza');
reset role; select public.apagar_dados_vencidos(); set local role authenticated;
select is(public.minhas_conquistas(), (select c from antes), 'e rodar de novo não muda');
select is(public.minhas_conquistas() #> '{recordes,melhor_mes}',
  jsonb_build_object('mes', date_trunc('month', public.hoje_sp() - 420)::date, 'missoes', 37), 'o recorde do mês fica');
select pg_temp.oc(200, pg_temp.lia(), pg_temp.mes() + 2, 'concluida');
select is(array_length(pg_temp.tem(pg_temp.lia()), 1), 8, 'as 8 medalhas');
select is((select count(*)::int from public.novidades where tipo = 'medalha'), 8, 'um aviso para cada');

-- Meu diário -----------------------------------------------------------------
select pg_temp.oc(301, pg_temp.lia(), pg_temp.mes() + 5, 'pendente');
select pg_temp.oc(302, pg_temp.lia(), pg_temp.mes() + 5, 'pendente', 'cuidado', true);
select pg_temp.oc(303, pg_temp.lia(), pg_temp.mes() + 5, 'aguardando');
create temp table d as select public.meu_diario(pg_temp.mes() + 10) as j;
select is((select j ->> 'mes' from d), pg_temp.mes()::text, 'o mês de qualquer dia dele');
select is((select j -> 'feitas' from d), '12'::jsonb, 'feitas no mês, com a que espera');
select is((select jsonb_array_length(j -> 'dias') from d), 2, 'só os dias com missão');
select is((select jsonb_path_query_first(j, '$.dias[1]') - 'dia' - 'estrela' from d),
  '{"feitas": 1, "total": 2, "missoes": [{"titulo": "M301", "icone": "bed", "feita": false, "situacao": "nao_feita"},
    {"titulo": "M303", "icone": "bed", "feita": true, "situacao": "aguardando"}]}'::jsonb, 'a de uma vez só, por fazer, não aparece no dia que passou');
select is(public.meu_diario() ->> 'hoje', public.hoje_sp()::text, 'sem mês, abre no atual');
select is(public.meu_diario((public.hoje_sp() + interval '2 months')::date) -> 'dias', '[]'::jsonb, 'mês que não chegou, vazio');
select pg_temp.oc(304, pg_temp.lia(), (pg_temp.mes() - interval '3 months')::date + 9, 'pendente');
select pg_temp.oc(305, pg_temp.lia(), (pg_temp.mes() - interval '5 months')::date + 9, 'pendente', 'cuidado', true);
select is(public.meu_diario() ->> 'primeiro_mes', (pg_temp.mes() - interval '3 months')::date::text, 'as setas voltam até o mês da primeira missão que o diário mostra');
select is(public.meu_diario(pg_temp.mes()) ->> 'primeiro_mes', public.meu_diario() ->> 'primeiro_mes', 'igual em qualquer mês');

select pg_temp.oc(n, pg_temp.lia(), pg_temp.mes() + 2, 'aguardando') from generate_series(500, 540) n;
select is(public.minhas_conquistas() #> '{recordes,melhor_mes,missoes}', '37'::jsonb, 'o recorde do mês só conta missão confirmada');

-- Quem vê --------------------------------------------------------------------
select pg_temp.entra('theo');
select is((select count(*)::int from public.medalhas_jogador), 0, 'Theo não vê as medalhas da Lia');
select is(pg_temp.med('dez_estudos') ->> 'nome', '10 de intelecto', 'nome da faixa 11+');
select is(jsonb_array_length(public.meu_diario(pg_temp.mes()) -> 'dias'), 0, 'nem o diário dela');
select is(public.meu_diario() ->> 'primeiro_mes', date_trunc('month', public.hoje_sp())::date::text, 'sem missão ainda, só o mês atual');
select throws_ok($$insert into public.medalhas_jogador (jogador_id, medalha, guilda_id) values (pg_temp.theo(), 'cinquenta', pg_temp.g())$$, '42501', null, 'ninguém se dá medalha');
select throws_ok($$select public._conferir_medalhas(pg_temp.theo())$$, '42501', null, 'nem pela função de dentro');
select pg_temp.entra('ana');
select is(public.minhas_conquistas(), null, 'Guardião não tem Conquistas');
select is(public.meu_diario(), null, 'nem diário');
select is(jsonb_array_length(public.dados_do_jogador(pg_temp.lia()) -> 'medalhas'), 8, 'as medalhas vão no arquivo de dados');
select pg_temp.entra('outra');
select is((select count(*)::int from public.medalhas_jogador) + (select count(*)::int from public.missoes_por_mes), 0, 'outra guilda não vê nada');

reset role;
delete from public.jogadores where id = pg_temp.lia();
select is((select count(*)::int from public.medalhas_jogador) + (select count(*)::int from public.missoes_por_mes), 0, 'excluir o jogador leva tudo');
select pg_temp.oc(600, pg_temp.theo(), public.hoje_sp(), 'concluida');
select is((select texto from public.novidades where jogador_id = pg_temp.theo() and tipo = 'medalha'), 'Medalha nova: Primeira missão', 'no 11+, sem exclamação');
select * from finish();
rollback;
