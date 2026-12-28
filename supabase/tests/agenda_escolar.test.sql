-- US-D05 · Agenda escolar: cadastro, missões de estudo, Meu dia, avisos das 7h e "Já passaram".
-- Depende do seed (Ana é a mãe, Lia c0..01, Theo c0..02).
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('fb100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Ag', 'jogadores', 'ag-1'),
  ('fb100000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Ag 2', 'jogadores', 'ag-2');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('fb100000-0000-4000-8000-000000000001', 'fb200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('fb100000-0000-4000-8000-000000000002', 'fb200000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
insert into auth.users (id, email, email_confirmed_at) values ('fb000000-0000-4000-8000-000000000009', 'outra-agenda@teste.dev', now());
delete from public.chefes_semana; delete from public.missoes; delete from public.novidades; delete from public.alertas;
delete from public.historico_guilda;

create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'   then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'outra' then '{"sub":"fb000000-0000-4000-8000-000000000009","role":"authenticated"}'
    when 'lia'   then '{"role":"authenticated","sessao_id":"fb200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated","sessao_id":"fb200000-0000-4000-8000-000000000002"}' end, true) $$;
-- p_em: daqui a quantos dias
create function pg_temp.salva(p_titulo text, p_em int, p_tipo public.tipo_agenda default 'prova', p_estudo boolean default true,
  p_quem uuid[] default array['c0000000-0000-4000-8000-000000000002']::uuid[], p_id uuid default null, p_aviso int default 2,
  p_hora time default '08:00') returns uuid language sql as $$
  select public.salvar_agenda(pg_temp.g(), p_tipo, p_titulo, p_quem, public.hoje_sp() + p_em, p_hora, p_aviso, p_estudo, p_id) $$;
create temp table i (nome text primary key, id uuid);
grant all on i to authenticated;
create function pg_temp.i(p text) returns uuid language sql as $$ select id from i where nome = p $$;
-- "nome dia" das missões de estudo ativas do item
create function pg_temp.estudos(p text) returns text language sql as $$
  select coalesce(string_agg(j.nome || ' +' || (o.data - public.hoje_sp()) || case when o.contou_em is not null then ' ok' else '' end, ', '
                             order by j.nome, o.data), '')
    from public.missoes m join public.missoes_dia o on o.missao_id = m.id join public.jogadores j on j.id = o.jogador_id
   where m.agenda_id = pg_temp.i(p) and (m.removida_em is null or o.contou_em is not null) $$;

set local role authenticated;
select pg_temp.entra('ana');

-- Criar --------------------------------------------------------------------
insert into i values ('ciencias', pg_temp.salva('  Prova  de Ciências ', 5));
select is((select titulo from public.agenda_escolar where id = pg_temp.i('ciencias')), 'Prova de Ciências', 'título sem espaços sobrando');
select is(pg_temp.estudos('ciencias'), 'Theo +3, Theo +4', 'missão de estudo nos 2 dias antes');
select results_eq($$select distinct titulo, habilidade, xp, moedas, so_neste_dia, uma_vez from public.missoes_dia o
                     where missao_id in (select id from public.missoes where agenda_id = pg_temp.i('ciencias'))$$,
  $$values ('Estudar: Prova de Ciências', 'estudos', 15, 10, true, true)$$, 'com XP de Estudos, só naquele dia');
select is((select distinct minutos || ' ' || cardinality(etapas) from public.missoes where agenda_id = pg_temp.i('ciencias')), '20 3', '20 minutos, passo a passo');
insert into i values ('amanha', pg_temp.salva('Prova de História', 1)), ('hoje', pg_temp.salva('Prova de Artes', 0)),
                     ('foto', pg_temp.salva('Levar uma foto', 1, 'entrega', true, array[pg_temp.lia()], null, 1, null));
