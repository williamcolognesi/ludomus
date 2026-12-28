-- US-B08 · Alertas do Guardião e pedido de ajuda: quem vê, os três grupos, a resposta que chega ao jogador e o recado de voz.
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(96);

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

delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';
delete from public.combinados;
delete from public.alertas;
delete from public.novidades;
select set_config('ludomus.limpeza_pedida', '', true);
delete from net.http_request_queue;

create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.id(n int) returns uuid language sql immutable as $$ select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.mid(n int) returns uuid language sql immutable as $$ select ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.voz(n int, p_letra text default 'a') returns text language sql immutable as $$
  select pg_temp.g() || '/ajuda/' || pg_temp.id(n) || '/' || repeat(p_letra, 32) || '.m4a' $$;
create function pg_temp.oc(n int, p_quem int, p_dia int default 0, p_status public.status_ocorrencia default 'pendente') returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, etapas)
  values (pg_temp.mid(n), pg_temp.g(), 'M' || n, 'bed', 'manha', 'todo_dia', '{Estique o lençol,Arrume o travesseiro}');
  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  values (pg_temp.mid(n), ('c0000000-0000-4000-8000-00000000000' || p_quem)::uuid, pg_temp.g());
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, status)
  values (pg_temp.id(n), pg_temp.g(), pg_temp.mid(n), ('c0000000-0000-4000-8000-00000000000' || p_quem)::uuid,
          public.hoje_sp() + p_dia, 'M' || n, 'bed', 'cuidado', 'manha', 'na_hora', 15, 10, p_status) $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'    then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'carlos' then '{"sub":"a0000000-0000-4000-8000-000000000002","role":"authenticated"}'
    when 'fora'   then '{"sub":"a9000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia'    then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}'
    when 'theo'   then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}' end, true) $$;
create function pg_temp.pedido(n int) returns uuid language sql security definer as $$
  select id from public.pedidos_ajuda where ocorrencia_id = pg_temp.id(n) order by criado_em desc, respondido_em nulls first limit 1 $$;
create function pg_temp.grupo(p text) returns jsonb language sql as $$ select public.alertas_da_guilda(pg_temp.g()) -> p $$;
create function pg_temp.titulos(p text) returns text language sql as $$
  select string_agg(x ->> 'titulo', ' | ' order by x ->> 'titulo') from jsonb_array_elements(pg_temp.grupo(p)) x $$;
create function pg_temp.ajuda(n int) returns jsonb language sql as $$
  select x -> 'ajuda' from jsonb_array_elements(public.meu_dia() -> 'missoes') x where (x ->> 'id')::uuid = pg_temp.id(n) $$;
create function pg_temp.envia(p_nome text, p_bytes int default 1000) returns void language sql as $$
  insert into storage.objects (bucket_id, name, metadata) values ('provas', p_nome, jsonb_build_object('size', p_bytes)) $$;
create function pg_temp.lixo() returns int language sql security definer as $$
  select count(*)::int from public.provas_para_apagar(1000) x where x like pg_temp.g() || '/ajuda/%' $$;

select pg_temp.oc(1, 1), pg_temp.oc(2, 2), pg_temp.oc(3, 1, 1), pg_temp.oc(4, 1, 0, 'aguardando'), pg_temp.oc(5, 1, -1), pg_temp.oc(6, 1);

-- ---------------------------------------------------------------------------
-- Pedir
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entra('ana');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(1), 'outra') $$, 'P0001', 'nao_e_jogador', 'Guardião não pede ajuda');
select pg_temp.entra('lia');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(2), 'outra') $$, 'P0001', 'ocorrencia_nao_encontrada', 'missão do Theo, não');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(3), 'outra') $$, 'P0001', 'missao_futura', 'missão de amanhã, não');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(4), 'outra') $$, 'P0001', 'missao_nao_pendente', 'já enviada, não');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(5), 'outra') $$, 'P0001', 'missao_encerrada', 'de ontem, não');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(1), null) $$, 'P0001', 'motivo_invalido', 'precisa de um motivo');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(1), 'travei') $$, 'P0001', 'motivo_invalido', 'motivo de 11+ não vale para a Lia');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(1), 'outra', 1, pg_temp.voz(1)) $$, 'P0001', 'recado_nao_encontrado', 'recado que não chegou');
select is(pg_temp.ajuda(1), 'null'::jsonb, 'antes, a missão não tem ajuda');

