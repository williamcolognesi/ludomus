-- US-B09 · Excluir jogador, sair, remover, excluir guilda e conta, e baixar os dados.
-- Depende do seed (Guilda Souza: Ana a0..01 mãe, Carlos a0..02 pai, Rosa a0..03 avó; Lia c0..01, Theo c0..02).
begin;
select plan(90);

create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.a(n int) returns uuid language sql immutable as $$ select ('a0000000-0000-4000-8000-00000000000' || n)::uuid $$;
create function pg_temp.m(n int) returns uuid language sql immutable as $$ select ('e2000000-0000-4000-8000-00000000000' || n)::uuid $$;
create function pg_temp.o(n int) returns uuid language sql immutable as $$ select ('e3000000-0000-4000-8000-00000000000' || n)::uuid $$;
create function pg_temp.entra(p uuid, p_sessao text default '') returns void language sql as $$
  select set_config('request.jwt.claims', jsonb_build_object('sub', p, 'role', 'authenticated', 'session_id', p_sessao)::text, true) $$;
-- Quantas linhas de qualquer tabela pública ainda citam este id, em qualquer coluna uuid.
create function pg_temp.rastros(p uuid) returns text language plpgsql as $$
declare r record; n int; v text := '';
begin
  for r in select c.table_name t, c.column_name k from information_schema.columns c
             join information_schema.tables x using (table_schema, table_name)
            where c.table_schema = 'public' and c.udt_name = 'uuid' and x.table_type = 'BASE TABLE' order by 1, 2 loop
    execute format('select count(*) from public.%I where %I = $1', r.t, r.k) into n using p;
    if n > 0 then v := v || r.t || '.' || r.k || ' '; end if;
  end loop;
  return trim(v);
end $$;
-- Em que tabelas um texto ainda aparece.
create function pg_temp.texto_em(p text) returns text language plpgsql as $$
declare r record; n int; v text := '';
begin
  for r in select table_name t from information_schema.tables where table_schema = 'public' and table_type = 'BASE TABLE' order by 1 loop
    execute format('select count(*) from public.%I x where to_jsonb(x)::text ~* $1', r.t) into n using '\y' || p;
    if n > 0 then v := v || r.t || ' '; end if;
  end loop;
  return trim(v);
end $$;

-- ---------------------------------------------------------------------------
-- Preparação
-- ---------------------------------------------------------------------------
delete from public.missoes where guilda_id = pg_temp.g();
delete from public.alertas;
delete from public.novidades;
delete from public.combinados;
delete from public.convites;
delete from public.sugestoes;
delete from public.aparelhos;
update public.guardioes set nome = 'Anabela Teste' where id = pg_temp.a(1);

insert into auth.users (id, email, raw_user_meta_data) values
  ('a9000000-0000-4000-8000-000000000001', 'fora@exemplo.example', '{"nome":"Fora"}'),
  ('a9000000-0000-4000-8000-000000000002', 'google@exemplo.example', '{"nome":"Gugu"}');
insert into public.guildas (id, nome) values ('b9000000-0000-4000-8000-000000000001', 'Guilda Martins');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel) values
  ('b9000000-0000-4000-8000-000000000001', 'a9000000-0000-4000-8000-000000000001', 'mae');
insert into public.jogadores (id, guilda_id, nome, faixa_idade) values
  ('c9000000-0000-4000-8000-000000000001', 'b9000000-0000-4000-8000-000000000001', 'Davi', '9_10');

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash, conectado_por) values
  ('f1000000-0000-4000-8000-000000000001', pg_temp.g(), 'Celular Lia',  'jogadores', 'h1', pg_temp.a(1)),
  ('f1000000-0000-4000-8000-000000000002', pg_temp.g(), 'Celular Theo', 'jogadores', 'h2', pg_temp.a(1)),
  ('f1000000-0000-4000-8000-000000000003', pg_temp.g(), 'Celular Ana',  'so_meu',    'h3', pg_temp.a(1)),
  ('f1000000-0000-4000-8000-000000000004', pg_temp.g(), 'Celular Carlos', 'familia', 'h4', pg_temp.a(2));
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001', pg_temp.g(), pg_temp.lia(), now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002', pg_temp.g(), pg_temp.theo(), now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000004', 'f2000000-0000-4000-8000-000000000004', pg_temp.g(), pg_temp.lia(), now() + interval '1 hour');

