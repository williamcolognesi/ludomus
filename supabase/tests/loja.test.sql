-- US-B05 · Loja: trocar desconta uma vez só, as moedas voltam no recusado e no cancelado, e o limite.
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(82);

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
-- Um Guardião de outra guilda.
insert into auth.users (id, email) values ('a9000000-0000-4000-8000-000000000001', 'fora@exemplo.example');
insert into public.guildas (id, nome) values ('b9000000-0000-4000-8000-000000000001', 'Outra');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('b9000000-0000-4000-8000-000000000001', 'a9000000-0000-4000-8000-000000000001', 'mae');

create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'    then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'carlos' then '{"sub":"a0000000-0000-4000-8000-000000000002","role":"authenticated"}'
    when 'fora'   then '{"sub":"a9000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia'    then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}'
    when 'theo'   then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}'
    else '{"role":"authenticated"}' end, true) $$;
create function pg_temp.guilda() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
delete from public.recompensas;
delete from public.missoes where guilda_id = pg_temp.guilda();

-- n moedas para a Lia, vindas de uma missão aprovada.
create function pg_temp.credita(n int, p_quando timestamptz default now()) returns void language plpgsql as $$
declare v_m uuid; v_o uuid;
begin
  insert into public.missoes (guilda_id, titulo, icone, periodo, repeticao)
  values (pg_temp.guilda(), 'Missão ' || n, 'bed', 'manha', 'todo_dia') returning id into v_m;
  insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas)
  values (pg_temp.guilda(), v_m, pg_temp.lia(), public.hoje_sp(), 'Missão ' || n, 'bed', 'cuidado', 'manha', 'guardiao', 10, n) returning id into v_o;
  insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id, criado_em)
  values (pg_temp.guilda(), pg_temp.lia(), n, 'missao', v_o, p_quando);
end $$;
create function pg_temp.saldo() returns int language sql as $$ select public.saldo_moedas(pg_temp.lia()) $$;
create function pg_temp.r(p text) returns uuid language sql as $$ select id from public.recompensas where titulo = p $$;
-- O pedido mais novo daquela recompensa (na mesma transação now() não anda, então o que espera vem primeiro).
create function pg_temp.p(p text) returns uuid language sql as $$
  select id from public.pedidos_loja where titulo = p order by status limit 1 $$;
create function pg_temp.situacao(p text) returns text language sql as $$
  select x ->> 'situacao' from jsonb_array_elements(public.loja() -> 'recompensas') x where x ->> 'titulo' = p $$;

-- Cadastro
select pg_temp.entra('ana');
select lives_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), '  Sorvete   no parque ', 'comida', 120, 'semana')$$, 'Guardião cadastra');
select is((select titulo from public.recompensas), 'Sorvete no parque', 'nome sem espaço sobrando');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), ' ', 'comida', 120)$$, 'titulo_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), repeat('a', 61), 'comida', 120)$$, 'titulo_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', 'comida', 0)$$, 'preco_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', 'comida', 10001)$$, 'preco_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', null, 10)$$, 'categoria_invalida');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', 'comida', 10, null)$$, 'limite_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), gen_random_uuid(), 'X', 'comida', 10)$$, 'jogador_invalido');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.theo(), 'X', 'comida', 10, 'semana', pg_temp.r('Sorvete no parque'))$$,
  'P0001', 'jogador_invalido', 'recompensa não muda de jogador');
select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'Desenho', 'diversao', 60);
select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'Cinema', 'passeio', 100, 'mes');
select public.salvar_recompensa(pg_temp.guilda(), pg_temp.theo(), 'Videogame', 'tela', 10);
select pg_temp.entra('fora');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', 'comida', 10)$$, 'sem_permissao');
select throws_ok($$select public.pausar_recompensa(pg_temp.r('Desenho'))$$, 'recompensa_nao_encontrada');
select throws_ok($$select public.remover_recompensa(pg_temp.r('Desenho'))$$, 'recompensa_nao_encontrada');
select pg_temp.entra('lia');
select throws_ok($$select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'X', 'comida', 1)$$, 'P0001', 'nao_autenticado', 'jogador não cadastra');

