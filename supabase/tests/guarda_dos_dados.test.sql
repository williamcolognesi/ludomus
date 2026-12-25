-- US-B12 · Guarda dos dados: o que vence sai, o que está aberto fica e o jogador não perde nada.
-- Depende do seed (Guilda Souza; Ana a0..01; Lia c0..01, Theo c0..02).
begin;
select plan(28);

create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.id(n int) returns uuid language sql immutable as $$ select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mid(n int) returns uuid language sql immutable as $$ select ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
-- Missão n com uma ocorrência há p_dias; concluída lança XP 15 e 10 moedas há p_pontos dias.
create function pg_temp.oc(n int, p_quem uuid, p_dias int, p_status public.status_ocorrencia, p_uma_vez boolean default false, p_pontos int default null, p_missao int default null)
returns void language plpgsql as $$
declare q timestamptz := now() - make_interval(days => coalesce(p_pontos, p_dias));
begin
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, data_unica, criado_em)
  values (pg_temp.mid(coalesce(p_missao, n)), pg_temp.g(), 'M' || n, 'bed', 'manha',
          case when p_uma_vez then 'uma_vez' else 'todo_dia' end::public.repeticao_missao,
          case when p_uma_vez then public.hoje_sp() - p_dias end, now() - make_interval(days => p_dias)) on conflict do nothing;
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values (pg_temp.mid(coalesce(p_missao, n)), p_quem, pg_temp.g()) on conflict do nothing;
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, status, uma_vez, feita_em, devolvido_em)
  values (pg_temp.id(n), pg_temp.g(), pg_temp.mid(coalesce(p_missao, n)), p_quem, public.hoje_sp() - p_dias, 'M' || n, 'bed', 'cuidado', 'manha', 'na_hora', 15, 10,
          p_status, p_uma_vez, case when p_status <> 'pendente' then q end, case when p_status = 'devolvida' then q end);
  if p_status = 'concluida' then
    insert into public.lancamentos_xp (guilda_id, jogador_id, habilidade, xp, ocorrencia_id, criado_em) values (pg_temp.g(), p_quem, 'cuidado', 15, pg_temp.id(n), q);
    insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id, criado_em) values (pg_temp.g(), p_quem, 10, 'missao', pg_temp.id(n), q);
  end if;
end $$;
create function pg_temp.foto() returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('m', public.saldo_moedas(j.id), 'e', public.saldo_estrelas(j.id), 'n', (select to_jsonb(n) from public.nivel_do_heroi(j.id) n),
    'h', (select jsonb_agg(x.xp_total order by x.habilidade) from public.xp_por_habilidade x where x.jogador_id = j.id)) order by j.id) from public.jogadores j $$;

delete from public.missoes;
delete from public.recompensas;
delete from public.sugestoes;
delete from public.novidades;
delete from public.alertas;
delete from public.lancamentos_moedas;

select pg_temp.oc(1, pg_temp.lia(), 400, 'concluida');
select pg_temp.oc(2, pg_temp.lia(), 380, 'concluida');
select pg_temp.oc(3, pg_temp.lia(), 300, 'concluida');
select pg_temp.oc(4, pg_temp.lia(), 400, 'pendente');
select pg_temp.oc(5, pg_temp.lia(), 400, 'devolvida');
select pg_temp.oc(6, pg_temp.lia(), 400, 'aguardando');
select pg_temp.oc(7, pg_temp.lia(), 400, 'pendente', true);
select pg_temp.oc(8, pg_temp.lia(), 400, 'concluida', false, 100);
select pg_temp.oc(9, pg_temp.lia(), 400, 'pendente');
insert into public.pedidos_ajuda (guilda_id, jogador_id, ocorrencia_id, motivo) values (pg_temp.g(), pg_temp.lia(), pg_temp.id(9), 'travei');
-- De uma vez só, dividida: a Lia fez, o Theo ainda não.
select pg_temp.oc(10, pg_temp.lia(), 400, 'concluida', true);
select pg_temp.oc(11, pg_temp.theo(), 400, 'pendente', true, null, 10);
-- De uma vez só, feita: a missão sai junto.
select pg_temp.oc(12, pg_temp.theo(), 400, 'concluida', true);
select pg_temp.oc(13, pg_temp.lia(), 364, 'pendente');