select is(pg_temp.estudos('amanha'), 'Theo +0', 'prova amanhã: só dá tempo de estudar hoje');
select is(pg_temp.estudos('hoje'), '', 'prova hoje: nenhuma');
select is((select estudo from public.agenda_escolar where id = pg_temp.i('foto')), false, 'só prova tem missão de estudo');
reset role;
select is((select string_agg(acao, ',' order by criado_em) from public.historico_guilda), 'criou_agenda,criou_agenda,criou_agenda,criou_agenda',
  'no histórico, uma linha por item, sem as missões de estudo');
set local role authenticated;
select ok(public.historico_da_guilda(pg_temp.g())::text like '%colocou “Prova de Ciências” na agenda escolar%', 'com texto legível');

-- Erros ---------------------------------------------------------------------
select throws_ok($$select pg_temp.salva('ab', 1)$$, 'P0001', 'titulo_invalido', 'título curto');
select throws_ok($$select pg_temp.salva(repeat('a', 41), 1)$$, 'P0001', 'titulo_invalido', 'título longo');
select lives_ok($$select public.remover_agenda(pg_temp.salva(repeat('a', 40), 3))$$, '40 letras cabem também na missão');
select throws_ok($$select pg_temp.salva('Prova', -1)$$, 'P0001', 'data_invalida', 'data que passou');
select throws_ok($$select pg_temp.salva('Prova', 100)$$, 'P0001', 'data_invalida', 'mais de 3 meses');
select throws_ok($$select pg_temp.salva('Prova', 1, p_aviso => 3)$$, 'P0001', 'aviso_invalido', 'aviso fora do combinado');
select throws_ok($$select pg_temp.salva('Prova', 1, p_quem => '{}')$$, 'P0001', 'jogadores_invalidos', 'sem jogador');
select throws_ok($$select pg_temp.salva('Prova', 1, p_id => gen_random_uuid())$$, 'P0001', 'item_nao_encontrado', 'item que não existe');
select pg_temp.entra('outra');
select throws_ok($$select pg_temp.salva('Prova', 1)$$, 'P0001', 'sem_permissao', 'outra guilda não cria');
select throws_ok($$select public.remover_agenda(pg_temp.i('foto'))$$, 'P0001', 'item_nao_encontrado', 'nem remove');
select throws_ok($$select public.agenda_da_guilda(pg_temp.g())$$, 'P0001', 'sem_permissao', 'nem lê');
select is((select count(*)::int from public.agenda_escolar), 0, 'nem direto na tabela');

-- Meu dia -------------------------------------------------------------------
select pg_temp.entra('theo');
select is((select string_agg(x ->> 'titulo' || ' ' || (x ->> 'faltam_dias'), ', ' order by n)
             from jsonb_array_elements(public.meu_dia() -> 'agenda') with ordinality t(x, n)),
  'Prova de Artes 0, Prova de História 1, Prova de Ciências 5', 'Meu dia mostra de hoje em diante, em ordem');
select pg_temp.entra('ana');
insert into i values ('longe', pg_temp.salva('Prova longe', 8)), ('sete', pg_temp.salva('Prova em 7', 7));
select pg_temp.entra('theo');
select is(jsonb_path_query_array(public.meu_dia(), '$.agenda[*].titulo'),
  '["Prova de Artes", "Prova de História", "Prova de Ciências", "Prova em 7"]'::jsonb, 'só os próximos 7 dias');
select pg_temp.entra('ana');
select public.remover_agenda(id) from i where nome in ('longe', 'sete');
select pg_temp.entra('theo');
select ok(public.meu_dia() -> 'missoes' @> '[{"titulo": "Estudar: Prova de História"}]', 'e a missão de estudo de hoje');
select throws_ok($$select pg_temp.salva('Prova', 1)$$, 'P0001', null, 'jogador não mexe na agenda');
select throws_ok($$update public.agenda_escolar set titulo = 'x'$$, '42501', null, 'nem direto na tabela');
select pg_temp.entra('lia');
select is((select string_agg(x ->> 'titulo', ', ') from jsonb_array_elements(public.meu_dia() -> 'agenda') x), 'Levar uma foto', 'cada um vê o seu');
select is((select count(*)::int from public.agenda_escolar), 1, 'também na tabela');

