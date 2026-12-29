-- US-J10, US-D02 · Eu escolho (1 de 3) e Eu escolho a ordem.
-- Depende do seed (Ana é a mãe, Lia c0..01, Theo c0..02).
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('fc100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'E1', 'jogadores', 'esc-1'),
  ('fc100000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'E2', 'jogadores', 'esc-2');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('fc100000-0000-4000-8000-000000000001', 'fc200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('fc100000-0000-4000-8000-000000000002', 'fc200000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
insert into auth.users (id, email, email_confirmed_at) values ('fc000000-0000-4000-8000-000000000009', 'outra-esc@teste.dev', now());
delete from public.chefes_semana; delete from public.missoes; delete from public.novidades; delete from public.historico_guilda;
delete from public.ordem_livre;

create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'   then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'outra' then '{"sub":"fc000000-0000-4000-8000-000000000009","role":"authenticated"}'
    when 'lia'   then '{"role":"authenticated","sessao_id":"fc200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated","sessao_id":"fc200000-0000-4000-8000-000000000002"}' end, true) $$;
create function pg_temp.salva(p_titulo text, p_opcoes text[] default null, p_id uuid default null, p_hora time default null,
  p_auto boolean default null, p_conf public.confirmacao_missao default 'na_hora', p_per public.periodo_dia default 'tarde')
returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => pg_temp.g(), p_titulo => p_titulo, p_icone => 'bed', p_jogadores => array[pg_temp.lia()],
    p_periodo => p_per, p_repeticao => 'todo_dia', p_confirmacao => p_conf, p_habilidade => 'estudos', p_moedas => 10,
    p_horario => p_hora, p_etapas => case when p_opcoes is null then '{"Um"}' else '{}' end::text[], p_missao_id => p_id,
    p_autonomia => p_auto, p_opcoes => p_opcoes) $$;
create function pg_temp.tres() returns text[] language sql immutable as $$ select array['Ler um livrinho', ' Regar  as plantas ', 'Montar um quebra-cabeça'] $$;
create temp table m (nome text primary key, id uuid);
grant all on m to authenticated;
create function pg_temp.mid(p text) returns uuid language sql as $$ select id from m where nome = p $$;
create function pg_temp.hoje(p text) returns uuid language sql as $$
  select o.id from public.missoes_dia o where o.missao_id = pg_temp.mid(p) and o.data = public.hoje_sp() and o.jogador_id = pg_temp.lia() $$;
create function pg_temp.v(p text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.meu_dia() -> 'missoes') x where (x ->> 'id')::uuid = pg_temp.hoje(p) $$;
create function pg_temp.titulos(p text) returns text language sql as $$
  select string_agg(x ->> 'titulo', ', ' order by n) from jsonb_array_elements(public.meu_dia() -> 'missoes') with ordinality t(x, n) where x ->> 'periodo' = p $$;

set local role authenticated;
select pg_temp.entra('ana');

-- Cadastro -------------------------------------------------------------------
insert into m values ('esc', pg_temp.salva(null, pg_temp.tres()));
select results_eq($$select titulo, icone, opcoes, etapas from public.missoes where id = pg_temp.mid('esc')$$,
  $$values ('Eu escolho', 'choice', array['Ler um livrinho', 'Regar as plantas', 'Montar um quebra-cabeça'], '{}'::text[])$$, 'as 3 opções fazem a missão');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('esc') and data = public.hoje_sp()), 1, 'conta como 1 missão no dia');
