-- US-W07 · Histórico da guilda: o que cada Guardião fez, por 30 dias.
-- Depende do seed (Guilda Souza: Ana a0..01, Carlos a0..02, Rosa a0..03; Lia c0..01, Theo c0..02).
begin;
select plan(49);

create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.a(n int) returns uuid language sql immutable as $$ select ('a0000000-0000-4000-8000-00000000000' || n)::uuid $$;
create function pg_temp.entra(n int) returns void language sql as $$
  select set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.a(n), 'role', 'authenticated', 'email',
    case n when 1 then 'ana' when 2 then 'carlos' else 'rosa' end || '@souza.example')::text, true) $$;
create function pg_temp.lia_joga() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true) $$;
-- A última ação, como a tela mostra.
create function pg_temp.ultima() returns text language sql as $$
  select (h #>> '{acoes,0,quem}') || ' ' || (h #>> '{acoes,0,texto}') from public.historico_da_guilda(pg_temp.g()) h $$;
create function pg_temp.total() returns int language sql as $$ select (public.historico_da_guilda(pg_temp.g()) ->> 'total')::int $$;

delete from public.historico_guilda;
delete from public.missoes where guilda_id = pg_temp.g();
delete from public.combinados;
delete from public.sugestoes;
delete from public.recompensas;
delete from public.convites;
delete from public.preferencias_jogador;
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', pg_temp.g(), 'Teste', 'jogadores', 't1');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001', pg_temp.g(), pg_temp.lia(), now() + interval '1 hour');
insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
  ('a9000000-0000-4000-8000-000000000001', 'bia@exemplo.example', '{"nome":"Bia Reis"}', now());
select is((select count(*)::int from public.historico_guilda), 0, 'sem Guardião logado, nada entra no histórico');

set local role authenticated;
select pg_temp.entra(1);
select throws_ok('select * from public.historico_guilda', '42501', null, 'a tabela não é lida direto');
select is(public.historico_da_guilda(pg_temp.g()), '{"total":0,"acoes":[]}'::jsonb, 'guilda sem ação: vazio');

-- ---------------------------------------------------------------------------
-- Missões
-- ---------------------------------------------------------------------------
select set_config('t.m', public.salvar_missao(p_guilda_id => pg_temp.g(), p_titulo => 'Regar', p_icone => 'plant',
  p_jogadores => array[pg_temp.lia(), pg_temp.theo()], p_periodo => 'manha', p_repeticao => 'todo_dia', p_confirmacao => 'guardiao',
  p_habilidade => 'cuidado', p_dificuldade => 'media', p_moedas => 10)::text, true);
select is(pg_temp.ultima(), 'Ana criou a missão “Regar” para Lia e Theo', 'criar missão');
select is(pg_temp.total(), 1, 'uma ação só, mesmo gerando várias ocorrências');
select set_config('t.o', (select id::text from public.missoes_dia where missao_id = current_setting('t.m')::uuid
  and jogador_id = pg_temp.lia() and data = public.hoje_sp()), true);
select pg_temp.lia_joga();
select public.concluir_missao(current_setting('t.o')::uuid);
select throws_ok(format('select public.historico_da_guilda(%L)', pg_temp.g()), 'P0001', 'sem_permissao', 'o jogador não lê');
select pg_temp.entra(2);
select is(pg_temp.total(), 1, 'o que o jogador faz não entra');
select public.devolver_missao(current_setting('t.o')::uuid, 'Falta a varanda');
select is(pg_temp.ultima(), 'Carlos pediu para Lia revisar “Regar”', 'devolver');
select pg_temp.lia_joga();
select public.concluir_missao(current_setting('t.o')::uuid);
select pg_temp.entra(3);
select public.aprovar_missao(current_setting('t.o')::uuid);
select is(pg_temp.ultima(), 'Rosa aprovou “Regar” de Lia', 'aprovar');
select public.aprovar_missao(current_setting('t.o')::uuid);
select is(pg_temp.total(), 3, 'aprovar de novo não repete');
select set_config('t.i', public.salvar_missao(p_guilda_id => pg_temp.g(), p_titulo => 'Regar mais', p_icone => 'plant',
  p_jogadores => array[pg_temp.lia()], p_periodo => 'manha', p_repeticao => 'todo_dia', p_confirmacao => 'guardiao',
  p_habilidade => 'cuidado', p_dificuldade => 'media', p_moedas => 10, p_missao_id => current_setting('t.m')::uuid)::text, true);
select is(pg_temp.ultima(), 'Rosa mudou a missão “Regar mais” de Lia', 'mudar missão');
select public.remover_missao(current_setting('t.m')::uuid);
select is(pg_temp.ultima(), 'Rosa removeu a missão “Regar mais” de Lia', 'remover missão');

