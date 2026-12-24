-- US-B03 · Cadastro de missões pelo Guardião: criar, editar (vale daqui para frente) e remover (nada é tirado).
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01, Theo c0..02).
begin;
select plan(32);

-- Sessões da Lia e do Theo (US-B07): o passe leva só o sessao_id, sem sub.
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

-- ---------------------------------------------------------------------------
-- Preparação (como postgres): Guilda Martins e helpers
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data)
values ('e0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
        'bruno@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000001', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000001');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'pai');
insert into public.jogadores (id, guilda_id, nome, faixa_idade)
values ('c0000000-0000-4000-8000-0000000000f1', 'f0000000-0000-4000-8000-000000000001', 'Davi', '9_10');

create temp table m (nome text primary key, id uuid not null) on commit drop;
grant all on m to authenticated;

create function pg_temp.mid(p text) returns uuid language sql as $$ select id from m where nome = p $$;
create function pg_temp.seg() returns date language sql as $$ select public.inicio_semana(public.hoje_sp()) $$;
create function pg_temp.como(p_sub text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', p_sub, 'role', 'authenticated')::text, true);
$$;

set local role authenticated;

-- ---------------------------------------------------------------------------
-- Criar
-- ---------------------------------------------------------------------------
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana

insert into m values ('Cama', public.salvar_missao(
  p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'Arrumar a cama', p_icone => 'bed',
  p_jogadores => array['c0000000-0000-4000-8000-000000000001']::uuid[], p_periodo => 'manha', p_repeticao => 'todo_dia'));

select ok(pg_temp.mid('Cama') is not null, 'salvar_missao devolve o id');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Cama')),
          (pg_temp.seg() + 6 - public.hoje_sp() + 1)::int, 'criar gera de hoje até domingo');
select results_eq($$select moedas, xp, confirmacao::text, habilidade from public.missoes_dia
                    where missao_id = pg_temp.mid('Cama') limit 1$$,
  $$values (5, 10, 'na_hora', 'cuidado')$$, 'padrões: 5 moedas, fácil (10 XP), conta na hora, cuidado');

-- ---------------------------------------------------------------------------
-- Erros
-- ---------------------------------------------------------------------------
create function pg_temp.salvar(p_jogadores uuid[] default array['c0000000-0000-4000-8000-000000000001']::uuid[],
  p_titulo text default 'X', p_repeticao public.repeticao_missao default 'todo_dia',
  p_dias smallint[] default null, p_data date default null, p_etapas text[] default '{}',
  p_moedas int default 5, p_habilidade text default 'cuidado', p_minutos int default null,
  p_icone text default 'bed')
returns uuid language sql as $$
  select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => p_titulo,
    p_icone => p_icone, p_jogadores => p_jogadores, p_periodo => 'manha', p_repeticao => p_repeticao,
    p_dias_semana => p_dias, p_data_unica => p_data, p_etapas => p_etapas, p_moedas => p_moedas,
    p_habilidade => p_habilidade, p_minutos => p_minutos);
$$;

select throws_ok($$select pg_temp.salvar(p_jogadores => array['c0000000-0000-4000-8000-0000000000f1']::uuid[])$$,
  'P0001', 'jogadores_invalidos', 'jogador de outra guilda é recusado');
select throws_ok($$select pg_temp.salvar(p_jogadores => '{}')$$, 'P0001', 'jogadores_invalidos', 'sem jogadores é recusado');
select throws_ok($$select pg_temp.salvar(p_titulo => '   ')$$, 'P0001', 'titulo_invalido', 'título vazio é recusado');
select throws_ok($$select pg_temp.salvar(p_icone => '')$$, 'P0001', 'icone_invalido', 'ícone vazio é recusado');
select throws_ok($$select pg_temp.salvar(p_repeticao => 'dias_semana')$$, 'P0001', 'repeticao_invalida',
  'dias_semana sem dias é recusado');
select throws_ok($$select pg_temp.salvar(p_repeticao => 'uma_vez', p_data => public.hoje_sp() - 1)$$,
  'P0001', 'repeticao_invalida', 'uma_vez no passado é recusado');
select throws_ok($$select pg_temp.salvar(p_etapas => '{a,b,c,d,e,f,g}')$$, 'P0001', 'etapas_invalidas',
  '7 etapas é recusado');
select throws_ok($$select pg_temp.salvar(p_moedas => -1)$$, 'P0001', 'moedas_invalidas', 'moedas negativas é recusado');
select throws_ok($$select pg_temp.salvar(p_habilidade => 'xx')$$, 'P0001', 'habilidade_invalida',
  'habilidade inexistente é recusada');
select throws_ok($$select pg_temp.salvar(p_minutos => 0)$$, 'P0001', 'minutos_invalidos', '0 minutos é recusado');

select pg_temp.como('e0000000-0000-4000-8000-000000000001');  -- Bruno (Martins)
select throws_ok($$select pg_temp.salvar()$$, 'P0001', 'sem_permissao', 'Guardião de outra guilda não cria na Souza');

select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);
select throws_ok($$select pg_temp.salvar()$$, 'P0001', 'nao_autenticado', 'jogador não cria missão');

-- ---------------------------------------------------------------------------
-- Editar: vale daqui para frente
-- ---------------------------------------------------------------------------
reset role;
update public.missoes_dia set status = 'concluida', feita_em = now()
 where missao_id = pg_temp.mid('Cama') and data = public.hoje_sp();
insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id)
select guilda_id, jogador_id, moedas, 'missao', id from public.missoes_dia
 where missao_id = pg_temp.mid('Cama') and data = public.hoje_sp();
insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo, confirmacao, xp, moedas)
values ('b0000000-0000-4000-8000-000000000001', pg_temp.mid('Cama'), 'c0000000-0000-4000-8000-000000000001',
        public.hoje_sp() - 1, 'Arrumar a cama', 'bed', 'cuidado', 'manha', 'na_hora', 10, 5);
set local role authenticated;

select pg_temp.como('a0000000-0000-4000-8000-000000000002');  -- Carlos
select is(public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'Arrumar a cama',
  p_icone => 'bed', p_jogadores => array['c0000000-0000-4000-8000-000000000001']::uuid[], p_periodo => 'manha',
  p_repeticao => 'todo_dia', p_moedas => 8, p_dificuldade => 'media', p_missao_id => pg_temp.mid('Cama')),
  pg_temp.mid('Cama'), 'editar devolve o mesmo id');
select is_empty($$select 1 from public.missoes_dia where missao_id = pg_temp.mid('Cama') and data >= public.hoje_sp()
                  and status = 'pendente' and (moedas <> 8 or xp <> 15)$$,
  'pendentes de hoje em diante ficam com os valores novos');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Cama')
           and data > public.hoje_sp() and status = 'pendente'),
          (pg_temp.seg() + 6 - public.hoje_sp())::int, 'pendentes futuras foram geradas de novo');
select results_eq($$select moedas from public.missoes_dia where missao_id = pg_temp.mid('Cama')
                    and (status = 'concluida' or data < public.hoje_sp()) order by data$$,
  $$values (5), (5)$$, 'a concluída de hoje e a pendente de ontem mantêm os valores antigos');
select is((select atualizado_por from public.missoes where id = pg_temp.mid('Cama')),
          'a0000000-0000-4000-8000-000000000002'::uuid, 'atualizado_por registra Carlos');

-- Troca a Lia pelo Theo
select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'Arrumar a cama',
  p_icone => 'bed', p_jogadores => array['c0000000-0000-4000-8000-000000000002']::uuid[], p_periodo => 'manha',
  p_repeticao => 'todo_dia', p_moedas => 8, p_dificuldade => 'media', p_missao_id => pg_temp.mid('Cama'));
select is_empty($$select 1 from public.missoes_dia where missao_id = pg_temp.mid('Cama') and status = 'pendente'
                  and data >= public.hoje_sp() and jogador_id = 'c0000000-0000-4000-8000-000000000001'$$,
  'pendentes futuras da Lia saem quando ela sai da missão');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Cama')
           and jogador_id = 'c0000000-0000-4000-8000-000000000002'),
          (pg_temp.seg() + 6 - public.hoje_sp() + 1)::int, 'Theo ganha as ocorrências de hoje até domingo');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Cama')
           and jogador_id = 'c0000000-0000-4000-8000-000000000001' and data = public.hoje_sp() - 1), 1,
  'a pendente de ontem da Lia continua');

-- ---------------------------------------------------------------------------
-- Janela: semana seguinte já gerada
-- ---------------------------------------------------------------------------
reset role;
insert into public.semanas_geradas (semana) values (pg_temp.seg() + 7);
set local role authenticated;
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana
insert into m values ('Livro', pg_temp.salvar(p_titulo => 'Ler'));
select is((select max(data) from public.missoes_dia where missao_id = pg_temp.mid('Livro')), pg_temp.seg() + 13,
  'com a semana seguinte gerada, criar cobre a semana seguinte');
select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001', p_titulo => 'Ler mais',
  p_icone => 'book', p_jogadores => array['c0000000-0000-4000-8000-000000000001']::uuid[], p_periodo => 'noite',
  p_repeticao => 'todo_dia', p_missao_id => pg_temp.mid('Livro'));
select is((select max(data) from public.missoes_dia where missao_id = pg_temp.mid('Livro')), pg_temp.seg() + 13,
  'editar no domingo à noite refaz a semana seguinte, não apaga');

-- ---------------------------------------------------------------------------
-- Remover: nada é tirado
-- ---------------------------------------------------------------------------
select public.remover_missao(pg_temp.mid('Cama'));
select is_empty($$select 1 from public.missoes_dia where missao_id = pg_temp.mid('Cama')
                  and status = 'pendente' and data >= public.hoje_sp()$$, 'remover apaga as pendentes de hoje em diante');
select is((select count(*)::int from public.missoes_dia where missao_id = pg_temp.mid('Cama')
           and (status = 'concluida' or data < public.hoje_sp())), 2,
  'a concluída e a pendente de ontem ficam no histórico');
select ok((select removida_em is not null from public.missoes where id = pg_temp.mid('Cama')), 'removida_em preenchido');
select is((select count(*)::int from public.lancamentos_moedas
           where ocorrencia_id in (select id from public.missoes_dia where missao_id = pg_temp.mid('Cama'))), 1,
  'remover não tira moedas ganhas');
select throws_ok($$select public.remover_missao(pg_temp.mid('Cama'))$$, 'P0001', 'missao_nao_encontrada',
  'remover de novo: missão não encontrada');
select throws_ok($$select public.salvar_missao(p_guilda_id => 'b0000000-0000-4000-8000-000000000001',
  p_titulo => 'Volta', p_icone => 'bed', p_jogadores => array['c0000000-0000-4000-8000-000000000001']::uuid[],
  p_periodo => 'manha', p_repeticao => 'todo_dia', p_missao_id => pg_temp.mid('Cama'))$$,
  'P0001', 'missao_nao_encontrada', 'editar missão removida não reativa');

select pg_temp.como('e0000000-0000-4000-8000-000000000001');  -- Bruno
select throws_ok($$select public.remover_missao(pg_temp.mid('Livro'))$$, 'P0001', 'missao_nao_encontrada',
  'Guardião de outra guilda não remove missão da Souza');

select * from finish();
rollback;