select throws_ok($$select pg_temp.salva(null, '{"Ler","Regar"}')$$, 'P0001', 'opcoes_invalidas', 'só 2 opções');
select throws_ok($$select pg_temp.salva(null, '{"Ler","ler ","Regar"}')$$, 'P0001', 'opcoes_invalidas', 'opções iguais');
select throws_ok($$select pg_temp.salva(null, '{"Ler","","Regar"}')$$, 'P0001', 'opcoes_invalidas', 'opção vazia');
select throws_ok($$select pg_temp.salva(null, array['Ler', 'Regar', repeat('a', 61)])$$, 'P0001', 'opcoes_invalidas', 'opção longa');
select throws_ok($$select pg_temp.salva(null)$$, 'P0001', 'titulo_invalido', 'missão comum continua pedindo nome');
select throws_ok($$select pg_temp.salva(null, pg_temp.tres(), p_auto => true)$$, 'P0001', 'autonomia_invalida', 'não vira autonomia');

-- Ícones das opções ----------------------------------------------------------
select is((select opcoes_icones from public.missoes where id = pg_temp.mid('esc')), '{book,book,book}'::text[], 'sem dizer, o livro nas 3');
create function pg_temp.icones(p_icones text[], p_opcoes text[] default null) returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => pg_temp.g(), p_titulo => null, p_icone => null, p_jogadores => array[pg_temp.lia()],
    p_periodo => 'tarde', p_repeticao => 'todo_dia', p_habilidade => 'estudos', p_moedas => 10,
    p_missao_id => pg_temp.mid('esc'), p_opcoes => p_opcoes, p_opcoes_icones => p_icones) $$;
select pg_temp.icones('{book, plant ,plant}');
select results_eq($$select icone, opcoes_icones, cardinality(opcoes) from public.missoes where id = pg_temp.mid('esc')$$,
  $$values ('choice', '{book,plant,plant}'::text[], 3)$$, 'um ícone por opção, pode repetir; na lista continua o de lista');
select pg_temp.icones(null, array['Ler um livrinho', 'Regar as plantas', 'Montar um quebra-cabeça']);
select is((select opcoes_icones from public.missoes where id = pg_temp.mid('esc')), '{book,plant,plant}'::text[], 'editar sem falar dos ícones mantém');
select throws_ok($$select pg_temp.icones('{book,plant}')$$, 'P0001', 'icone_invalido', 'falta um ícone');
select throws_ok($$select pg_temp.icones('{book,plant,""}')$$, 'P0001', 'icone_invalido', 'ícone vazio');
select throws_ok($$select pg_temp.icones(array['book', null, 'plant'])$$, 'P0001', 'icone_invalido', 'ícone nulo');

-- Escolher -------------------------------------------------------------------
select throws_ok($$select public.escolher_opcao(pg_temp.hoje('esc'), 1)$$, 'P0001', 'nao_e_jogador', 'quem escolhe é o jogador');
select pg_temp.entra('theo');
create temp table ids as select null::uuid as id;
grant all on ids to authenticated;
reset role; update ids set id = pg_temp.hoje('esc'); set local role authenticated;
select throws_ok($$select public.escolher_opcao((select id from ids), 1)$$, 'P0001', 'ocorrencia_nao_encontrada', 'nem o irmão');
select pg_temp.entra('lia');
select is(pg_temp.v('esc') -> 'opcoes', '["Ler um livrinho", "Regar as plantas", "Montar um quebra-cabeça"]'::jsonb, 'Meu dia traz as opções');
select is(pg_temp.v('esc') -> 'escolha', 'null'::jsonb, 'ainda sem escolha');
select is(pg_temp.v('esc') -> 'opcoes_icones', '["book", "plant", "plant"]'::jsonb, 'e os ícones, na mesma ordem');
select is(pg_temp.v('esc') ->> 'icone', 'choice', 'antes de escolher, o ícone de lista');
select throws_ok($$select public.concluir_missao(pg_temp.hoje('esc'))$$, 'P0001', 'escolha_obrigatoria', 'não termina sem escolher');
select throws_ok($$select public.escolher_opcao(pg_temp.hoje('esc'), 4)$$, 'P0001', 'escolha_invalida', 'opção que não existe');
select throws_ok($$select public.escolher_opcao(pg_temp.hoje('esc'), null)$$, 'P0001', 'escolha_invalida', 'sem opção');
select throws_ok($$select public.escolher_opcao((select id from public.missoes_dia where missao_id = pg_temp.mid('esc') and data > public.hoje_sp() limit 1), 1)$$,
  'P0001', 'missao_futura', 'só no dia') where exists (select 1 from public.missoes_dia where missao_id = pg_temp.mid('esc') and data > public.hoje_sp());