-- ---------------------------------------------------------------------------
-- Loja, ideias e combinados
-- ---------------------------------------------------------------------------
select pg_temp.entra(1);
select set_config('t.r', public.salvar_recompensa(pg_temp.g(), pg_temp.lia(), 'Cinema', 'passeio', 5)::text, true);
select is(pg_temp.ultima(), 'Ana criou a recompensa “Cinema” para Lia', 'criar recompensa');
select public.pausar_recompensa(current_setting('t.r')::uuid);
select is(pg_temp.ultima(), 'Ana pausou a recompensa “Cinema” de Lia', 'pausar recompensa');
select public.pausar_recompensa(current_setting('t.r')::uuid, false);
select is(pg_temp.ultima(), 'Ana voltou a recompensa “Cinema” para a loja de Lia', 'retomar recompensa');
select pg_temp.lia_joga();
select public.trocar_recompensa(current_setting('t.r')::uuid, 5);
select pg_temp.entra(1);
select public.entregar_pedido((select id from public.pedidos_loja where recompensa_id = current_setting('t.r')::uuid));
select is(pg_temp.ultima(), 'Ana entregou “Cinema” para Lia', 'entregar pedido');
select public.remover_recompensa(current_setting('t.r')::uuid);
select is(pg_temp.ultima(), 'Ana removeu a recompensa “Cinema” de Lia', 'remover recompensa');
select pg_temp.lia_joga();
select public.sugerir_missao('Pintar', 'cuidado', 'hoje');
select pg_temp.entra(1);
select public.deixar_para_depois((select id from public.sugestoes where titulo = 'Pintar'));
select is(pg_temp.ultima(), 'Ana deixou para outra vez a ideia “Pintar” de Lia', 'ideia');

select set_config('t.n', pg_temp.total()::text, true);
select set_config('t.c', public.salvar_rascunho(pg_temp.g(), pg_temp.theo(), 'Louça')::text, true);
select is(pg_temp.total()::text, current_setting('t.n'), 'rascunho não entra');
select set_config('t.i', public.salvar_combinado(pg_temp.g(), pg_temp.theo(), 'Louça', 'Conversar', array['relacionado','respeitoso','razoavel','util'],
  true, current_setting('t.c')::uuid)::text, true);
select is(pg_temp.ultima(), 'Ana criou o combinado “Louça” com Theo', 'rascunho que passa a valer');
select public.pausar_combinado(current_setting('t.c')::uuid);
select is(pg_temp.ultima(), 'Ana pausou o combinado “Louça” de Theo', 'pausar combinado');
select public.pausar_combinado(current_setting('t.c')::uuid, false);
select is(pg_temp.ultima(), 'Ana retomou o combinado “Louça” de Theo', 'retomar combinado');
select public.encerrar_combinado(current_setting('t.c')::uuid);
select is(pg_temp.ultima(), 'Ana encerrou o combinado “Louça” de Theo', 'encerrar combinado');

-- ---------------------------------------------------------------------------
-- Jogadores, aparelhos e Guardiões
-- ---------------------------------------------------------------------------
insert into public.preferencias_jogador (jogador_id, tamanho_letra) values (pg_temp.lia(), 'grande');
select is(pg_temp.ultima(), 'Ana mudou a acessibilidade de Lia', 'acessibilidade');
select set_config('t.n', pg_temp.total()::text, true);
update public.preferencias_jogador set tamanho_letra = 'maior' where jogador_id = pg_temp.lia();
update public.preferencias_jogador set alto_contraste = true where jogador_id = pg_temp.lia();
select is(pg_temp.total()::text, current_setting('t.n'), 'várias mudanças seguidas contam uma vez');
select pg_temp.entra(2);
update public.preferencias_jogador set alto_contraste = false where jogador_id = pg_temp.lia();
select is(pg_temp.ultima(), 'Carlos mudou a acessibilidade de Lia', 'de outro Guardião, conta');
select public.definir_segredo_jogador(pg_temp.theo(), '4321');
select is(pg_temp.ultima(), 'Carlos mudou as figuras ou o PIN de Theo', 'PIN do jogador, sem mostrar qual');
update public.jogadores set nome = 'Teo' where id = pg_temp.theo();
select is(pg_temp.ultima(), 'Carlos mudou os dados de Teo', 'dados do jogador');
update public.guildas set nome = 'Guilda S' where id = pg_temp.g();
select is(pg_temp.ultima(), 'Carlos mudou o nome da guilda para “Guilda S”', 'nome da guilda');

