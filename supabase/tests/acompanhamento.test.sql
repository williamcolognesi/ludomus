-- US-D08, US-D01 · Acompanhamento e Visão geral.
-- Depende do seed (Ana é a mãe, Carlos o pai, Lia c0..01 kid, Theo c0..02 teen).
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('ff100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'E1', 'jogadores', 'aco-1'),
  ('ff100000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'E2', 'jogadores', 'aco-2');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('ff100000-0000-4000-8000-000000000001', 'ff200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('ff100000-0000-4000-8000-000000000002', 'ff200000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
insert into auth.users (id, email, email_confirmed_at) values ('ff000000-0000-4000-8000-000000000009', 'outra-aco@teste.dev', now());
delete from public.lancamentos_estrelas; delete from public.lancamentos_xp; delete from public.chefes_semana;
delete from public.missoes; delete from public.historico_guilda;

create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'   then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'outra' then '{"sub":"ff000000-0000-4000-8000-000000000009","role":"authenticated"}'
    when 'lia'   then '{"role":"authenticated","sessao_id":"ff200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated","sessao_id":"ff200000-0000-4000-8000-000000000002"}' end, true) $$;
delete from public.novidades; delete from public.sugestoes; delete from public.lancamentos_moedas; delete from public.alertas;
delete from public.recompensas; delete from public.itens_jogador;
create function pg_temp.id(n int) returns uuid language sql immutable as $$ select ('ff300000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.seg() returns date language sql stable as $$ select public.inicio_semana(public.hoje_sp()) - 7 $$;
create function pg_temp.oc(n int, p uuid, p_data date, p_status public.status_ocorrencia, p_uma_vez boolean default false, p_fez date default null, p_quem uuid default null)
returns void language plpgsql security definer as $$
declare q timestamptz := (coalesce(p_fez, p_data) + time '12:00') at time zone 'America/Sao_Paulo';
begin
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, data_unica, criado_em)
  values (pg_temp.id(n), pg_temp.g(), 'M' || n, 'bed', 'manha', case when p_uma_vez then 'uma_vez' else 'todo_dia' end::public.repeticao_missao,
          case when p_uma_vez then p_data end, q);
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values (pg_temp.id(n), p, pg_temp.g());
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, status, uma_vez, feita_em, contou_em, devolvido_em, aprovado_em, aprovado_por)
  values (pg_temp.id(n), pg_temp.g(), pg_temp.id(n), p, p_data, 'M' || n, 'bed', 'cuidado', 'manha', 'guardiao', 15, 10, p_status, p_uma_vez,
          case when p_status <> 'pendente' then q end, case when p_status <> 'pendente' then coalesce(p_fez, p_data) end,
          case when p_status = 'devolvida' then q end, case when p_quem is not null then q end, p_quem);
  if p_status = 'concluida' then
    insert into public.lancamentos_xp (guilda_id, jogador_id, habilidade, xp, ocorrencia_id, criado_em) values (pg_temp.g(), p, 'cuidado', 15, pg_temp.id(n), q);
    insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id, criado_em) values (pg_temp.g(), p, 10, 'missao', pg_temp.id(n), q);
  end if;
end $$;
create function pg_temp.dia(p int) returns jsonb language sql as $$
  select public.acompanhamento(pg_temp.g(), pg_temp.seg()) #> array['jogadores', '0', 'dias', p::text, 'missoes'] $$;
create function pg_temp.j(p text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.visao_geral(pg_temp.g()) -> 'jogadores') x where x ->> 'nome' = p $$;
grant execute on all functions in schema pg_temp to authenticated;
insert into public.guildas (id, nome) values (pg_temp.id(99), 'Guilda Vazia');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel) values (pg_temp.id(99), 'a0000000-0000-4000-8000-000000000001', 'mae');
create temp table vazia as select pg_temp.id(99) as id;
grant select on vazia to authenticated;
create temp table quem as select (select usuario_id from public.guardioes_guildas where guilda_id = pg_temp.g() and papel = 'pai') as pai;
grant select on quem to authenticated;