insert into public.recompensas (id, guilda_id, jogador_id, titulo, categoria, preco, removida_em) values
  (pg_temp.mid(90), pg_temp.g(), pg_temp.lia(), 'Velha', 'passeio', 5, now() - interval '400 days'),
  (pg_temp.mid(91), pg_temp.g(), pg_temp.lia(), 'Atual', 'passeio', 5, null),
  (pg_temp.mid(92), pg_temp.g(), pg_temp.lia(), 'Esperando', 'passeio', 5, null);
insert into public.pedidos_loja (id, guilda_id, jogador_id, recompensa_id, titulo, categoria, preco, status, pedido_em, resolvido_em) values
  (pg_temp.id(90), pg_temp.g(), pg_temp.lia(), pg_temp.mid(90), 'Velha', 'passeio', 5, 'entregue', now() - interval '390 days', now() - interval '389 days'),
  (pg_temp.id(91), pg_temp.g(), pg_temp.lia(), pg_temp.mid(91), 'Atual', 'passeio', 5, 'cancelado', now() - interval '390 days', now() - interval '389 days'),
  (pg_temp.id(92), pg_temp.g(), pg_temp.lia(), pg_temp.mid(92), 'Esperando', 'passeio', 5, 'aguardando', now() - interval '390 days', null);
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id, criado_em) values
  (pg_temp.g(), pg_temp.lia(), -5, 'troca', pg_temp.id(90), now() - interval '390 days'),
  (pg_temp.g(), pg_temp.lia(), -5, 'troca', pg_temp.id(91), now() - interval '390 days'),
  (pg_temp.g(), pg_temp.lia(), 5, 'troca_devolvida', pg_temp.id(91), now() - interval '389 days'),
  (pg_temp.g(), pg_temp.lia(), -5, 'troca', pg_temp.id(92), now() - interval '390 days');
insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data, criado_em)
values (pg_temp.g(), pg_temp.lia(), 1, 'dia', public.hoje_sp() - 400, now() - interval '400 days');
insert into public.sugestoes (guilda_id, jogador_id, titulo, habilidade, quando, status, criado_em, respondido_em) values
  (pg_temp.g(), pg_temp.lia(), 'Ideia velha', 'cuidado', 'hoje', 'para_depois', now() - interval '400 days', now() - interval '399 days'),
  (pg_temp.g(), pg_temp.lia(), 'Ideia esperando', 'cuidado', 'hoje', 'esperando', now() - interval '400 days', null);
insert into public.novidades (guilda_id, jogador_id, tipo, texto, criado_em) values
  (pg_temp.g(), pg_temp.lia(), 'missao_confirmada', 'velha', now() - interval '400 days'), (pg_temp.g(), pg_temp.lia(), 'missao_confirmada', 'nova', now() - interval '300 days');
delete from public.alertas;
insert into public.alertas (guilda_id, categoria, precisa, titulo, criado_em, resolvido_em, referencia_id) values
  (pg_temp.g(), 'loja', false, 'velho', now() - interval '400 days', null, null),
  (pg_temp.g(), 'ajuda', true, 'resolvido', now() - interval '400 days', now() - interval '399 days', pg_temp.id(80)),
  (pg_temp.g(), 'ajuda', true, 'aberto', now() - interval '400 days', null, pg_temp.id(81));

-- Segurança
delete from public.aparelhos;
delete from public.convites;
insert into public.aparelhos (guilda_id, nome, uso, token_hash, criado_em, ultimo_uso_em, desconectado_em) values
  (pg_temp.g(), 'Fora há 7 meses', 'jogadores', 'h1', now() - interval '1 year', null, now() - interval '7 months'),
  (pg_temp.g(), 'Fora há 5 meses', 'jogadores', 'h2', now() - interval '1 year', null, now() - interval '5 months'),
  (pg_temp.g(), 'Parado e conectado', 'jogadores', 'h3', now() - interval '1 year', now() - interval '11 months', null);
