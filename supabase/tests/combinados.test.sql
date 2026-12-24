-- US-B05 · Combinados: 4 critérios, "vale a partir de amanhã", rascunho, pausa, histórico e "Quero conversar".
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(55);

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
delete from public.combinados;
delete from public.novidades;
create function pg_temp.quatro() returns text[] language sql immutable as $$ select array['relacionado', 'respeitoso', 'razoavel', 'util'] $$;
create function pg_temp.c(p text) returns uuid language sql as $$ select id from public.combinados where titulo = p $$;
create function pg_temp.salva(p_titulo text, p_conseq text, p_id uuid default null, p_antes boolean default true, p_criterios text[] default pg_temp.quatro())
returns uuid language sql as $$ select public.salvar_combinado(pg_temp.guilda(), pg_temp.lia(), p_titulo, p_conseq, p_criterios, p_antes, p_id) $$;
create function pg_temp.visto(p text) returns jsonb language sql as $$
  select x from jsonb_array_elements(public.meus_combinados()) x where x ->> 'titulo' = p $$;
create function pg_temp.avisos(p text) returns int language sql as $$ select count(*)::int from public.novidades where tipo::text = p $$;

-- Critérios
select pg_temp.entra('ana');
select throws_ok($$select pg_temp.salva('Tablet', 'Alarme', null, true, array['relacionado', 'respeitoso', 'razoavel'])$$, 'faltam_criterios');
select throws_ok($$select pg_temp.salva('Tablet', 'Alarme', null, true, null)$$, 'faltam_criterios');
select throws_ok($$select pg_temp.salva(' ', 'Alarme')$$, 'combinado_invalido');
select throws_ok($$select pg_temp.salva('Tablet', null)$$, 'consequencia_invalida');
select throws_ok($$select public.salvar_combinado(pg_temp.guilda(), gen_random_uuid(), 'X', 'Y', pg_temp.quatro())$$, 'jogador_invalido');
select pg_temp.entra('fora');
select throws_ok($$select pg_temp.salva('Tablet', 'Alarme')$$, 'sem_permissao');

-- Novo
select pg_temp.entra('ana');
select lives_ok($$select pg_temp.salva('Tablet', 'Alarme 18h50')$$, 'Ana cria');
select pg_temp.salva('Brinquedos', 'Guardamos juntos', null, false);
select is(pg_temp.avisos('combinado_novo'), 2, 'a Lia é avisada dos dois');
select pg_temp.entra('lia');
select is((pg_temp.visto('Tablet') ->> 'ja_vale')::boolean, false, 'mostrar antes: vale amanhã');
select is((pg_temp.visto('Tablet') ->> 'vale_desde')::date, public.hoje_sp() + 1, 'com a data');
select is((pg_temp.visto('Brinquedos') ->> 'ja_vale')::boolean, true, 'sem mostrar antes: vale hoje');
select is(pg_temp.visto('Tablet') ->> 'com', 'Mãe Ana', 'com quem combinou');

-- Editar antes de valer: não há "antes"
select pg_temp.entra('ana');
select pg_temp.salva('Tablet', 'Alarme 18h50!', pg_temp.c('Tablet'));
select pg_temp.entra('lia');
select is((pg_temp.visto('Tablet') ->> 'mudou_hoje')::boolean, false, 'ainda nem valia');