-- M1 só da Lia, M2 da Lia e do Theo, M3 só do Theo
insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, criado_por)
select pg_temp.m(n), pg_temp.g(), 'Missao' || n, 'bed', 'manha', 'todo_dia', pg_temp.a(1) from generate_series(1, 3) n;
insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values
  (pg_temp.m(1), pg_temp.lia(), pg_temp.g()), (pg_temp.m(2), pg_temp.lia(), pg_temp.g()),
  (pg_temp.m(2), pg_temp.theo(), pg_temp.g()), (pg_temp.m(3), pg_temp.theo(), pg_temp.g());
insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas,
                                status, prova_caminho, prova_enviada_em)
select pg_temp.o(n), pg_temp.g(), pg_temp.m(m), j, public.hoje_sp(), 'Missao' || m, 'bed', 'cuidado', 'manha', 'foto', 15, 10,
       'aguardando', pg_temp.g() || '/' || pg_temp.o(n) || '/' || repeat('a', 32) || '.jpg', now()
  from (values (1, 1, pg_temp.lia()), (2, 2, pg_temp.lia()), (3, 2, pg_temp.theo()), (4, 3, pg_temp.theo())) v(n, m, j);
insert into storage.objects (bucket_id, name)
values ('provas', pg_temp.g() || '/' || pg_temp.o(1) || '/' || repeat('a', 32) || '.jpg');

set local role authenticated;
select pg_temp.entra(pg_temp.a(1));
select public.aprovar_missao(pg_temp.o(2), 'Boa');
select public.devolver_missao(pg_temp.o(3), 'Falta um pouco');
reset role;
insert into public.tentativas_acesso (chave, erros) values ('jogador:' || pg_temp.lia(), 2), ('jogador:c9000000-0000-4000-8000-000000000001', 1);
insert into public.sugestoes (guilda_id, jogador_id, titulo, habilidade, quando) values
  (pg_temp.g(), pg_temp.lia(), 'Regar', 'cuidado', (enum_range(null::public.quando_sugestao))[1]);
insert into public.combinados (guilda_id, jogador_id, titulo, consequencia, conversa_em, status, criterios_em, vale_desde) values
  (pg_temp.g(), pg_temp.lia(), 'Tela', 'Conversar', now(), 'valendo', now(), public.hoje_sp());

-- ---------------------------------------------------------------------------
-- Baixar os dados do jogador
-- ---------------------------------------------------------------------------
set local role authenticated;
select pg_temp.entra('a9000000-0000-4000-8000-000000000001');
select throws_ok(format('select public.dados_do_jogador(%L)', pg_temp.lia()), 'P0001', 'jogador_nao_encontrado', 'baixar: de outra guilda não');
select throws_ok(format('select public.excluir_jogador(%L)', pg_temp.lia()), 'P0001', 'jogador_nao_encontrado', 'excluir jogador: de outra guilda não');
select throws_ok(format('select public.sair_da_guilda(%L)', pg_temp.g()), 'P0001', 'sem_permissao', 'sair: de outra guilda não');
select throws_ok(format('select public.remover_guardiao(%L, %L)', pg_temp.g(), pg_temp.a(1)), 'P0001', 'sem_permissao', 'remover: de outra guilda não');
select throws_ok(format('select public.excluir_guilda(%L)', pg_temp.g()), 'P0001', 'sem_permissao', 'excluir guilda: de outra guilda não');