select lives_ok($$ select public.pedir_ajuda(pg_temp.id(1), 'nao_sei_fazer', 2) $$, 'a Lia pede ajuda na etapa 2');
select is(pg_temp.ajuda(1), '{"de": null, "etapa": 2, "resposta": null, "esperando": true}'::jsonb, 'Meu dia: esperando ajuda, etapa 2');
select is((select status::text from public.missoes_dia where id = pg_temp.id(1)), 'pendente', 'a missão não muda');
select is((select count(*)::int from public.lancamentos_xp where ocorrencia_id = pg_temp.id(1)), 0, 'nem os pontos');
select is(public.pedir_ajuda(pg_temp.id(1), 'muito_dificil', 1), pg_temp.pedido(1), 'pedir de novo atualiza o mesmo pedido');
select is((select count(*)::int from public.pedidos_ajuda where ocorrencia_id = pg_temp.id(1)), 1, 'e não cria outro');
select is((select count(*)::int from public.alertas), 0, 'o jogador não lê os alertas');
select throws_ok($$ select public.alertas_da_guilda(pg_temp.g()) $$, 'P0001', 'sem_permissao', 'nem pela função');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(1), 'Oi') $$, 'P0001', 'nao_autenticado', 'nem responde a si mesma');
select throws_ok($$ insert into public.alertas (guilda_id, categoria, titulo) values (pg_temp.g(), 'guilda', 'x') $$, '42501', null, 'ninguém cria alerta direto');
select throws_ok($$ insert into public.pedidos_ajuda (guilda_id, jogador_id, ocorrencia_id, motivo) select guilda_id, jogador_id, id, 'outra' from public.missoes_dia where id = pg_temp.id(6) $$,
  '42501', null, 'nem pedido direto');
select throws_ok($$ select public._resolver_alerta('ajuda', pg_temp.pedido(1)) $$, '42501', null, 'nem chama a função interna');

select pg_temp.entra('theo');
select is((select count(*)::int from public.pedidos_ajuda), 0, 'o Theo não vê o pedido da Lia');
select throws_ok($$ select public.pedir_ajuda(pg_temp.id(2), 'nao_acho') $$, 'P0001', 'motivo_invalido', 'motivo de até 10 não vale para o Theo');
select lives_ok($$ select public.pedir_ajuda(pg_temp.id(2), 'travei', 9) $$, 'etapa que não existe não impede o pedido');
select is(pg_temp.ajuda(2) ->> 'etapa', null, 'vai sem etapa');

-- ---------------------------------------------------------------------------
-- Ver e responder
-- ---------------------------------------------------------------------------
select pg_temp.entra('fora');
select is((select count(*)::int from public.alertas), 0, 'outra guilda não vê os alertas');
select is((select count(*)::int from public.pedidos_ajuda), 0, 'nem os pedidos');
select throws_ok($$ select public.alertas_da_guilda(pg_temp.g()) $$, 'P0001', 'sem_permissao', 'nem pela função');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(1), 'Oi') $$, 'P0001', 'ajuda_nao_encontrada', 'nem responde');
select is(public.marcar_alertas_lidos(array(select id from public.alertas)), 0, 'nem marca como lido');

select pg_temp.entra('ana');
select is(pg_temp.titulos('precisa'), 'Lia pediu ajuda em M1 | Theo pediu ajuda em M2', 'a Ana vê os 2 pedidos em Precisa de você');
select is((select texto from public.alertas where titulo like 'Lia%'), 'Etapa 1, “Estique o lençol”: “Está muito difícil”.', 'com a etapa e o motivo atuais');
select is((select texto from public.alertas where titulo like 'Theo%'), '“Travei num exercício”.', 'sem etapa, só o motivo');
select is((select bool_and((x ->> 'novo')::boolean) from jsonb_array_elements(pg_temp.grupo('precisa')) x), true, 'novos');
select is(public.marcar_alertas_lidos(array(select id from public.alertas)), 2, 'marcar tudo como lido');
select is(public.marcar_alertas_lidos(array(select id from public.alertas)), 0, 'de novo não muda nada');
select is(pg_temp.titulos('precisa'), 'Lia pediu ajuda em M1 | Theo pediu ajuda em M2', 'ler não tira de Precisa de você');
select is((select bool_or((x ->> 'novo')::boolean) from jsonb_array_elements(pg_temp.grupo('precisa')) x), false, 'só tira o "Novo"');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(1), '  ') $$, 'P0001', 'resposta_invalida', 'resposta vazia, não');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(1), repeat('a', 281)) $$, 'P0001', 'resposta_invalida', 'nem com mais de 280 letras');