-- Trocar
select pg_temp.credita(100);
select is(pg_temp.situacao('Sorvete no parque'), 'sem_saldo', 'sem saldo');
select is((select x ->> 'faltam' from jsonb_array_elements(public.loja() -> 'recompensas') x where x ->> 'titulo' = 'Sorvete no parque'), '20', 'diz quanto falta');
select throws_ok($$select public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120)$$, 'sem_saldo');
select is(pg_temp.saldo(), 100, 'tentar sem saldo não tira nada');
select is(jsonb_array_length(public.loja() -> 'recompensas'), 3, 'a Lia só vê as dela');
select throws_ok($$select public.trocar_recompensa(pg_temp.r('Videogame'), 10)$$, 'P0001', 'recompensa_nao_encontrada', 'não troca a do Theo');
select throws_ok($$select public.trocar_recompensa(pg_temp.r('Desenho'), 50)$$, 'preco_mudou');
select pg_temp.credita(200);
select lives_ok($$select public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120)$$, 'troca');
select is(pg_temp.saldo(), 180, 'desconta 120');
select is(public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120), pg_temp.p('Sorvete no parque'), 'toque duplo: o mesmo pedido');
select is(pg_temp.saldo(), 180, 'toque duplo não desconta de novo');
select is(pg_temp.situacao('Sorvete no parque'), 'esperando', 'a recompensa mostra que espera');
select is(public.loja() -> 'pedidos' -> 0 ->> 'status', 'aguardando', 'aparece em Seus pedidos');

-- Cancelar
select pg_temp.entra('theo');
select throws_ok($$select public.cancelar_pedido(pg_temp.p('Sorvete no parque'))$$, 'P0001', 'pedido_nao_encontrado', 'o Theo não cancela o da Lia');
select pg_temp.entra('lia');
select lives_ok($$select public.cancelar_pedido(pg_temp.p('Sorvete no parque'))$$, 'cancela');
select is(pg_temp.saldo(), 300, 'as moedas voltam na hora');
select lives_ok($$select public.cancelar_pedido(pg_temp.p('Sorvete no parque'))$$, 'cancelar de novo não dá erro');
select is(pg_temp.saldo(), 300, 'nem devolve duas vezes');
select is(pg_temp.situacao('Sorvete no parque'), 'disponivel', 'cancelado não conta no limite');
select is(jsonb_array_length(public.loja() -> 'pedidos'), 0, 'cancelado sai de Seus pedidos');

-- Recusar
select public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120);
select pg_temp.entra('fora');
select throws_ok($$select public.recusar_pedido(pg_temp.p('Sorvete no parque'), 'Não')$$, 'pedido_nao_encontrado');
select throws_ok($$select public.entregar_pedido(pg_temp.p('Sorvete no parque'))$$, 'pedido_nao_encontrado');
select pg_temp.entra('ana');
select throws_ok($$select public.recusar_pedido(pg_temp.p('Sorvete no parque'), '  ')$$, 'recado_obrigatorio');
select throws_ok($$select public.recusar_pedido(pg_temp.p('Sorvete no parque'), repeat('a', 281))$$, 'recado_invalido');
select is((select ja_estava_resolvido from public.recusar_pedido(pg_temp.p('Sorvete no parque'), 'Vai chover')), false, 'Ana recusa');
select is(pg_temp.saldo(), 300, 'as moedas voltam');
select is((select texto from public.novidades where tipo = 'pedido_recusado'), 'Pedido recusado: Sorvete no parque. 120 moedas voltaram para você.', 'a Lia é avisada');
select pg_temp.entra('lia');
select is(public.loja() -> 'pedidos' -> 0 ->> 'recado', 'Vai chover', 'o recado aparece hoje na loja');
select is(public.loja() -> 'pedidos' -> 0 ->> 'de', 'Mãe Ana', 'com quem respondeu');
select throws_ok($$select public.cancelar_pedido((select id from public.pedidos_loja where status = 'recusado'))$$, 'pedido_resolvido');