insert into public.codigos_conexao (guilda_id, codigo, criado_em) values (pg_temp.g(), 'VELHO1', now() - interval '7 months'), (pg_temp.g(), 'NOVO22', now());
insert into public.tentativas_acesso (chave, erros, atualizado_em) values ('t:velha', 1, now() - interval '7 months'), ('t:nova', 1, now());
insert into public.convites (guilda_id, email, papel, status, expira_em, respondido_em) values
  (pg_temp.g(), 'vencido@exemplo.example', 'tio', 'pendente', now() - interval '7 months', null),
  (pg_temp.g(), 'aceito@exemplo.example', 'tio', 'aceito', now() - interval '7 months', now() - interval '7 months'),
  (pg_temp.g(), 'aberto@exemplo.example', 'tio', 'pendente', now() + interval '7 days', null);
insert into auth.audit_log_entries (id, instance_id, payload, created_at) values
  (gen_random_uuid(), '00000000-0000-0000-0000-000000000000', '{"action":"t_velho"}', now() - interval '7 months'),
  (gen_random_uuid(), '00000000-0000-0000-0000-000000000000', '{"action":"t_novo"}', now());

-- ---------------------------------------------------------------------------
-- Rodar
-- ---------------------------------------------------------------------------
select set_config('t.antes', pg_temp.foto()::text, true);
set local role authenticated;
select throws_ok('select public.apagar_dados_vencidos()', '42501', null, 'só a rotina pode rodar');
reset role;
select lives_ok('select public.apagar_dados_vencidos()', 'a rotina roda');
select is(pg_temp.foto(), current_setting('t.antes')::jsonb, 'moedas, estrelas, XP e nível de todos não mudam');

select is((select array_agg(titulo order by length(titulo), titulo) from public.missoes_dia), '{M3,M6,M7,M8,M9,M10,M11,M13}',
  'saem as vencidas; ficam a recente, a esperando, a de uma vez por fazer, a aprovada há pouco, a com ajuda aberta e a dividida');
select is((select count(*)::int from public.missoes where titulo = 'M12'), 0, 'a missão de uma vez já feita sai junto');
select is((select count(*)::int from public.missoes where titulo = 'M1'), 1, 'a que se repete continua cadastrada');
select results_eq($$ select tipo::text, sum(valor)::int from public.lancamentos_moedas where jogador_id = pg_temp.lia() group by tipo order by tipo::text $$,
  $$ values ('missao', 30), ('saldo_anterior', 15), ('troca', -5) $$, 'duas missões menos uma troca viram um saldo anterior de 15');
select is((select sum(xp)::int from public.lancamentos_xp where jogador_id = pg_temp.lia() and ocorrencia_id is null and habilidade = 'cuidado'), 30, 'o XP antigo vira uma soma na habilidade');
select ok((select criado_em < now() - interval '1 year' from public.lancamentos_moedas where jogador_id = pg_temp.lia() and tipo = 'saldo_anterior'), 'com data antiga: não aparece no extrato das 4 semanas');
select is((select array_agg(titulo) from public.pedidos_loja), '{Esperando}', 'o pedido esperando fica');
select is((select array_agg(titulo order by titulo) from public.recompensas), '{Atual,Esperando}', 'a recompensa removida há mais de 12 meses sai');
select is((select array_agg(titulo) from public.sugestoes), '{Ideia esperando}', 'a ideia esperando fica');
select is((select array_agg(texto) from public.novidades), '{nova}', 'novidades de 12 meses');
select ok((select array_agg(titulo) from public.alertas) @> '{aberto}' and not (select array_agg(titulo) from public.alertas) && '{velho,resolvido}', 'o alerta aberto fica');
select is((select count(*)::int from public.lancamentos_estrelas where data = public.hoje_sp() - 400), 1, 'as estrelas ficam');