select pg_temp.entra('carlos');
select is((select bool_and((x ->> 'novo')::boolean) from jsonb_array_elements(pg_temp.grupo('precisa')) x), true, 'para o Carlos continua novo');
select lives_ok($$ select public.responder_ajuda(pg_temp.pedido(1), ' Já vou aí! ') $$, 'o Carlos responde');

select pg_temp.entra('ana');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(1), 'Eu vou') $$, 'P0001', 'ajuda_respondida', 'a segunda resposta não vale');
select is(pg_temp.titulos('precisa'), 'Theo pediu ajuda em M2', 'some de Precisa de você para a Ana também');
select is((select (x ->> 'resolvido_por') || ': ' || (x -> 'ajuda' ->> 'resposta') from jsonb_array_elements(pg_temp.grupo('anteriores')) x),
  'Pai Carlos: Já vou aí!', 'e vai para Anteriores com quem respondeu');

select pg_temp.entra('lia');
select is(pg_temp.ajuda(1), '{"de": "Pai Carlos", "etapa": 1, "resposta": "Já vou aí!", "esperando": false}'::jsonb, 'a Lia vê a resposta no Meu dia');
select is((select texto from public.minhas_novidades() where tipo = 'ajuda_respondida'), 'Pai Carlos respondeu: “Já vou aí!”', 'e em Novidades');
select isnt(public.pedir_ajuda(pg_temp.id(1), 'outra', 2), null, 'depois da resposta, pode pedir outra vez');
select is(pg_temp.ajuda(1) ->> 'esperando', 'true', 'e volta a esperar');
select lives_ok($$ select public.concluir_missao(pg_temp.id(1)) $$, 'com ajuda pedida, ainda dá para concluir');
select pg_temp.entra('ana');
select is((select x -> 'ajuda' ->> 'ja_terminou' from jsonb_array_elements(pg_temp.grupo('precisa')) x where x ->> 'titulo' like 'Lia%'), 'true',
  'o alerta diz que a Lia já terminou');

-- ---------------------------------------------------------------------------
-- Recado de voz
-- ---------------------------------------------------------------------------
select pg_temp.entra('theo');
select throws_ok($$ select pg_temp.envia(pg_temp.voz(6)) $$, '42501', null, 'recado na missão da Lia, não');
select throws_ok($$ select pg_temp.envia(replace(pg_temp.voz(2), '.m4a', '.jpg')) $$, '42501', null, 'foto no recado, não');
select pg_temp.entra('lia');
select lives_ok($$ select pg_temp.envia(pg_temp.voz(6)) $$, 'a Lia grava um recado');
select is(pg_temp.lixo(), 0, 'recém-gravado, a limpeza não leva');
select lives_ok($$ select public.pedir_ajuda(pg_temp.id(6), 'nao_acho', 1, pg_temp.voz(6)) $$, 'e pede ajuda com ele');
select lives_ok($$ select public.pedir_ajuda(pg_temp.id(6), 'outra', 1) $$, 'pedir de novo sem recado');
select is((select count(*)::int from storage.objects), 0, 'a Lia não lê o Storage');
select pg_temp.entra('fora');
select is((select count(*)::int from storage.objects), 0, 'outra guilda não ouve');
select pg_temp.entra('ana');
select is((select x -> 'ajuda' ->> 'recado' from jsonb_array_elements(pg_temp.grupo('precisa')) x where x ->> 'titulo' like '%M6'), pg_temp.voz(6),
  'a Ana recebe o caminho do recado, que não se perdeu');
select is((select count(*)::int from storage.objects where name = pg_temp.voz(6)), 1, 'e pode ouvir');
reset role;
update public.pedidos_ajuda set recado_enviado_em = now() - interval '8 days' where ocorrencia_id = pg_temp.id(6);
update storage.objects set created_at = now() - interval '8 days' where name = pg_temp.voz(6);
select is(pg_temp.lixo(), 1, 'depois de 7 dias sem resposta, a limpeza leva o recado');
select is((select (x -> 'ajuda' ->> 'recado_expirou') || coalesce(x -> 'ajuda' ->> 'recado', '') from jsonb_array_elements(pg_temp.grupo('precisa')) x where x ->> 'titulo' like '%M6'),
  'true', 'o pedido continua, com "O recado de voz expirou"');