-- Editar
update public.combinados set vale_desde = public.hoje_sp() - 5 where titulo = 'Tablet';
select pg_temp.entra('ana');
select throws_ok($$select pg_temp.salva('Tablet', 'Alarme 18h45', pg_temp.c('Tablet'), true, '{}')$$, 'P0001', 'faltam_criterios', 'editar pede os 4 de novo');
select pg_temp.salva('Tablet', 'Alarme 18h45', pg_temp.c('Tablet'));
select pg_temp.salva('Tablet', 'Alarme 18h40', pg_temp.c('Tablet'));
select pg_temp.entra('lia');
select is((pg_temp.visto('Tablet') ->> 'mudou_hoje')::boolean, true, 'Mudou hoje');
select is(pg_temp.visto('Tablet') -> 'antes' ->> 'consequencia', 'Alarme 18h50!', 'o antes é o que vale hoje, mesmo com duas edições');
select is(pg_temp.visto('Tablet') ->> 'consequencia', 'Alarme 18h40', 'e o depois');
select is((pg_temp.visto('Tablet') ->> 'ja_vale')::boolean, true, 'o de antes continua valendo');
update public.combinados set muda_em = public.hoje_sp() where titulo = 'Tablet';
select is(pg_temp.visto('Tablet') -> 'antes', 'null'::jsonb, 'no dia seguinte o aviso some sozinho');
select throws_ok($$select public.salvar_combinado(pg_temp.guilda(), pg_temp.lia(), 'X', 'Y', pg_temp.quatro())$$, 'P0001', 'nao_autenticado', 'jogador não cria');
select pg_temp.entra('ana');
select throws_ok($$select public.salvar_combinado(pg_temp.guilda(), pg_temp.theo(), 'Tablet', 'Y', pg_temp.quatro(), true, pg_temp.c('Tablet'))$$, 'P0001', 'jogador_invalido', 'não muda de jogador');

-- Quero conversar
select throws_ok($$select public.quero_conversar(pg_temp.c('Tablet'))$$, 'nao_e_jogador');
select pg_temp.entra('theo');
select throws_ok($$select public.quero_conversar(pg_temp.c('Tablet'))$$, 'P0001', 'combinado_nao_encontrado', 'o Theo não pede pelo da Lia');
select pg_temp.entra('lia');
select public.quero_conversar(pg_temp.c('Tablet'));
select lives_ok($$select public.quero_conversar(pg_temp.c('Tablet'))$$, 'pedir de novo não dá erro');
select is((pg_temp.visto('Tablet') ->> 'conversa_pedida')::boolean, true, 'Na próxima reunião');
select is((pg_temp.visto('Tablet') ->> 'ja_vale')::boolean, true, 'continua valendo');
select pg_temp.entra('ana');
select public.manter_combinado(pg_temp.c('Tablet'));
select public.manter_combinado(pg_temp.c('Tablet'));
select is(pg_temp.avisos('combinado_conversado'), 1, 'Manter como está avisa uma vez');
select pg_temp.entra('lia'); select public.quero_conversar(pg_temp.c('Tablet'));
select pg_temp.entra('ana'); select pg_temp.salva('Tablet', 'Alarme 19h', pg_temp.c('Tablet'));
select is((select conversa_em from public.combinados where titulo = 'Tablet'), null, 'editar também responde ao pedido');

-- Pausar
select public.pausar_combinado(pg_temp.c('Brinquedos'));
select public.pausar_combinado(pg_temp.c('Brinquedos'));
select is(pg_temp.avisos('combinado_pausado'), 1, 'pausar avisa uma vez');
select pg_temp.entra('lia');
select is((pg_temp.visto('Brinquedos') ->> 'pausado')::boolean, true, 'aparece pausado');
select throws_ok($$select public.quero_conversar(pg_temp.c('Brinquedos'))$$, 'combinado_pausado');
select pg_temp.entra('ana'); select public.pausar_combinado(pg_temp.c('Brinquedos'), false);
select is((select status::text from public.combinados where titulo = 'Brinquedos'), 'valendo', 'retoma');
select is(pg_temp.avisos('combinado_retomado'), 1, 'e avisa');