-- Entregar e limite por semana
select public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120);
select pg_temp.entra('ana');
select is((select status::text from public.entregar_pedido(pg_temp.p('Sorvete no parque'))), 'entregue', 'Ana entrega');
select pg_temp.entra('carlos');
select results_eq($$select status::text, resolvido_por, ja_estava_resolvido from public.recusar_pedido((select id from public.pedidos_loja where status = 'entregue'), 'Não')$$,
  $$values ('entregue', 'a0000000-0000-4000-8000-000000000001'::uuid, true)$$, 'Carlos recusar depois não muda nada');
select is(pg_temp.saldo(), 180, 'nem devolve moedas');
select is((select count(*)::int from public.novidades where tipo = 'pedido_entregue'), 1, 'um aviso só');
select pg_temp.entra('lia');
select is(pg_temp.situacao('Sorvete no parque'), 'limite', 'uma por semana');
select throws_ok($$select public.trocar_recompensa(pg_temp.r('Sorvete no parque'), 120)$$, 'limite_atingido');
update public.pedidos_loja set pedido_em = public.inicio_semana(public.hoje_sp())::timestamp at time zone 'America/Sao_Paulo' - interval '1 minute' where status = 'entregue';
select is(pg_temp.situacao('Sorvete no parque'), 'disponivel', 'na segunda volta');
update public.pedidos_loja set resolvido_em = now() - interval '1 day' where status in ('entregue', 'recusado');
select is(jsonb_array_length(public.loja() -> 'pedidos'), 0, 'resolvidos saem no dia seguinte');

-- Limite por mês e sem limite
select public.trocar_recompensa(pg_temp.r('Cinema'), 100);
select pg_temp.entra('ana'); select public.entregar_pedido(pg_temp.p('Cinema'));
select pg_temp.entra('lia');
select pg_temp.credita(500);
update public.pedidos_loja set pedido_em = date_trunc('month', public.hoje_sp()::timestamp) at time zone 'America/Sao_Paulo' where titulo = 'Cinema';
select is(pg_temp.situacao('Cinema'), 'limite', 'uma por mês');
update public.pedidos_loja set pedido_em = pedido_em - interval '1 minute' where titulo = 'Cinema';
select is(pg_temp.situacao('Cinema'), 'disponivel', 'no mês seguinte volta');
select public.trocar_recompensa(pg_temp.r('Desenho'), 60);
select pg_temp.entra('ana'); select public.entregar_pedido(pg_temp.p('Desenho'));
select pg_temp.entra('lia');
select is(pg_temp.situacao('Desenho'), 'disponivel', 'sem limite: pode de novo');
select is(pg_temp.saldo(), 520, 'saldo confere');

-- Pausar, editar e remover não mexem em pedido feito
select public.trocar_recompensa(pg_temp.r('Desenho'), 60);
select pg_temp.entra('ana');
select public.salvar_recompensa(pg_temp.guilda(), pg_temp.lia(), 'Desenho', 'diversao', 90, 'sem_limite', pg_temp.r('Desenho'));
select public.pausar_recompensa(pg_temp.r('Desenho'));
select pg_temp.entra('lia');
select is(pg_temp.situacao('Desenho'), null, 'pausada sai da loja');
select public.cancelar_pedido(pg_temp.p('Desenho'));
select is(pg_temp.saldo(), 520, 'devolve o preço da hora da troca, não o novo');
select throws_ok($$select public.trocar_recompensa(pg_temp.r('Desenho'), 90)$$, 'recompensa_indisponivel');
select pg_temp.entra('ana'); select public.pausar_recompensa(pg_temp.r('Desenho'), false);
select pg_temp.entra('lia');
select is(pg_temp.situacao('Desenho'), 'disponivel', 'retomada volta');
select public.trocar_recompensa(pg_temp.r('Desenho'), 90);
select pg_temp.entra('ana'); select public.remover_recompensa(pg_temp.r('Desenho'));
select throws_ok($$select public.remover_recompensa(pg_temp.r('Desenho'))$$, 'recompensa_nao_encontrada');
select is((select status::text from public.entregar_pedido(pg_temp.p('Desenho'))), 'entregue', 'pedido de recompensa removida ainda vale');