update public.pedidos_ajuda set recado_enviado_em = now() where ocorrencia_id = pg_temp.id(6);
select is(pg_temp.lixo(), 0, 'dentro do prazo, não');
set local role authenticated;
select lives_ok($$ select public.responder_ajuda(pg_temp.pedido(6), 'Olha na gaveta') $$, 'a Ana responde');
select is((select count(*)::int from storage.objects), 0, 'e o recado já não abre');
reset role;
select is(pg_temp.lixo(), 1, 'o arquivo vai para a limpeza');

-- ---------------------------------------------------------------------------
-- "Já resolvemos", sem resposta
-- ---------------------------------------------------------------------------
select pg_temp.oc(7, 1);
delete from public.novidades;
set local role authenticated;
select pg_temp.entra('lia');
select public.pedir_ajuda(pg_temp.id(7), 'outra');
select throws_ok($$ select public.resolver_ajuda(pg_temp.pedido(7)) $$, 'P0001', 'nao_autenticado', 'o jogador não resolve');
select pg_temp.entra('fora');
select throws_ok($$ select public.resolver_ajuda(pg_temp.pedido(7)) $$, 'P0001', 'ajuda_nao_encontrada', 'nem outra guilda');
select pg_temp.entra('ana');
select lives_ok($$ select public.resolver_ajuda(pg_temp.pedido(7)) $$, 'a Ana marca como resolvido');
select pg_temp.entra('carlos');
select lives_ok($$ select public.resolver_ajuda(pg_temp.pedido(7)) $$, 'o Carlos também toca, sem erro');
select throws_ok($$ select public.responder_ajuda(pg_temp.pedido(7), 'Oi') $$, 'P0001', 'ajuda_respondida', 'e já não dá para responder');
select is((select x ->> 'resolvido_por' from jsonb_array_elements(pg_temp.grupo('anteriores')) x where x ->> 'titulo' like '%M7'), 'Mãe Ana', 'fica quem resolveu primeiro');
select pg_temp.entra('lia');
select is(pg_temp.ajuda(7) ->> 'esperando', 'false', 'a Lia deixa de ver "Esperando ajuda"');
select is((select count(*)::int from public.novidades), 0, 'sem novidade: ninguém respondeu nada');
reset role;

-- ---------------------------------------------------------------------------
-- Combinado, loja, prazo e missão removida
-- ---------------------------------------------------------------------------
insert into public.combinados (id, guilda_id, jogador_id, titulo, consequencia, status, criterios_em, vale_desde)
values ('e6000000-0000-4000-8000-000000000001', pg_temp.g(), 'c0000000-0000-4000-8000-000000000002', 'Lição antes', 'Revemos', 'valendo', now(), public.hoje_sp() - 3);
set local role authenticated;
select pg_temp.entra('theo');
select lives_ok($$ select public.quero_conversar('e6000000-0000-4000-8000-000000000001'); select public.quero_conversar('e6000000-0000-4000-8000-000000000001') $$, 'o Theo quer conversar (dois toques)');
select pg_temp.entra('ana');
select is((select count(*) || ' ' || min(texto) from public.alertas where categoria = 'combinado' and precisa and resolvido_em is null), '1 “Lição antes”', 'um alerta só');
select public.manter_combinado('e6000000-0000-4000-8000-000000000001');
select is((select resolvido_por from public.alertas where categoria = 'combinado'), 'a0000000-0000-4000-8000-000000000001'::uuid, '"Já conversamos" resolve, com quem resolveu');

reset role;
insert into public.recompensas (id, guilda_id, jogador_id, titulo, categoria, preco)
values ('e7000000-0000-4000-8000-000000000001', pg_temp.g(), 'c0000000-0000-4000-8000-000000000001', 'Sorvete', 'comida', 1);
set local role authenticated;
select pg_temp.entra('lia');
select public.trocar_recompensa('e7000000-0000-4000-8000-000000000001', 1);
select public.cancelar_pedido((select id from public.pedidos_loja where recompensa_id = 'e7000000-0000-4000-8000-000000000001'));
select pg_temp.entra('ana');
select is((select titulo || ': ' || (x ->> 'texto') from jsonb_array_elements(pg_temp.grupo('saber')) x, lateral (select x ->> 'titulo' as titulo) t),
  'Lia cancelou um pedido: Sorvete. A moeda voltou; não precisa fazer nada.', 'pedido cancelado vai para Para saber');