-- Editar --------------------------------------------------------------------
select pg_temp.entra('ana');
select pg_temp.salva('Prova de Ciências', 6, p_id => pg_temp.i('ciencias'));
select is(pg_temp.estudos('ciencias'), 'Theo +4, Theo +5', 'mudar a data move as missões de estudo');
select pg_temp.salva('Prova de Biologia', 6, p_quem => array[pg_temp.lia(), pg_temp.theo()], p_id => pg_temp.i('ciencias'));
select is(pg_temp.estudos('ciencias'), 'Lia +4, Lia +5, Theo +4, Theo +5', 'jogador que entra também estuda');
select is((select string_agg(distinct titulo, ',') from public.missoes where agenda_id = pg_temp.i('ciencias') and removida_em is null),
  'Estudar: Prova de Biologia', 'o nome acompanha');
select public.remover_missao((select id from public.missoes where agenda_id = pg_temp.i('ciencias') and removida_em is null order by data_unica limit 1));
select pg_temp.salva('Prova de Bio', 6, p_quem => array[pg_temp.lia(), pg_temp.theo()], p_id => pg_temp.i('ciencias'), p_hora => '09:00');
select is(pg_temp.estudos('ciencias'), 'Lia +5, Theo +5', 'missão apagada em Missões não volta ao mudar o nome ou a hora');
select pg_temp.salva('Prova de Bio', 6, p_estudo => false, p_quem => array[pg_temp.lia(), pg_temp.theo()], p_id => pg_temp.i('ciencias'));
select is(pg_temp.estudos('ciencias'), '', 'desligar o estudo tira as missões');
select pg_temp.salva('Prova de Bio', 6, p_id => pg_temp.i('ciencias'));
select is(pg_temp.estudos('ciencias'), 'Theo +4, Theo +5', 'ligar de novo cria');

-- O que já foi feito fica
select pg_temp.entra('theo');
select public.concluir_missao((select o.id from public.missoes_dia o join public.missoes m on m.id = o.missao_id
                                where m.agenda_id = pg_temp.i('amanha') and o.jogador_id = pg_temp.theo()));
select pg_temp.entra('ana');
select pg_temp.salva('Prova de História', 1, p_quem => array[pg_temp.lia(), pg_temp.theo()], p_id => pg_temp.i('amanha'));
select is(pg_temp.estudos('amanha'), 'Lia +0, Theo +0 ok', 'quem já estudou hoje não ganha outra igual');
select pg_temp.salva('Prova de História', 3, p_id => pg_temp.i('amanha'));
select is(pg_temp.estudos('amanha'), 'Theo +0 ok, Theo +1, Theo +2', 'prova adiada: o estudo feito continua valendo');
reset role;
select is((select count(*)::int from public.lancamentos_xp x join public.missoes_dia o on o.id = x.ocorrencia_id
            where o.titulo = 'Estudar: Prova de História'), 1, 'e o XP também');

-- Estudo que ficou para trás e prova adiada
insert into i values ('geo', public.salvar_agenda(pg_temp.g(), 'prova', 'Prova de Geo', array[pg_temp.theo()], public.hoje_sp() + 2, p_estudo => true));
update public.missoes set data_unica = data_unica - 1 where agenda_id = pg_temp.i('geo');
update public.missoes_dia set data = data - 1 where titulo = 'Estudar: Prova de Geo';
set local role authenticated;
select pg_temp.salva('Prova de Geo', 2, p_id => pg_temp.i('geo'), p_hora => '10:00');
select is(pg_temp.estudos('geo'), 'Theo +-1, Theo +0', 'sem mudar a data, nada é apagado');
select pg_temp.salva('Prova de Geo', 6, p_id => pg_temp.i('geo'));
select is(pg_temp.estudos('geo'), 'Theo +4, Theo +5', 'ao adiar, o estudo por fazer que já passou é apagado');
select public.remover_agenda(pg_temp.i('geo'));
reset role;