-- Semana passada da Lia: segunda com 1 de cada, terça vazia, quarta com a de uma vez só feita depois.
select pg_temp.oc(1, pg_temp.lia(), pg_temp.seg(), 'concluida', p_quem => (select pai from quem));
select pg_temp.oc(2, pg_temp.lia(), pg_temp.seg(), 'aguardando');
select pg_temp.oc(3, pg_temp.lia(), pg_temp.seg(), 'devolvida');
select pg_temp.oc(4, pg_temp.lia(), pg_temp.seg(), 'pendente');
select pg_temp.oc(5, pg_temp.lia(), pg_temp.seg(), 'pendente', true);
select pg_temp.oc(6, pg_temp.lia(), pg_temp.seg(), 'concluida', true, pg_temp.seg() + 2);
-- Hoje.
select pg_temp.oc(7, pg_temp.lia(), public.hoje_sp(), 'pendente');
select pg_temp.oc(8, pg_temp.lia(), public.hoje_sp(), 'aguardando');
select pg_temp.oc(9, pg_temp.theo(), public.hoje_sp(), 'aguardando');
select pg_temp.oc(10, pg_temp.theo(), public.hoje_sp(), 'concluida');

set local role authenticated;
select pg_temp.entra('ana');
-- Acompanhamento -------------------------------------------------------------
select is(pg_temp.dia(0), '{"total": 4, "feitas": 1, "aguardando": 1, "devolvidas": 1, "pendentes": 0, "nao_feitas": 1}'::jsonb,
  'um de cada; a de uma vez só, por fazer, não entra');
select is(pg_temp.dia(1) -> 'total', '0'::jsonb, 'dia sem missão');
select is(pg_temp.dia(2) -> 'feitas', '1'::jsonb, 'a de uma vez só conta no dia em que foi feita');
select is(public.acompanhamento(pg_temp.g(), pg_temp.seg() + 3) #> '{jogadores,0,semana}',
  '{"total": 5, "feitas": 2, "aguardando": 1, "devolvidas": 1, "pendentes": 0, "nao_feitas": 1}'::jsonb, 'a soma da semana, por qualquer dia dela');