select public.marcar_alertas_lidos(array(select id from public.alertas where categoria = 'loja'));
select is(pg_temp.titulos('saber'), null, 'lido, sai de Para saber');
select ok(pg_temp.titulos('anteriores') like '%Lia cancelou um pedido%', 'e vai para Anteriores');
select pg_temp.entra('carlos');
select is(pg_temp.titulos('saber'), 'Lia cancelou um pedido', 'para o Carlos continua lá');

reset role;
insert into public.alertas (guilda_id, categoria, titulo, vale_ate) values
  (pg_temp.g(), 'escola', 'Hoje', public.hoje_sp()), (pg_temp.g(), 'escola', 'Ontem', public.hoje_sp() - 1);
update public.alertas set criado_em = now() - interval '8 days' where categoria = 'loja' or titulo like 'Theo pediu%';
update public.alertas set resolvido_em = now() - interval '8 days' where categoria = 'combinado';
set local role authenticated;
select is(pg_temp.titulos('saber'), 'Hoje', 'Para saber: sai com 7 dias ou quando a data passa');
select ok(pg_temp.titulos('precisa') like '%Theo pediu ajuda em M2%', 'pedido sem resposta não some com o tempo');
select ok(pg_temp.titulos('anteriores') not like '%combinado%', 'Anteriores: só 7 dias');

reset role;
delete from public.missoes_dia where id = pg_temp.id(2);
select is((select count(*)::int from public.alertas where titulo like 'Theo pediu%'), 0, 'missão que sai leva o alerta junto');
select is((select string_agg(tablename::text, ' ' order by tablename) from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public'),
  'agenda_escolar alertas missoes_dia novidades pedidos_loja sugestoes', 'tabelas em tempo real');

-- ---------------------------------------------------------------------------
-- Lembrete de sexta e domingo
-- ---------------------------------------------------------------------------
delete from public.missoes where guilda_id = pg_temp.g();
delete from public.alertas;
select is(public.criar_lembretes('2026-12-25'), 0, 'nada esperando, sem lembrete');
select pg_temp.oc(21, 1, 0, 'aguardando'), pg_temp.oc(22, 1, -2, 'aguardando'), pg_temp.oc(23, 2, 0, 'aguardando');
select is(public.criar_lembretes('2026-12-24'), 0, 'quinta, não');
select is(public.criar_lembretes('2026-12-25') || ' ' || public.criar_lembretes('2026-12-25') || ' ' || public.criar_lembretes('2026-12-27'), '1 0 1',
  'sexta e domingo, uma vez por dia');
-- Os dias acima podem não ser hoje: deixa um só, valendo hoje.
delete from public.alertas where vale_ate = '2026-12-27';
update public.alertas set vale_ate = public.hoje_sp();
set local role authenticated;
select pg_temp.entra('ana');
select is((select (x ->> 'titulo') || ': ' || (x ->> 'texto') from jsonb_array_elements(pg_temp.grupo('saber')) x), '3 missões esperando você: Lia 2, Theo 1', 'o número é o de agora');
select public.aprovar_missao(pg_temp.id(21)), public.aprovar_missao(pg_temp.id(23));
select is((select (x ->> 'titulo') || ': ' || (x ->> 'texto') from jsonb_array_elements(pg_temp.grupo('saber')) x), '1 missão esperando você: Lia 1', 'e muda conforme aprovam');
select throws_ok($$ select public.criar_lembretes() $$, '42501', null, 'só a rotina cria lembrete');
reset role;
update public.alertas set vale_ate = public.hoje_sp() - 1;
select is(pg_temp.titulos('saber'), null, 'some quando o dia acaba');
update public.alertas set vale_ate = public.hoje_sp();
select public.aprovar_missao(pg_temp.id(22));
select is(pg_temp.titulos('saber'), null, 'ou quando nada mais espera');
select is((select schedule from cron.job where jobname = 'lembretes'), '0 10 * * 0,5', 'agendado para 7h de Brasília');

select * from finish();
rollback;