select public.escolher_opcao(pg_temp.hoje('esc'), 1);
select public.escolher_opcao(pg_temp.hoje('esc'), 2);
select results_eq($$select pg_temp.v('esc') ->> 'titulo', (pg_temp.v('esc') ->> 'escolha')::int, pg_temp.v('esc') ->> 'icone'$$, $$values ('Regar as plantas', 2, 'plant')$$,
  'a escolhida vira a missão, com o ícone dela; dá para trocar até fazer');
select is(public.concluir_missao(pg_temp.hoje('esc')), 'concluida', 'termina');
select throws_ok($$select public.escolher_opcao(pg_temp.hoje('esc'), 1)$$, 'P0001', 'missao_nao_pendente', 'depois de feita, não troca');
select is((select count(*)::int from public.lancamentos_xp where ocorrencia_id = pg_temp.hoje('esc')), 1, 'pontos uma vez só');
select is((select distinct titulo from public.missoes_dia where missao_id = pg_temp.mid('esc') and data > public.hoje_sp()), 'Eu escolho', 'nos outros dias, escolhe de novo')
  where exists (select 1 from public.missoes_dia where missao_id = pg_temp.mid('esc') and data > public.hoje_sp());

-- Editar ---------------------------------------------------------------------
select pg_temp.entra('ana');
insert into m values ('ed', pg_temp.salva(null, pg_temp.tres()));
select pg_temp.salva(null, null, pg_temp.mid('ed'), '15:00');
select is((select cardinality(opcoes) from public.missoes where id = pg_temp.mid('ed')), 3, 'editar sem falar das opções mantém');
select pg_temp.salva('Ler', '{}', pg_temp.mid('ed'));
select results_eq($$select titulo, icone, opcoes, opcoes_icones from public.missoes where id = pg_temp.mid('ed')$$, $$values ('Ler', 'bed', '{}'::text[], '{}'::text[])$$, 'vazio volta a ser missão comum');
select pg_temp.salva('Ler', null, pg_temp.mid('ed'), p_auto => true);
select pg_temp.salva(null, pg_temp.tres(), pg_temp.mid('ed'));
select is((select count(*)::int from public.ja_sei_fazer(pg_temp.lia())), 0, 'virou Eu escolho: sai da autonomia');
select is((select count(*)::int from public.sem_ajuda_da_missao(pg_temp.mid('ed'))), 0, 'e não tem Quase lá');
select public.remover_missao(pg_temp.mid('ed'));

-- Dica só para a mesma opção ----------------------------------------------------
insert into m values ('prova', pg_temp.salva(null, pg_temp.tres(), p_conf => 'guardiao'));
reset role;
insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas, status, escolha,
                                feita_em, contou_em, devolvido_em, recado_devolucao)
values (pg_temp.g(), pg_temp.mid('prova'), pg_temp.lia(), public.hoje_sp() - 2, 'Ler um livrinho', 'choice', 'estudos', 'tarde', 'guardiao', 10, 10,
        'devolvida', 1, now() - interval '2 days', public.hoje_sp() - 2, now() - interval '2 days', 'Conte o nome do livro');