select set_config('t.cod', (select codigo from public.gerar_codigo_conexao(pg_temp.g())), true);
reset role;
select set_config('request.jwt.claims', '', true);
select set_config('t.ap', (select aparelho_id::text from public.conectar_aparelho(current_setting('t.cod'), 'Celular de Lia')), true);
set local role authenticated;
select pg_temp.entra(1);
select is(pg_temp.ultima(), 'Carlos conectou “Celular de Lia”', 'conectar: o autor é quem gerou o QR');
select public.desconectar_aparelho(current_setting('t.ap')::uuid);
select is(pg_temp.ultima(), 'Ana desconectou “Celular de Lia”', 'desconectar');

reset role;
update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) where id = pg_temp.a(1);
set local role authenticated;
select set_config('t.cv', (select convite_id::text from public.convidar_guardiao(pg_temp.g(), 'bia@exemplo.example', 'tia')), true);
select is(pg_temp.ultima(), 'Ana convidou bia@exemplo.example', 'convidar');
select set_config('t.tk', (select token::text from public.reenviar_convite(current_setting('t.cv')::uuid)), true);
select is(pg_temp.ultima(), 'Ana reenviou o convite de bia@exemplo.example', 'reenviar convite');
select set_config('request.jwt.claims', '{"sub":"a9000000-0000-4000-8000-000000000001","role":"authenticated","email":"bia@exemplo.example"}', true);
select throws_ok(format('select public.historico_da_guilda(%L)', pg_temp.g()), 'P0001', 'sem_permissao', 'quem ainda não é da guilda não lê');
select public.aceitar_convite(p_token => current_setting('t.tk')::uuid);
select is(pg_temp.ultima(), 'Bia entrou na guilda', 'aceitar convite');
select pg_temp.entra(1);
select public.remover_guardiao(pg_temp.g(), 'a9000000-0000-4000-8000-000000000001');
select is(pg_temp.ultima(), 'Ana removeu Bia da guilda', 'remover Guardião');

-- ---------------------------------------------------------------------------
-- 5 por vez, filtro, Ex-Guardião e exclusões
-- ---------------------------------------------------------------------------
select is(jsonb_array_length(public.historico_da_guilda(pg_temp.g()) -> 'acoes'), 5, 'mostra 5');
select is(jsonb_array_length(public.historico_da_guilda(pg_temp.g(), null, 10) -> 'acoes'), 10, 'Ver mais');
select ok(pg_temp.total() > 10, 'o total conta todas');
select is((select array_agg(distinct x ->> 'quem') from jsonb_array_elements(public.historico_da_guilda(pg_temp.g(), pg_temp.a(3), 100) -> 'acoes') x),
  '{Rosa}', 'filtro por Guardião');
select pg_temp.entra(3);
select public.sair_da_guilda(pg_temp.g());
select pg_temp.entra(1);
select is(pg_temp.ultima(), 'Ex-Guardião saiu da guilda', 'quem saiu vira Ex-Guardião');
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text !~ 'Rosa|a0000000-0000-4000-8000-000000000003', 'em tudo o que fez, sem nome nem id');

select set_config('t.n', pg_temp.total()::text, true);
select public.excluir_jogador(pg_temp.lia());
select is(pg_temp.ultima(), 'Ana excluiu um jogador e os dados dele', 'excluir jogador, sem o nome');
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text !~ 'para Lia|de Lia"', 'o que era dele sai do histórico');
reset role;
delete from auth.users where id = 'a9000000-0000-4000-8000-000000000001';
set local role authenticated;
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text !~ 'Bia', 'conta excluída: o nome dela também sai');

reset role;
select is((select count(*)::int from jsonb_array_elements(
  (select h -> 'acoes' from (select set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.a(1), 'role', 'authenticated')::text, true)) s,
          lateral (select public.historico_da_guilda(pg_temp.g(), null, 100) h) q)) x where x ->> 'texto' is null), 0, 'nenhuma ação sem texto');
update public.historico_guilda set criado_em = now() - interval '31 days' where acao = 'criou_missao' or acao = 'mudou_nome_da_guilda';
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text !~ 'mudou_nome_da_guilda', 'com mais de 30 dias não aparece');
select public.apagar_dados_vencidos();
select is((select count(*)::int from public.historico_guilda where criado_em < now() - interval '30 days'), 0, 'e a rotina apaga');

-- Toda ação que os gatilhos registram tem um texto.
select is((select array_agg(distinct m[1]) from pg_proc p, regexp_matches(p.prosrc, '''([a-z]+_?[a-z_]*)''', 'g') m
            where p.proname = '_registrar_acao' and p.pronamespace = 'public'::regnamespace
              and m[1] ~ '^(criou|mudou|removeu|aprovou|devolveu|pausou|retomou|entregou|recusou|guardou|encerrou|conversou|cuidou|adicionou|excluiu|convidou|reenviou|cancelou|conectou|desconectou|entrou|saiu)(_|$)'
              and public._texto_da_acao(m[1], 't', 'j', 'x') is null), null, 'toda ação registrada tem texto');

select * from finish();
rollback;