select is(jsonb_array_length(public.acompanhamento(pg_temp.g()) -> 'jogadores'), 2, 'todos os jogadores');
select is(jsonb_array_length(public.acompanhamento(pg_temp.g(), null, pg_temp.theo()) -> 'jogadores'), 1, 'ou um só');
select is(public.acompanhamento(pg_temp.g()) ->> 'de', public.inicio_semana(public.hoje_sp())::text, 'abre na semana atual');
select is((select count(*)::int from jsonb_array_elements(public.acompanhamento(pg_temp.g()) #> '{jogadores,0,dias}') d where d -> 'missoes' = 'null'),
  6 - (public.hoje_sp() - public.inicio_semana(public.hoje_sp())), 'dia que não chegou vem nulo');
select throws_ok($$select public.acompanhamento(pg_temp.g(), public.hoje_sp() + 7)$$, 'P0001', 'semana_invalida', 'semana que não chegou');
select throws_ok($$select public.acompanhamento(pg_temp.g(), null, pg_temp.g())$$, 'P0001', 'jogador_nao_encontrado', 'jogador de fora');

-- Moedas ---------------------------------------------------------------------
select results_eq($$select x ->> 'titulo', (x ->> 'valor')::int, x ->> 'quem' from jsonb_array_elements(public.acompanhamento(pg_temp.g(), pg_temp.seg()) -> 'moedas') x$$,
  $$values ('M6', 10, null), ('M1', 10, 'Carlos')$$, 'a semana escolhida, com quem aprovou');
reset role;
insert into public.recompensas (id, guilda_id, jogador_id, titulo, categoria, preco) values (pg_temp.id(90), pg_temp.g(), pg_temp.theo(), 'Cinema', 'passeio', 5);
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, criado_em) values (pg_temp.g(), pg_temp.theo(), 70, 'saldo_anterior', now());
set local role authenticated;
select pg_temp.entra('theo');
select public.trocar_recompensa(pg_temp.id(90), 5);
select pg_temp.entra('ana');
create function pg_temp.troca() returns jsonb language sql as $$
  select x - 'id' - 'em' - 'jogador_id' from jsonb_array_elements(public.acompanhamento(pg_temp.g()) -> 'moedas') x where x ->> 'tipo' = 'troca' $$;
select is(pg_temp.troca(), '{"jogador": "Theo", "tipo": "troca", "valor": -5, "titulo": "Cinema", "pedido": "aguardando", "quem": null}'::jsonb, 'a troca que espera');
select ok(public.acompanhamento(pg_temp.g())::text not like '%saldo_anterior%', 'a soma da limpeza não aparece');

-- Visão geral ----------------------------------------------------------------
select is(public.visao_geral(pg_temp.g()) #> '{esperando,missoes}',
  jsonb_build_object('total', 3, 'por_jogador', '[{"jogador": "Lia", "total": 2}, {"jogador": "Theo", "total": 1}]'::jsonb,
    'primeiro', jsonb_build_object('jogador', 'Lia', 'titulo', 'M2', 'dia', pg_temp.seg())), 'missões para validar, com a mais antiga');
select is((select jsonb_agg(public.visao_geral(id) #> '{esperando,missoes}') from pg_temp.vazia), '[{"total": 0, "por_jogador": [], "primeiro": null}]'::jsonb, 'guilda sem nada esperando');
select is(public.visao_geral(pg_temp.g()) #> '{esperando,pedidos}', '{"total": 1, "primeiro": {"jogador": "Theo", "titulo": "Cinema"}}'::jsonb, 'pedido da loja');
select is(public.visao_geral(pg_temp.g()) #> '{esperando,ajuda}', '{"total": 0, "primeiro": null}'::jsonb, 'nenhuma ajuda');
select pg_temp.entra('lia');
select public.pedir_ajuda(pg_temp.id(7), 'nao_sei_fazer');
select public.sugerir_missao('Regar as plantas', 'cuidado', (enum_range(null::public.quando_sugestao))[1]);
select pg_temp.entra('ana');
select is(public.visao_geral(pg_temp.g()) #>> '{esperando,ajuda,primeiro,titulo}', 'M7', 'ajuda em qual missão');
select is(public.visao_geral(pg_temp.g()) #> '{esperando,sugestoes}', '{"total": 1, "primeiro": {"jogador": "Lia", "titulo": "Regar as plantas"}}'::jsonb, 'sugestão');
select public.responder_ajuda((select id from public.pedidos_ajuda where ocorrencia_id = pg_temp.id(7)), 'Já vou');
select is(public.visao_geral(pg_temp.g()) #> '{esperando,ajuda,total}', '0'::jsonb, 'respondida sai');
select is(pg_temp.j('Lia') -> 'hoje', '{"total": 2, "feitas": 0, "aguardando": 1, "devolvidas": 0, "pendentes": 1, "nao_feitas": 0}'::jsonb, 'hoje da Lia');
select is(pg_temp.j('Lia') #> '{estrela,feitas}', '1'::jsonb, 'para a estrela, a que espera já conta');
select is(pg_temp.j('Theo') -> 'moedas', '75'::jsonb, 'saldo');
select is(pg_temp.j('Theo') #>> '{habilidades,0,nome}', 'Vigor', 'nome da faixa');
select is(pg_temp.j('Lia') #>> '{chefe,situacao}', 'descanso', 'semana sem chefe');
select is(pg_temp.j('Lia') #>> '{heroi,estilo}', 'fofo', 'o herói dela');
select is(pg_temp.j('Theo') -> 'semana', public.acompanhamento(pg_temp.g(), null, pg_temp.theo()) #> '{jogadores,0,semana}', 'a mesma conta nas duas telas');

-- Quem saiu ------------------------------------------------------------------
reset role;
delete from public.guardioes_guildas where guilda_id = pg_temp.g() and usuario_id = (select pai from quem);
set local role authenticated;
select ok(public.acompanhamento(pg_temp.g(), pg_temp.seg())::text like '%Ex-Guardião%', 'quem saiu da guilda vira Ex-Guardião');

-- O mesmo número no app ------------------------------------------------------
select pg_temp.entra('lia');
select is((select (x ->> 'total')::int from jsonb_array_elements(public.meu_diario(pg_temp.seg()) -> 'dias') x where x ->> 'dia' = pg_temp.seg()::text), 4, 'Meu diário e painel contam igual');
select throws_ok($$select public.acompanhamento(pg_temp.g())$$, 'P0001', 'sem_permissao', 'jogador não abre o Acompanhamento');
select throws_ok($$select public.visao_geral(pg_temp.g())$$, 'P0001', 'sem_permissao', 'nem a Visão geral');
select is((select count(*)::int from public._missoes_dos_dias(pg_temp.theo(), pg_temp.seg(), public.hoje_sp())), 0, 'nem os dias do irmão');
select pg_temp.entra('outra');
select throws_ok($$select public.acompanhamento(pg_temp.g())$$, 'P0001', 'sem_permissao', 'nem outra guilda');
select throws_ok($$select public.visao_geral(pg_temp.g())$$, 'P0001', 'sem_permissao', 'nem outra guilda');
select throws_ok($$select public.visao_geral(null)$$, 'P0001', 'sem_permissao', 'sem guilda');
reset role;
select * from finish();
rollback;