select set_config('request.jwt.claims', '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000002"}', true);
select throws_ok(format('select public.dados_do_jogador(%L)', pg_temp.theo()), 'P0001', 'nao_autenticado', 'o jogador não baixa');
select throws_ok(format('select public.excluir_jogador(%L)', pg_temp.lia()), 'P0001', 'nao_autenticado', 'o jogador não exclui');
select throws_ok('select public.excluir_minha_conta(null)', 'P0001', 'nao_autenticado', 'o jogador não exclui conta');

select pg_temp.entra(pg_temp.a(1));
select set_config('teste.dados', public.dados_do_jogador(pg_temp.lia())::text, true);
select is(current_setting('teste.dados')::jsonb #>> '{jogador,nome}', 'Lia', 'baixar: perfil');
select is(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'missoes'), 2, 'baixar: só as missões dela');
select is(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'missoes_cadastradas'), 2, 'baixar: as missões cadastradas para ela');
select ok(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'moedas') >= 1, 'baixar: moedas');
select is(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'ideias'), 1, 'baixar: ideias');
select is(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'combinados'), 1, 'baixar: combinados');
select is(jsonb_array_length(current_setting('teste.dados')::jsonb -> 'arquivos'), 1, 'baixar: só a prova que ainda vale');
select ok(current_setting('teste.dados') !~ 'hash|Theo|a0000000-|c0000000-', 'baixar: sem hash, sem o irmão, sem ids de pessoas');

-- ---------------------------------------------------------------------------
-- Excluir jogador
-- ---------------------------------------------------------------------------
reset role;
select set_config('ludomus.limpeza_pedida', '', true);
delete from net.http_request_queue;
set local role authenticated;
select throws_ok($$ delete from public.jogadores $$, '42501', null, 'excluir jogador só pela função');
select lives_ok(format('select public.excluir_jogador(%L)', pg_temp.lia()), 'Ana exclui a Lia');
select throws_ok(format('select public.excluir_jogador(%L)', pg_temp.lia()), 'P0001', 'jogador_nao_encontrado', 'tocar de novo: já não está');
reset role;
select is(pg_temp.rastros(pg_temp.lia()), '', 'nenhuma tabela cita a Lia');
select is(pg_temp.texto_em('Lia'), 'alertas aparelhos', 'o nome só fica no aviso e no nome do celular');
select is((select array_agg(titulo order by titulo) from public.missoes where guilda_id = pg_temp.g()), '{Missao2,Missao3}', 'sai a missão só dela; a dividida fica');
select is((select count(*)::int from public.missoes_dia where jogador_id = pg_temp.theo()), 2, 'as missões do Theo ficam');
select is((select array_agg(nome order by nome) from public.aparelhos where desconectado_em is not null), '{Celular Lia}', 'só o celular dela é desconectado');
select is((select count(*)::int from public.sessoes_jogador), 1, 'as sessões dela acabam, também no celular da família');
select is((select count(*)::int from public.tentativas_acesso where chave = 'jogador:' || pg_temp.lia()), 0, 'tentativas apagadas');
select ok(pg_temp.g() || '/' || pg_temp.o(1) || '/' || repeat('a', 32) || '.jpg' in (select public.provas_para_apagar()), 'a foto entra na limpeza');
select is((select count(*)::int from net.http_request_queue),
          (select count(*)::int from vault.secrets where name = 'ludomus_url_funcoes'), 'a limpeza é pedida na hora');