select is((select array_agg(nome order by nome) from public.aparelhos), '{Fora há 5 meses,Parado e conectado}', 'celular desconectado há 6 meses sai; conectado, nunca');
select is((select array_agg(codigo) from public.codigos_conexao), '{NOVO22}', 'códigos');
select is((select array_agg(chave) from public.tentativas_acesso where chave like 't:%'), '{t:nova}', 'tentativas');
select is((select array_agg(email order by email) from public.convites), '{aberto@exemplo.example,aceito@exemplo.example}', 'convite que ninguém aceitou sai');
select is((select array_agg(payload ->> 'action') from auth.audit_log_entries where payload ->> 'action' like 't\_%'), '{t_novo}', 'registro de entradas');

-- ---------------------------------------------------------------------------
-- Rodar de novo, e de novo quando mais coisa vence
-- ---------------------------------------------------------------------------
create temp table antes as select id from public.lancamentos_moedas union all select id from public.lancamentos_xp union all select id from public.missoes_dia;
select public.apagar_dados_vencidos();
select is((select count(*)::int from antes a where not exists (select 1 from public.lancamentos_moedas x where x.id = a.id)
  and not exists (select 1 from public.lancamentos_xp x where x.id = a.id) and not exists (select 1 from public.missoes_dia x where x.id = a.id)), 0, 'rodar de novo não muda nada');

-- Vence uma troca de 20 depois: o saldo anterior diminui, sem lançamento negativo novo.
insert into public.pedidos_loja (id, guilda_id, jogador_id, recompensa_id, titulo, categoria, preco, status, pedido_em, resolvido_em) values
  (pg_temp.id(93), pg_temp.g(), pg_temp.lia(), pg_temp.mid(91), 'Atual', 'passeio', 15, 'entregue', now() - interval '370 days', now() - interval '369 days');
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id, criado_em)
values (pg_temp.g(), pg_temp.lia(), -15, 'troca', pg_temp.id(93), now() - interval '370 days');
select set_config('t.antes', pg_temp.foto()::text, true);
select public.apagar_dados_vencidos();
select is(pg_temp.foto(), current_setting('t.antes')::jsonb, 'na segunda leva também não muda');
select is((select count(*)::int from public.lancamentos_moedas where jogador_id = pg_temp.lia() and tipo = 'saldo_anterior'), 0, 'soma zero: não sobra lançamento');

-- Quando o Theo termina, a dividida sai para os dois.
update public.missoes_dia set status = 'concluida', feita_em = now() - interval '370 days' where id = pg_temp.id(11);
select public.apagar_dados_vencidos();
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid(10)), 0, 'a dividida sai depois que os dois terminam');

-- Um problema num jogador não atrapalha o outro nem apaga nada pela metade.
select pg_temp.oc(20, pg_temp.lia(), 400, 'concluida');
select pg_temp.oc(21, pg_temp.theo(), 400, 'concluida');
insert into public.pedidos_loja (id, guilda_id, jogador_id, recompensa_id, titulo, categoria, preco, status, pedido_em, resolvido_em) values
  (pg_temp.id(94), pg_temp.g(), pg_temp.lia(), pg_temp.mid(91), 'Atual', 'passeio', 500, 'entregue', now() - interval '370 days', now() - interval '369 days');
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id, criado_em)
values (pg_temp.g(), pg_temp.lia(), -500, 'troca', pg_temp.id(94), now() - interval '370 days');
select lives_ok('select public.apagar_dados_vencidos()', 'saldo impossível não derruba a rotina');
select is((select array_agg(titulo) from public.missoes_dia where id in (pg_temp.id(20), pg_temp.id(21))), '{M20}', 'a Lia fica inteira para a próxima; o Theo segue');

select throws_ok($$ insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo) values (pg_temp.g(), pg_temp.theo(), -1, 'saldo_anterior') $$,
  '23514', null, 'o único lançamento negativo continua sendo a troca');
select is((select schedule from cron.job where jobname = 'apagar-dados-vencidos'), '0 10 * * *', 'todo dia às 7h');

select * from finish();
rollback;