-- Avisos --------------------------------------------------------------------
select is(public.avisar_agenda(), 2, 'avisa a de hoje e a de amanhã');
select is(public.avisar_agenda(), 0, 'rodar de novo não repete');
select is((select count(*)::int from public.novidades where tipo = 'lembrete_escola'), 2, 'um lembrete por jogador');
select is((select texto from public.novidades where tipo = 'lembrete_escola' and jogador_id = pg_temp.lia()),
  'Escola: Levar uma foto, ' || public._dia_da_semana(public.hoje_sp() + 1) || ', ' || to_char(public.hoje_sp() + 1, 'DD/MM'), 'o lembrete leva a data');
set local role authenticated;
select pg_temp.entra('ana');
create function pg_temp.saber() returns text language sql as $$
  select string_agg(x ->> 'titulo', ', ' order by x ->> 'titulo') from jsonb_array_elements(public.alertas_da_guilda(pg_temp.g()) -> 'saber') x $$;
select is(pg_temp.saber(), 'Amanhã: Levar uma foto, Hoje: Prova de Artes', 'Para saber, com o dia calculado na leitura');
select ok(public.alertas_da_guilda(pg_temp.g()) -> 'saber' @> '[{"texto": "Entrega de Lia. Já aparece no Meu dia."}]', 'diz de quem é');
insert into i values ('mat', pg_temp.salva('Prova de Matemática', 2));
reset role;
select public.avisar_agenda();
set local role authenticated;
select ok(public.alertas_da_guilda(pg_temp.g()) -> 'saber' @>
  '[{"texto": "Prova de Theo. A missão “Estudar: Prova de Matemática” entra hoje e amanhã, à tarde."}]', 'a prova diz quando o estudo entra');
select public.remover_agenda(pg_temp.i('mat'));
select pg_temp.salva('Levar duas fotos', 1, 'entrega', p_quem => array[pg_temp.lia()], p_id => pg_temp.i('foto'), p_aviso => 1);
select is(pg_temp.saber(), 'Amanhã: Levar duas fotos, Hoje: Prova de Artes', 'mudar o nome muda o aviso que já saiu');
select ok((select texto from public.novidades where tipo = 'lembrete_escola' and jogador_id = pg_temp.lia()) like '%duas fotos%às 08:00', 'e o lembrete');
select pg_temp.salva('Levar duas fotos', 4, 'entrega', p_quem => array[pg_temp.lia()], p_id => pg_temp.i('foto'), p_aviso => 1);
select is(pg_temp.saber(), 'Hoje: Prova de Artes', 'mudar a data tira o aviso antigo');
reset role;
select is(public.avisar_agenda(public.hoje_sp() + 2), 1, 'em 2 dias, avisa só a prova de História');
select is((select count(*)::int from public.alertas where referencia_id = pg_temp.i('foto')), 0, 'a entrega espera');
select public.avisar_agenda(public.hoje_sp() + 3);
select is((select count(*)::int from public.alertas where referencia_id = pg_temp.i('foto')), 1, 'e sai no dia certo, com a data nova');
select results_eq($$select schedule, active from cron.job where jobname = 'avisar-agenda'$$, $$values ('0 10 * * *', true)$$, 'rotina às 7h de Brasília');

-- Remover -------------------------------------------------------------------
set local role authenticated;
select public.remover_agenda(pg_temp.i('ciencias'));
select is((select count(*)::int from public.missoes where titulo like 'Estudar: Prova de Bio%' and removida_em is null), 0, 'remover leva as missões de estudo por fazer');
reset role;
select is((select count(*)::int from public.alertas where referencia_id = pg_temp.i('ciencias')), 0, 'e os avisos');
set local role authenticated;
select public.remover_agenda(pg_temp.i('amanha'));
reset role;
select is((select count(*)::int from public.missoes_dia where titulo = 'Estudar: Prova de História' and status = 'concluida'), 1, 'o estudo feito fica');