set local role authenticated;
select set_config('request.jwt.claims', '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);
select is(public.meu_jogador_id(), null, 'o passe da Lia não vale mais');
select pg_temp.entra(pg_temp.a(2));
select is(public.alertas_da_guilda(pg_temp.g()) #>> '{saber,0,titulo}', 'O jogador Lia foi excluído', 'Carlos recebe o aviso');
select is(public.alertas_da_guilda(pg_temp.g()) #>> '{saber,0,autor}', 'Mãe Anabela', 'com quem excluiu');
select pg_temp.entra(pg_temp.a(1));
select is(jsonb_array_length(public.alertas_da_guilda(pg_temp.g()) -> 'saber'), 0, 'para quem excluiu não é novo');

-- ---------------------------------------------------------------------------
-- Meus dados
-- ---------------------------------------------------------------------------
select public.definir_meu_pin('135790');
select set_config('teste.dados', public.meus_dados()::text, true);
select is(current_setting('teste.dados')::jsonb #>> '{conta,email}', 'ana@souza.example', 'meus dados: e-mail');
select is(current_setting('teste.dados')::jsonb #>> '{conta,tem_pin}', 'true', 'meus dados: diz que tem PIN, sem o PIN');
select is(current_setting('teste.dados')::jsonb #>> '{guildas,0,nome}', 'Guilda Souza', 'meus dados: guildas');
select ok(current_setting('teste.dados')::jsonb -> 'acoes' @> '[{"acao":"devolveu_missao","sobre":"Missao2"}]', 'meus dados: ações');
select ok(current_setting('teste.dados') !~ 'hash|\$2a\$|carlos@', 'meus dados: sem hash nem dado de outro Guardião');

-- ---------------------------------------------------------------------------
-- Sair da guilda (Ana está também na Martins)
-- ---------------------------------------------------------------------------
reset role;
insert into public.guardioes_guildas (guilda_id, usuario_id, papel) values ('b9000000-0000-4000-8000-000000000001', pg_temp.a(1), 'tia');
insert into public.convites (guilda_id, email, papel, convidado_por, status) values
  (pg_temp.g(), 'p@exemplo.example', 'tio', pg_temp.a(1), 'pendente'),
  (pg_temp.g(), 'q@exemplo.example', 'tio', pg_temp.a(2), 'pendente'),
  (pg_temp.g(), 'ana@souza.example', 'mae', pg_temp.a(2), 'aceito');
insert into public.codigos_conexao (guilda_id, criado_por) values (pg_temp.g(), pg_temp.a(1));
select ok(exists (select 1 from public.novidades where texto like 'Mãe Anabela %'), 'antes: a novidade leva o nome');
set local role authenticated;
select throws_ok($$ delete from public.guardioes_guildas $$, '42501', null, 'sair só pela função');
select lives_ok(format('select public.sair_da_guilda(%L)', pg_temp.g()), 'Ana sai da Souza');
select throws_ok(format('select public.sair_da_guilda(%L)', pg_temp.g()), 'P0001', 'sem_permissao', 'de novo: já saiu');
select is((select count(*)::int from public.jogadores where guilda_id = pg_temp.g()), 0, 'Ana não vê mais os jogadores');
select throws_ok(format('select public.dados_do_jogador(%L)', pg_temp.theo()), 'P0001', 'jogador_nao_encontrado', 'nem baixa os dados deles');
select is((select count(*)::int from public.guildas), 1, 'e continua na Martins');
select is(public.tenho_pin(), true, 'o PIN é da conta: fica enquanto houver outra guilda');
reset role;
select is((select array_agg(nome order by nome) from public.aparelhos), '{Celular Carlos,Celular Lia,Celular Theo}', 'sai o celular dela; o do jogador fica');
select is((select count(*)::int from public.sessoes_jogador), 1, 'o Theo continua jogando');
select is((select count(*)::int from public.codigos_conexao where guilda_id = pg_temp.g()), 0, 'o código por usar não vale mais');
select is((select array_agg(email order by email) from public.convites), '{ana@souza.example,q@exemplo.example}', 'sai só o convite que ela mandou e ninguém aceitou');
select is((select array_agg(distinct split_part(texto, ' pediu', 1)) from public.novidades where texto like '%pediu%'), '{O Guardião}', 'a novidade perde o nome');
select is((select count(*)::int from public.missoes where guilda_id = pg_temp.g()), 2, 'as missões ficam');
set local role authenticated;
select pg_temp.entra(pg_temp.a(2));
select is((select count(*)::int from public.guardioes where id = pg_temp.a(1)), 0, 'Carlos não lê mais o nome dela no histórico');
select ok(public.alertas_da_guilda(pg_temp.g())::text like '%Anabela Teste saiu da guilda%', 'Carlos recebe o aviso');

-- ---------------------------------------------------------------------------
-- Remover
-- ---------------------------------------------------------------------------
select throws_ok(format('select public.remover_guardiao(%L, %L)', pg_temp.g(), pg_temp.a(1)), 'P0001', 'guardiao_nao_encontrado', 'remover quem já saiu');
select throws_ok(format('select public.excluir_guilda(%L)', pg_temp.g()), 'P0001', 'tem_outros_guardioes', 'com outro Guardião não se exclui a guilda');
reset role;
insert into public.pins_guardiao (usuario_id, pin_hash) values (pg_temp.a(3), 'x') on conflict do nothing;
set local role authenticated;
select lives_ok(format('select public.remover_guardiao(%L, %L)', pg_temp.g(), pg_temp.a(3)), 'Carlos remove a Rosa');
select is(jsonb_path_exists(public.alertas_da_guilda(pg_temp.g()), '$.anteriores[*] ? (@.titulo == "Rosa não está mais na guilda" && @.autor == "Pai Carlos")'),
          true, 'fica o aviso com quem removeu');
select throws_ok(format('select public.remover_guardiao(%L, %L)', pg_temp.g(), pg_temp.a(2)), 'P0001', 'ultimo_guardiao', 'o último não se remove');
select throws_ok(format('select public.sair_da_guilda(%L)', pg_temp.g()), 'P0001', 'ultimo_guardiao', 'o último não sai');
reset role;
select is((select count(*)::int from public.pins_guardiao where usuario_id = pg_temp.a(3)), 0, 'sem outra guilda, o PIN sai');
select throws_ok(format('delete from public.guardioes_guildas where guilda_id = %L', pg_temp.g()), 'P0001', null, 'nem direto no banco a guilda fica sem ninguém');

-- ---------------------------------------------------------------------------
-- Excluir a conta
-- ---------------------------------------------------------------------------
set local role authenticated;
select throws_ok($$ select public.excluir_minha_conta('ludomus-dev') $$, 'P0001', 'ultimo_guardiao', 'único Guardião não exclui a conta');
select pg_temp.entra(pg_temp.a(1));
select results_eq($$ select status, tentativas_restantes from public.excluir_minha_conta('errada') $$, $$ values ('senha_errada', 4) $$, 'senha errada');
select is((select status from public.excluir_minha_conta(null)), 'senha_errada', 'sem senha');
select is((select status from public.excluir_minha_conta('x')), 'senha_errada', 'terceira');
select is((select status from public.excluir_minha_conta('x')), 'senha_errada', 'quarta');
select is((select status from public.excluir_minha_conta('x')), 'bloqueado', 'a quinta bloqueia');
select is((select status from public.excluir_minha_conta('ludomus-dev')), 'bloqueado', 'bloqueado, nem a certa passa');
reset role;
select is((select count(*)::int from auth.users where id = pg_temp.a(1)), 1, 'a conta continua');
update public.tentativas_acesso set bloqueado_ate = now() - interval '1 second' where chave = 'excluir:' || pg_temp.a(1);
-- Um aviso feito por ela na Martins, para conferir o autor nulo.
insert into public.alertas (guilda_id, categoria, titulo, autor_id) values ('b9000000-0000-4000-8000-000000000001', 'guilda', 'Teste', pg_temp.a(1));
insert into auth.sessions (id, user_id, created_at) values ('d5000000-0000-4000-8000-000000000001', pg_temp.a(1), now());
set local role authenticated;
select pg_temp.entra(pg_temp.a(1));
select is((select status from public.excluir_minha_conta('ludomus-dev')), 'ok', 'com a senha certa, exclui');
select throws_ok('select public.meus_dados()', 'P0001', 'nao_e_guardiao_conta', 'o token antigo não serve para mais nada');
reset role;
select is((select count(*)::int from auth.users where id = pg_temp.a(1)), 0, 'a conta saiu do Auth');
select is((select count(*)::int from auth.sessions where user_id = pg_temp.a(1)), 0, 'e as sessões também');
select is(pg_temp.rastros(pg_temp.a(1)), '', 'nenhuma tabela cita a Ana');
select is(pg_temp.texto_em('Anabela'), '', 'o nome não aparece em lugar nenhum');
select is(pg_temp.texto_em('ana@souza'), '', 'nem o e-mail');
select is((select count(*)::int from public.missoes_dia where jogador_id = pg_temp.theo() and devolvido_em is not null), 1, 'o histórico do Theo fica');
select is((select count(*)::int from public.jogadores where guilda_id = 'b9000000-0000-4000-8000-000000000001'), 1, 'a Martins continua com o Davi');
select ok(exists (select 1 from public.alertas where guilda_id = 'b9000000-0000-4000-8000-000000000001'
                    and titulo = 'Um Guardião excluiu a conta'), 'o outro Guardião recebe o aviso, sem o nome');

-- Conta só do Google: não tem senha, precisa ter acabado de entrar.
insert into auth.sessions (id, user_id, created_at) values
  ('d5000000-0000-4000-8000-000000000002', 'a9000000-0000-4000-8000-000000000002', now() - interval '11 minutes'),
  ('d5000000-0000-4000-8000-000000000003', 'a9000000-0000-4000-8000-000000000002', now() - interval '1 minute');
set local role authenticated;
select pg_temp.entra('a9000000-0000-4000-8000-000000000002');
select is((select status from public.excluir_minha_conta()), 'entrar_de_novo', 'Google: sem sessão conhecida, não');
select pg_temp.entra('a9000000-0000-4000-8000-000000000002', 'd5000000-0000-4000-8000-000000000002');
select is((select status from public.excluir_minha_conta('qualquer')), 'entrar_de_novo', 'Google: entrou há mais de 10 minutos, não');
select pg_temp.entra('a9000000-0000-4000-8000-000000000002', 'd5000000-0000-4000-8000-000000000003');
select is((select status from public.excluir_minha_conta()), 'ok', 'Google: acabou de entrar, exclui');

-- ---------------------------------------------------------------------------
-- Excluir a guilda
-- ---------------------------------------------------------------------------
select pg_temp.entra('a9000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.excluir_guilda('b9000000-0000-4000-8000-000000000001') $$, 'o único Guardião exclui a guilda');
reset role;
select is(pg_temp.rastros('b9000000-0000-4000-8000-000000000001'), '', 'nada da guilda fica');
select is(pg_temp.texto_em('Davi'), '', 'nem do jogador');
select is((select count(*)::int from public.tentativas_acesso where chave like 'jogador:c9%'), 0, 'nem as tentativas');
select is((select count(*)::int from public.guardioes where nome = 'Fora'), 1, 'a conta do Guardião fica');

-- ---------------------------------------------------------------------------
-- Limpeza dos avisos
-- ---------------------------------------------------------------------------
delete from public.alertas;
insert into public.alertas (guilda_id, categoria, titulo, criado_em) values
  (pg_temp.g(), 'guilda', 'velho', now() - interval '15 days'), (pg_temp.g(), 'guilda', 'novo', now() - interval '13 days'),
  (pg_temp.g(), 'loja', 'outro', now() - interval '15 days');
select is(public.limpar_avisos_da_guilda(), 1, 'sai só o aviso da guilda com mais de 14 dias');
select is(public.limpar_avisos_da_guilda(), 0, 'rodar de novo não faz nada');
select is((select schedule from cron.job where jobname = 'limpar-avisos-da-guilda'), '0 10 * * *', 'todo dia às 7h');

select * from finish();
rollback;