set local role authenticated;
select pg_temp.entra('lia');
select is(pg_temp.v('prova') -> 'dica', 'null'::jsonb, 'antes de escolher, sem dica');
select public.escolher_opcao(pg_temp.hoje('prova'), 2);
select is(pg_temp.v('prova') -> 'dica', 'null'::jsonb, 'dica de ler não aparece ao regar');
select public.escolher_opcao(pg_temp.hoje('prova'), 1);
select is(pg_temp.v('prova') #>> '{dica,texto}', 'Conte o nome do livro', 'e aparece ao ler');
select public.concluir_missao(pg_temp.hoje('prova'));
select pg_temp.entra('ana');
select public.devolver_missao(pg_temp.hoje('prova'), 'De novo');
select pg_temp.entra('lia');
select is(pg_temp.v('prova') -> 'opcoes', '[]'::jsonb, 'devolvida: refaz a mesma, sem escolher outra');
select is(pg_temp.v('prova') ->> 'icone', 'book', 'e continua com o ícone da opção');
select is(public.concluir_missao(pg_temp.hoje('prova')), 'aguardando', 'e refaz normalmente');

-- Ajuda por opção ----------------------------------------------------------------
select pg_temp.entra('ana');
insert into m values ('aju', pg_temp.salva(null, pg_temp.tres()));
select pg_temp.entra('lia');
select public.escolher_opcao(pg_temp.hoje('aju'), 1);
select public.pedir_ajuda(pg_temp.hoje('aju'), 'nao_sei_fazer');
select is(pg_temp.v('aju') #> '{ajuda,esperando}', 'true'::jsonb, 'esperando ajuda na opção escolhida');
select public.escolher_opcao(pg_temp.hoje('aju'), 2);
select is(pg_temp.v('aju') -> 'ajuda', 'null'::jsonb, 'trocou de opção: a nova não espera ajuda');
select public.pedir_ajuda(pg_temp.hoje('aju'), 'nao_acho');
select public.pedir_ajuda(pg_temp.hoje('aju'), 'muito_dificil');
select results_eq($$select escolha::int, motivo::text from public.pedidos_ajuda where ocorrencia_id = pg_temp.hoje('aju') order by 1$$,
  $$values (1, 'nao_sei_fazer'), (2, 'muito_dificil')$$, 'um pedido por opção, sem apagar o outro');
select pg_temp.entra('ana');
select is((select string_agg(x ->> 'titulo', ', ' order by x ->> 'titulo') from jsonb_array_elements(public.alertas_da_guilda(pg_temp.g()) -> 'precisa') x
            where x ->> 'titulo' ~ 'livrinho|plantas'), 'Lia pediu ajuda em Ler um livrinho, Lia pediu ajuda em Regar as plantas', 'o Guardião vê os dois');
select public.responder_ajuda((select id from public.pedidos_ajuda where ocorrencia_id = pg_temp.hoje('aju') and escolha = 1), 'Leia comigo');
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text like '%ajuda de Lia em “Ler um livrinho”%', 'o histórico cita a opção certa');
select pg_temp.entra('lia');
select is(pg_temp.v('aju') #>> '{ajuda,resposta}', null, 'a resposta da outra opção não aparece');
select public.escolher_opcao(pg_temp.hoje('aju'), 1);
select is(pg_temp.v('aju') #>> '{ajuda,resposta}', 'Leia comigo', 'e aparece ao voltar para ela');

-- Mudar a ordem ----------------------------------------------------------------
select pg_temp.entra('ana');
insert into m values ('n1', pg_temp.salva('Brinquedos', null, null, '19:00', p_per => 'noite')), ('n2', pg_temp.salva('Banho', null, null, '19:30', p_per => 'noite')),
                     ('n3', pg_temp.salva('Pijama', null, null, '20:00', p_per => 'noite'));
select pg_temp.entra('lia');
select is(pg_temp.titulos('noite'), 'Brinquedos, Banho, Pijama', 'ordem do Guardião');
select is(public.meu_dia() -> 'pode_ordenar', '[]'::jsonb, 'sem liberar, sem o link');
select throws_ok($$select public.mudar_ordem('noite', array[pg_temp.hoje('n2')])$$, 'P0001', 'ordem_nao_liberada', 'nem a função');
select throws_ok($$select public.salvar_ordem_livre(pg_temp.g(), 'noite', array[pg_temp.lia()])$$, 'P0001', null, 'jogador não se libera');
select pg_temp.entra('outra');
select throws_ok($$select public.salvar_ordem_livre(pg_temp.g(), 'noite', array[pg_temp.lia()])$$, 'P0001', 'sem_permissao', 'nem outra guilda');
select pg_temp.entra('ana');
select throws_ok($$select public.salvar_ordem_livre(pg_temp.g(), 'noite', array[gen_random_uuid()])$$, 'P0001', 'jogadores_invalidos', 'jogador de fora');
select public.salvar_ordem_livre(pg_temp.g(), 'noite', array[pg_temp.lia(), pg_temp.theo()]);
select public.salvar_ordem_livre(pg_temp.g(), 'tarde', array[pg_temp.lia()]);
select pg_temp.entra('lia');
select is(public.meu_dia() -> 'pode_ordenar', '["noite"]'::jsonb, 'noite liberada; a tarde já começou');
select throws_ok($$select public.mudar_ordem('tarde', array[pg_temp.hoje('prova')])$$, 'P0001', 'periodo_comecou', 'período começado não muda');
select throws_ok($$select public.mudar_ordem('noite', array[gen_random_uuid(), pg_temp.hoje('prova')])$$, 'P0001', 'ordem_invalida', 'missões de outro período');
select public.mudar_ordem('noite', array[pg_temp.hoje('n3'), gen_random_uuid(), pg_temp.hoje('n1'), pg_temp.hoje('n3')]);
select is(pg_temp.titulos('noite'), 'Pijama, Brinquedos, Banho', 'a ordem do jogador; a que faltou vai para o fim');
select is(public.meu_dia() -> 'pode_ordenar', '["noite"]'::jsonb, 'dá para mudar de novo até começar');
select public.mudar_ordem('noite', array[pg_temp.hoje('n2'), pg_temp.hoje('n1'), pg_temp.hoje('n3')]);
select public.concluir_missao(pg_temp.hoje('n2'));
select is(public.meu_dia() -> 'pode_ordenar', '[]'::jsonb, 'o link some quando faz a primeira');
select is(pg_temp.titulos('noite'), 'Banho, Brinquedos, Pijama', 'e a ordem continua');
select pg_temp.entra('theo');
select is((select count(*)::int from public.ordem_do_dia), 0, 'cada um vê só a sua');
reset role;
update public.ordem_do_dia set data = data - 1;
set local role authenticated;
select pg_temp.entra('lia');
select is(pg_temp.titulos('noite'), 'Brinquedos, Banho, Pijama', 'no dia seguinte, volta a ordem do Guardião');
select pg_temp.entra('ana');
select public.salvar_ordem_livre(pg_temp.g(), 'noite', array[pg_temp.theo()]);
select is((select array_agg(jogador_id) from public.ordem_livre where periodo = 'noite'), array[pg_temp.theo()], 'a lista troca quem pode');

-- Histórico, dados e permissões ---------------------------------------------------
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text like '%deixou Lia escolher a ordem das missões da noite%', 'histórico: liberou');
select ok(public.historico_da_guilda(pg_temp.g(), null, 100)::text like '%voltou a definir a ordem das missões da noite de Lia%', 'histórico: voltou');
select is(public.dados_do_jogador(pg_temp.lia()) -> 'escolhe_a_ordem', '["tarde"]'::jsonb, 'baixar os dados');
select public.excluir_jogador(pg_temp.theo());
select is((select count(*)::int from public.ordem_livre where jogador_id = pg_temp.theo()), 0, 'excluir o jogador leva a liberação');
select throws_ok($$delete from public.ordem_livre$$, '42501', null, 'o cliente não grava direto');
reset role;
select ok(not has_function_privilege('anon', 'public.escolher_opcao(uuid, int)', 'execute')
  and not has_function_privilege('anon', 'public.mudar_ordem(public.periodo_dia, uuid[])', 'execute'), 'sem login, nada');

select * from finish();
rollback;