-- Já passaram ----------------------------------------------------------------
update public.agenda_escolar set data = public.hoje_sp() - 30, estudo = true where id = pg_temp.i('hoje');
insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, data_unica, so_neste_dia, agenda_id)
select ('fb400000-0000-4000-8000-00000000000' || n)::uuid, pg_temp.g(), 'Estudo', 'book', 'tarde', 'uma_vez', public.hoje_sp() - 30 - n, true, pg_temp.i('hoje')
  from generate_series(1, 2) n;
insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, uma_vez, so_neste_dia, status, feita_em, contou_em)
select m.guilda_id, m.id, pg_temp.theo(), m.data_unica, m.titulo, 'book', 'estudos', 'tarde', 'na_hora', 15, 10, true, true,
       case when id::text like '%1' then 'concluida' else 'pendente' end::public.status_ocorrencia,
       case when id::text like '%1' then now() end, case when id::text like '%1' then m.data_unica end
  from public.missoes m where m.titulo = 'Estudo';
set local role authenticated;
select is((select x -> 'jogadores' -> 0 -> 'estudos' from jsonb_array_elements(public.agenda_da_guilda(pg_temp.g()) -> 'passaram') x),
  '{"feitos": 1, "total": 2}'::jsonb, 'Já passaram: estudou 1 de 2 dias');
select is(jsonb_path_query_array(public.agenda_da_guilda(pg_temp.g()), '$.proximos[*].titulo'), '["Levar duas fotos"]'::jsonb, 'próximos dias');
select ok(public.agenda_da_guilda(pg_temp.g()) #>> '{proximos,0,cadastrado_por}' like '%Ana%', 'com quem cadastrou');
select throws_ok($$select pg_temp.salva('Prova de Artes', 1, p_id => pg_temp.i('hoje'))$$, 'P0001', 'item_ja_passou', 'o que passou não se edita');
select pg_temp.entra('theo');
select is(public.meu_dia() -> 'agenda', '[]'::jsonb, 'o que passou sai do Meu dia');
reset role;
select public.avisar_agenda();
select is((select count(*)::int from public.agenda_escolar where id = pg_temp.i('hoje')), 1, '30 dias: ainda fica');
update public.agenda_escolar set data = data - 1 where id = pg_temp.i('hoje');
select public.avisar_agenda();
select is((select count(*)::int from public.agenda_escolar where id = pg_temp.i('hoje')), 0, 'depois de 30 dias, sai do banco');

-- Dados e exclusão do jogador -------------------------------------------------
set local role authenticated;
select pg_temp.entra('ana');
select is(jsonb_path_query_array(public.dados_do_jogador(pg_temp.lia()), '$.agenda_escolar[*].titulo'), '["Levar duas fotos"]'::jsonb, 'baixar os dados traz a agenda');
select ok(jsonb_path_query_array(public.meus_dados(), '$.acoes[*].acao') ? 'criou_agenda', 'e o que o Guardião cadastrou');
insert into i values ('dois', pg_temp.salva('Festa junina', 9, 'evento', false, array[pg_temp.lia(), pg_temp.theo()]));
select public.excluir_jogador(pg_temp.lia());
select is((select string_agg(titulo, ',') from public.agenda_escolar), 'Festa junina', 'o item só dela sai; o dividido fica com o irmão');
select ok(public.historico_da_guilda(pg_temp.g(), null, 50)::text not like '%tirou “Levar duas fotos”%', 'sem linha no histórico que ninguém fez');

-- Permissões -----------------------------------------------------------------
reset role;
select ok(not has_function_privilege('anon', 'public.agenda_da_guilda(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.avisar_agenda(date)', 'execute')
  and not has_table_privilege('anon', 'public.agenda_escolar', 'select'), 'sem login não lê; a rotina é só do servidor');

select * from finish();
rollback;
