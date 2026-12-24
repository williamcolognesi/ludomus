-- US-B06 · Fotos e áudios de prova: quem envia, quem vê e o que é apagado.
-- O arquivo em si e a Edge Function limpar-provas não rodam aqui: o teste usa só o registro em storage.objects.
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(45);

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
-- Apagar as do seed já pediu uma limpeza: começa do zero.
select set_config('ludomus.limpeza_pedida', '', true);
delete from net.http_request_queue;

-- Ocorrência n da Lia. Caminho: n, letra do arquivo e extensão.
create function pg_temp.id(n int) returns uuid language sql immutable as $$
  select ('e3000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.c(n int, p_letra text default 'a', p_ext text default 'jpg') returns text language sql immutable as $$
  select 'b0000000-0000-4000-8000-000000000001/' || pg_temp.id(n) || '/' || repeat(p_letra, 32) || '.' || p_ext $$;
create function pg_temp.oc(n int, p_conf public.confirmacao_missao) returns void language sql as $$
  insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, confirmacao)
  values (('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid, 'b0000000-0000-4000-8000-000000000001', 'M' || n, 'bed', 'manha', 'todo_dia', p_conf);
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas)
  values (pg_temp.id(n), 'b0000000-0000-4000-8000-000000000001', ('e2000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid,
          'c0000000-0000-4000-8000-000000000001', public.hoje_sp(), 'M' || n, 'bed', 'cuidado', 'manha', p_conf, 15, 10) $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'    then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'carlos' then '{"sub":"a0000000-0000-4000-8000-000000000002","role":"authenticated"}'
    when 'fora'   then '{"sub":"a9000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'lia'    then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}'
    when 'theo'   then '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}' end, true) $$;
create function pg_temp.envia(p_nome text, p_bytes int default 1000) returns void language sql as $$
  insert into storage.objects (bucket_id, name, metadata) values ('provas', p_nome, jsonb_build_object('size', p_bytes)) $$;
-- As que a limpeza apagaria, só pelo número da ocorrência e a letra do arquivo.
create function pg_temp.lixo() returns text language sql security definer as $$
  select string_agg(ltrim(split_part(split_part(x, '/', 2), '-', 5), '0') || left(split_part(x, '/', 3), 1), ' '
                    order by split_part(x, '/', 2), x)
    from public.provas_para_apagar(1000) x
   where x like 'b0000000-0000-4000-8000-000000000001/e3000000%' $$;
create function pg_temp.pedidos() returns int language sql security definer as $$
  select count(*)::int from net.http_request_queue where url like '%/limpar-provas' $$;

do $$ begin
  perform pg_temp.oc(n, 'foto') from generate_series(1, 6) n;
  perform pg_temp.oc(7, 'audio');
  perform pg_temp.oc(8, 'guardiao');
end $$;

select is((select (public, file_size_limit, allowed_mime_types)::text from storage.buckets where id = 'provas'),
  '(f,5242880,"{image/jpeg,audio/mp4}")', 'bucket privado, até 5 MB, só JPEG e áudio');

-- ---------------------------------------------------------------------------
-- Enviar
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entra('lia');
select lives_ok($$ select pg_temp.envia(pg_temp.c(1)) $$, 'a Lia envia a foto da missão dela');
select throws_ok($$ select pg_temp.envia('b9000000-0000-4000-8000-000000000001/' || pg_temp.id(1) || '/' || repeat('b', 32) || '.jpg') $$,
  '42501', null, 'não na pasta de outra guilda');
select throws_ok($$ select pg_temp.envia(pg_temp.c(1, 'b', 'm4a')) $$, '42501', null, 'áudio em missão de foto, não');
select throws_ok($$ select pg_temp.envia(pg_temp.c(8)) $$, '42501', null, 'missão que não pede prova, não');
select throws_ok($$ select pg_temp.envia(pg_temp.c(1, 'z')) $$, '42501', null, 'nome fora do padrão, não');
select throws_ok($$ insert into storage.objects (bucket_id, name) values ('outro', pg_temp.c(1, 'b')) $$, '42501', null, 'outro bucket, não');
select is((select count(*)::int from storage.objects), 0, 'o jogador não lê o Storage, nem a própria foto');
update storage.objects set name = pg_temp.c(1, 'f');
select pg_temp.entra('theo');
select throws_ok($$ select pg_temp.envia(pg_temp.c(1, 'c')) $$, '42501', null, 'o Theo não envia na missão da Lia');
select pg_temp.entra('ana');
select throws_ok($$ select pg_temp.envia(pg_temp.c(1, 'd')) $$, '42501', null, 'o Guardião não envia prova');

-- ---------------------------------------------------------------------------
-- Concluir com a prova
-- ---------------------------------------------------------------------------
select pg_temp.entra('lia');
select throws_ok($$ select public.concluir_missao(pg_temp.id(1)) $$, 'P0001', 'prova_obrigatoria', 'foto sem foto');
select throws_ok($$ select public.concluir_missao(pg_temp.id(1), p_prova => pg_temp.c(1, 'e')) $$, 'P0001', 'prova_nao_encontrada', 'arquivo que não chegou');
select throws_ok($$ select public.concluir_missao(pg_temp.id(2), p_prova => pg_temp.c(1)) $$, 'P0001', 'prova_nao_encontrada', 'foto de outra missão');
select is(public.concluir_missao(pg_temp.id(1), p_prova => pg_temp.c(1)), 'aguardando', 'com a foto, vai para o Guardião');
select throws_ok($$ select pg_temp.envia(pg_temp.c(1, 'b')) $$, '42501', null, 'já enviada: não aceita outra foto');
select pg_temp.envia(pg_temp.c(7, 'a', 'm4a'), 3000000);
select throws_ok($$ select public.concluir_missao(pg_temp.id(7), p_prova => pg_temp.c(7, 'a', 'm4a')) $$, 'P0001', 'prova_nao_encontrada', 'áudio grande demais para 60 segundos');
select pg_temp.envia(pg_temp.c(7, 'b', 'm4a'), 480000);
select is(public.concluir_missao(pg_temp.id(7), p_prova => pg_temp.c(7, 'b', 'm4a')), 'aguardando', 'áudio de 60 segundos');
select is(public.concluir_missao(pg_temp.id(8), p_prova => pg_temp.c(1)), 'aguardando', 'sem prova na missão: ignora o caminho');
select is((select prova_caminho from public.missoes_dia where id = pg_temp.id(8)), null, 'e não guarda nada');

-- ---------------------------------------------------------------------------
-- Ver
-- ---------------------------------------------------------------------------
select pg_temp.entra('ana');
select is((select count(*)::int from storage.objects where bucket_id = 'provas'), 2, 'a Ana vê as 2 que esperam, não a tentativa');
select pg_temp.entra('carlos');
select is((select count(*)::int from storage.objects where bucket_id = 'provas'), 2, 'o Carlos também');
select pg_temp.entra('fora');
select is((select count(*)::int from storage.objects), 0, 'Guardião de outra guilda não vê');
select pg_temp.entra('lia');
select is((select count(*)::int from storage.objects), 0, 'a Lia não vê');

-- ---------------------------------------------------------------------------
-- Aprovar, devolver e refazer
-- ---------------------------------------------------------------------------
do $$ begin
  perform pg_temp.envia(pg_temp.c(n)) from generate_series(2, 4) n;
  perform public.concluir_missao(pg_temp.id(n), p_prova => pg_temp.c(n)) from generate_series(2, 4) n;
  perform pg_temp.envia(pg_temp.c(5));
end $$;
select is(pg_temp.lixo(), '7a', 'só o áudio recusado: as outras estão em uso ou acabaram de chegar');
select is(pg_temp.pedidos(), 0, 'nenhum pedido de limpeza');
select pg_temp.entra('ana');
select public.aprovar_missao(pg_temp.id(1));
select is(pg_temp.lixo(), '1a 7a', 'aprovou: apaga a foto');
select is((select count(*)::int from storage.objects where name = pg_temp.c(1)), 0, 'e o Guardião já não abre, mesmo antes de o arquivo sair');
select is(pg_temp.pedidos(), 1, 'pede a limpeza na hora');
select public.devolver_missao(pg_temp.id(2), 'Tenta de novo');
select is(pg_temp.lixo(), '1a 2a 7a', 'devolveu: apaga também');
select is(pg_temp.pedidos(), 1, 'um pedido só por transação');
select is((select count(*)::int from public.missoes_dia where id in (pg_temp.id(1), pg_temp.id(2)) and prova_caminho is null), 2, 'o caminho sai da missão');
reset role;
-- No teste tudo acontece no mesmo instante: a foto nova chega depois da devolução.
update public.missoes_dia set devolvido_em = now() - interval '1 second' where id = pg_temp.id(2);
update storage.objects set created_at = now() - interval '1 minute' where name = pg_temp.c(2);
set local role authenticated;
select pg_temp.entra('lia');
select pg_temp.envia(pg_temp.c(2, 'b'));
select is(pg_temp.lixo(), '1a 2a 7a', 'a foto nova da refeita não é lixo');
select is(public.concluir_missao(pg_temp.id(2), p_prova => pg_temp.c(2, 'b')), 'aguardando', 'refeita com outra foto');

-- ---------------------------------------------------------------------------
-- 7 dias, abandonadas e exclusão
-- ---------------------------------------------------------------------------
reset role;
update public.missoes_dia set prova_enviada_em = now() - interval '7 days' where id = pg_temp.id(3);
update public.missoes_dia set prova_enviada_em = now() - interval '7 days' + interval '1 minute' where id = pg_temp.id(4);
select is(pg_temp.lixo(), '1a 2a 3a 7a', '7 dias sem resposta: apaga; um minuto antes, não');
select results_eq($$ select public.prova_expirou(o) from public.missoes_dia o where id in (pg_temp.id(1), pg_temp.id(3), pg_temp.id(4), pg_temp.id(8)) order by id $$,
  array[false, true, false, false], '"A prova expirou" só na que passou dos 7 dias');
set local role authenticated;
select pg_temp.entra('ana');
select is((select count(*)::int from storage.objects where name = pg_temp.c(3)), 0, 'expirada, ninguém abre');
select lives_ok($$ select public.aprovar_missao(pg_temp.id(3)) $$, 'mas ainda dá para aprovar');
select is((select status from public.missoes_dia where id = pg_temp.id(4)), 'aguardando', 'sem resposta, continua esperando');
reset role;
update storage.objects set created_at = now() - interval '61 minutes' where name = pg_temp.c(5);
select is(pg_temp.lixo(), '1a 2a 3a 5a 7a', 'envio abandonado há mais de 1 hora sai');
set local role authenticated;
select pg_temp.entra('lia');
select throws_ok($$ select public.concluir_missao(pg_temp.id(5), p_prova => pg_temp.c(5)) $$, 'P0001', 'prova_nao_encontrada', 'e não vale mais para concluir');
reset role;
delete from public.jogadores where id = 'c0000000-0000-4000-8000-000000000001';
select is(pg_temp.lixo(), '1a 2a 2b 3a 4a 5a 7a 7b', 'excluiu o jogador: todas as provas saem');

-- ---------------------------------------------------------------------------
-- A chave e a rotina
-- ---------------------------------------------------------------------------
select ok(public.conferir_chave_rotina((select decrypted_secret from vault.decrypted_secrets where name = 'ludomus_chave_rotinas')), 'a chave certa confere');
select ok(not public.conferir_chave_rotina('x') and not public.conferir_chave_rotina(null) and not public.conferir_chave_rotina(''), 'errada, nula ou vazia, não');
select ok(not has_function_privilege('authenticated', 'public.provas_para_apagar(int)', 'execute')
      and not has_function_privilege('authenticated', 'public.conferir_chave_rotina(text)', 'execute')
      and not has_function_privilege('authenticated', 'public.pedir_limpeza_das_provas()', 'execute'), 'só o servidor usa a limpeza');
select results_eq($$ select schedule from cron.job where jobname = 'limpar-provas' $$, array['0 10 * * *'], 'todo dia às 7h de Brasília');

select * from finish();
rollback;