-- Rascunho
select lives_ok($$select public.salvar_rascunho(pg_temp.guilda(), pg_temp.lia(), 'Lição')$$, 'rascunho só com o título, sem critérios');
select throws_ok($$select public.pausar_combinado(pg_temp.c('Lição'))$$, 'combinado_nao_encontrado');
select throws_ok($$select public.encerrar_combinado(pg_temp.c('Lição'))$$, 'combinado_nao_encontrado');
select pg_temp.entra('lia');
select is(pg_temp.visto('Lição'), null, 'a Lia não vê o rascunho');
select throws_ok($$select public.quero_conversar(pg_temp.c('Lição'))$$, 'combinado_nao_encontrado');
select pg_temp.entra('ana');
select throws_ok($$select pg_temp.salva('Lição', 'Fazemos juntos', pg_temp.c('Lição'), true, '{util}')$$, 'P0001', 'faltam_criterios', 'ativar pede os 4');
select pg_temp.salva('Lição', 'Fazemos juntos', pg_temp.c('Lição'), false);
select results_eq($$select status::text, vale_desde from public.combinados where titulo = 'Lição'$$, $$values ('valendo', public.hoje_sp() + 1)$$, 'rascunho ativado vale sempre amanhã');
select public.salvar_rascunho(pg_temp.guilda(), pg_temp.lia(), 'Fica', 'x');
select public.descartar_rascunho(pg_temp.c('Fica'));
select is(pg_temp.c('Fica'), null, 'descarta');
select throws_ok($$select public.descartar_rascunho(pg_temp.c('Tablet'))$$, 'P0001', 'combinado_nao_encontrado', 'o que vale não se descarta');

-- Rascunho de mudança: edita o original
select public.salvar_rascunho(pg_temp.guilda(), pg_temp.lia(), 'Brinquedos na caixa', 'Juntos', pg_temp.c('Brinquedos'));
select is((select consequencia from public.combinados where titulo = 'Brinquedos'), 'Guardamos juntos', 'o original segue valendo');
create temp table t_orig as select pg_temp.c('Brinquedos') as id;
select is(pg_temp.salva('Brinquedos na caixa', 'Juntos', pg_temp.c('Brinquedos na caixa')), (select id from t_orig), 'ativar muda o original');
select is((select count(*)::int from public.combinados where status = 'rascunho'), 0, 'e o rascunho some');
select is((select titulo_antes from public.combinados where id = (select id from t_orig)), 'Brinquedos', 'com o antes');

-- Encerrar
select public.salvar_rascunho(pg_temp.guilda(), pg_temp.lia(), 'Outra ideia', 'x', (select id from t_orig));
select public.encerrar_combinado((select id from t_orig));
select results_eq($$select titulo, consequencia, encerrado_por from public.combinados where status = 'encerrado'$$,
  $$values ('Brinquedos', 'Guardamos juntos', 'a0000000-0000-4000-8000-000000000001'::uuid)$$, 'o histórico guarda o que valeu e quem encerrou');
select is((select rascunho_de from public.combinados where titulo = 'Outra ideia'), null, 'o rascunho da mudança vira ideia nova');
select throws_ok($$select pg_temp.salva('X', 'Y', (select id from t_orig))$$, 'P0001', 'combinado_nao_encontrado', 'encerrado não se edita');
select pg_temp.entra('fora');
select throws_ok($$select public.encerrar_combinado(pg_temp.c('Tablet'))$$, 'combinado_nao_encontrado');

-- RLS
grant select on t_orig to authenticated;
set local role authenticated;
select is((select count(*)::int from public.combinados), 0, 'outra guilda não vê');
select pg_temp.entra('lia');
select is((select string_agg(titulo, ',' order by titulo) from public.combinados), 'Lição,Tablet', 'a Lia não vê rascunho nem histórico');
select throws_ok($$delete from public.combinados$$, '42501', null, 'ninguém grava direto');
select pg_temp.entra('ana');
select is((select count(*)::int from public.combinados), 4, 'a Ana vê tudo');
select pg_temp.entra('ninguem');
select is(public.meus_combinados(), null, 'sessão acabada: nulo');
reset role;

select * from finish();
rollback;