-- Extrato
select pg_temp.entra('lia');
select is((public.meu_extrato() ->> 'ganhou')::int, 800, 'ganhou: só missões');
select is((public.meu_extrato() ->> 'trocou')::int, 370, 'trocou: sem os pedidos que voltaram');
select is((public.meu_extrato() ->> 'saldo')::int, pg_temp.saldo(), 'saldo é o total');
select is((select x ->> 'recado' from jsonb_array_elements(public.meu_extrato() -> 'lancamentos') x where x ->> 'tipo' = 'troca_devolvida' and x ->> 'pedido' = 'recusado'), 'Vai chover', 'a devolução traz o recado');
select pg_temp.credita(7, public.inicio_semana(public.hoje_sp())::timestamp at time zone 'America/Sao_Paulo' - interval '1 minute');
select is((public.meu_extrato(1) ->> 'ganhou')::int, 7, 'domingo 23h59 é da semana passada');
select is((public.meu_extrato() ->> 'ganhou')::int, 800, 'e não desta');
select throws_ok($$select public.meu_extrato(4)$$, 'semana_invalida');
select is((select min(s) from (select sum(valor) over (order by criado_em, valor desc) s from public.lancamentos_moedas where jogador_id = pg_temp.lia()) x) >= 0, true, 'nunca negativo');

-- Só a troca tira moedas, e uma vez por pedido
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo) values (pg_temp.guilda(), pg_temp.lia(), -5, 'missao')$$, '23514', null, 'missão nunca é negativa');
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo) values (pg_temp.guilda(), pg_temp.lia(), -5, 'troca')$$, '23514', null, 'troca precisa de pedido');
select throws_ok($$insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id) select guilda_id, jogador_id, -preco, 'troca', id from public.pedidos_loja limit 1$$, '23505', null, 'um desconto por pedido');

-- Média por dia: 7 missões da semana somando 800 + 7 moedas
select pg_temp.entra('ana');
select is(public.moedas_por_dia(pg_temp.lia()), round(807 / 7.0)::int, 'média planejada por dia');

-- RLS
set local role authenticated;
select is((select count(*)::int from public.recompensas), 4, 'Ana vê a loja da guilda');
select throws_ok($$insert into public.pedidos_loja (guilda_id, jogador_id, recompensa_id, titulo, categoria, preco) select guilda_id, jogador_id, id, 'x', 'comida', 1 from public.recompensas limit 1$$, '42501', null, 'ninguém grava direto');
select pg_temp.entra('fora');
select is((select count(*)::int from public.recompensas) + (select count(*)::int from public.pedidos_loja), 0, 'outra guilda não vê nada');
select is(public.moedas_por_dia(pg_temp.lia()), 0, 'nem a média');
select pg_temp.entra('theo');
select is((select count(*)::int from public.pedidos_loja), 0, 'o Theo não vê os pedidos da Lia');
select pg_temp.entra('ninguem');
select is(public.loja(), null, 'sessão acabada: nulo');
select is(public.meu_extrato(), null, 'extrato também');
select throws_ok($$select public.trocar_recompensa(gen_random_uuid(), 1)$$, 'nao_e_jogador');
reset role;

select * from finish();
rollback;
