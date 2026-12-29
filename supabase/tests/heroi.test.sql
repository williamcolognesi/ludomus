-- US-J06 · Herói: acessórios com estrelas e visual Fofo ou Radical.
-- Depende do seed (Ana é a mãe, Lia c0..01 fofo, Theo c0..02 radical).
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('fd100000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'E1', 'jogadores', 'her-1'),
  ('fd100000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'E2', 'jogadores', 'her-2');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('fd100000-0000-4000-8000-000000000001', 'fd200000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('fd100000-0000-4000-8000-000000000002', 'fd200000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');
insert into auth.users (id, email, email_confirmed_at) values ('fd000000-0000-4000-8000-000000000009', 'outra-her@teste.dev', now());
delete from public.lancamentos_estrelas; delete from public.lancamentos_xp; delete from public.chefes_semana;
delete from public.missoes; delete from public.historico_guilda;

create function pg_temp.lia() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.theo() returns uuid language sql immutable as $$ select 'c0000000-0000-4000-8000-000000000002'::uuid $$;
create function pg_temp.g() returns uuid language sql immutable as $$ select 'b0000000-0000-4000-8000-000000000001'::uuid $$;
create function pg_temp.entra(p text) returns void language sql as $$
  select set_config('request.jwt.claims', case p
    when 'ana'   then '{"sub":"a0000000-0000-4000-8000-000000000001","role":"authenticated"}'
    when 'outra' then '{"sub":"fd000000-0000-4000-8000-000000000009","role":"authenticated"}'
    when 'lia'   then '{"role":"authenticated","sessao_id":"fd200000-0000-4000-8000-000000000001"}'
    else '{"role":"authenticated","sessao_id":"fd200000-0000-4000-8000-000000000002"}' end, true) $$;
-- Estrelas ganhas em dias passados, e XP somado.
create function pg_temp.ganha(p uuid, p_estrelas int, p_xp int) returns void language sql security definer as $$
  insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data)
  select pg_temp.g(), p, 1, 'dia', coalesce((select min(data) from public.lancamentos_estrelas where jogador_id = p), public.hoje_sp()) - n
    from generate_series(1, p_estrelas) n;
  insert into public.lancamentos_xp as l (guilda_id, jogador_id, habilidade, xp) select pg_temp.g(), p, 'estudos', p_xp where p_xp > 0
  on conflict (jogador_id, habilidade) where ocorrencia_id is null do update set xp = l.xp + excluded.xp $$;
create function pg_temp.estado(p text) returns text language sql as $$
  select x ->> 'estado' from jsonb_array_elements(public.meu_heroi() -> 'itens') x where x ->> 'codigo' = p $$;
grant execute on all functions in schema pg_temp to authenticated;

-- Catálogo -------------------------------------------------------------------
select results_eq($$select nivel::int, preco::int from public.itens_heroi where raro order by nivel$$,
  $$values (7, 25), (8, 30), (9, 35), (10, 40), (11, 45), (12, 50)$$, 'raros do nível 7 ao 12, de 25 a 50');
select results_eq($$select count(*) filter (where raro and nome_radical is not null)::int, count(*) filter (where raro and nome_fofo is not null)::int,
    count(*) filter (where not raro and nome_fofo is not null)::int, count(*) filter (where not raro and nome_radical is not null)::int from public.itens_heroi$$,
  $$values (5, 6, 6, 6)$$, 'a gravata é só do Fofo; 6 comuns em cada visual');

set local role authenticated;
-- Jogador novo ---------------------------------------------------------------
select pg_temp.entra('lia');
select is(public.meu_heroi() - 'itens', '{"estilo": "fofo", "nome": "Faísca", "estrelas": 0, "novo": true,
  "nivel": {"numero": 1, "titulo": "Aprendiz", "xp": 0, "xp_do_proximo": 100},
  "proximo": {"nivel": 2, "faltam": 100, "libera": "o chapéu de festa"}}'::jsonb, 'herói novo');
select is(jsonb_array_length(public.meu_heroi() -> 'itens'), 12, '12 itens no Fofo');
select is(pg_temp.estado('laco'), 'sem_estrelas', 'nível certo, faltam estrelas');
select is(pg_temp.estado('coroa'), 'bloqueado', 'libera no nível 5');
select is(pg_temp.estado('skate'), null, 'skate é do Radical');
select throws_ok($$select public.comprar_item('laco')$$, 'P0001', 'sem_estrelas', 'sem estrelas não compra');

-- Comprar --------------------------------------------------------------------
select pg_temp.ganha(pg_temp.lia(), 13, 920);
select is(public.meu_heroi() -> 'proximo', '{"nivel": 5, "faltam": 80, "libera": "a coroa"}'::jsonb, 'faltam 80 XP para a coroa');
select is(public.meu_heroi() -> 'novo', 'false'::jsonb, 'já ganhou estrela');
select is(pg_temp.estado('laco'), 'disponivel', 'pode trocar');
select is(public.comprar_item('laco'), 9, 'custa 4: sobram 9');
select is(pg_temp.estado('laco'), 'usando', 'já vai para o herói');
select is(public.comprar_item('laco'), 9, 'tocar de novo não cobra');
select is((select count(*)::int from public.lancamentos_estrelas where item = 'laco'), 1, 'uma linha no extrato');
select throws_ok($$select public.comprar_item('cachecol')$$, 'P0001', 'sem_estrelas', 'faltou 1 estrela');
select throws_ok($$select public.comprar_item('coroa')$$, 'P0001', 'item_bloqueado', 'nível 5 antes');
select throws_ok($$select public.comprar_item('skate')$$, 'P0001', 'item_nao_encontrado', 'item do outro visual');
select throws_ok($$select public.comprar_item('nada')$$, 'P0001', 'item_nao_encontrado', 'item que não existe');
select throws_ok($$select public.comprar_item(null)$$, 'P0001', 'item_nao_encontrado', 'sem item');
select is(public.saldo_estrelas(pg_temp.lia()), 9, 'erro não gasta nada');
select is(public.meu_dia() -> 'heroi', '{"estilo": "fofo", "usando": ["laco"]}'::jsonb, 'Meu dia mostra o laço');
select is(public.meu_dia() -> 'estrelas', '9'::jsonb, 'e o saldo novo');

-- Usar e tirar ---------------------------------------------------------------
select public.comprar_item('chapeu_festa');
select is(public.meu_dia() #> '{heroi,usando}', '["chapeu_festa"]'::jsonb, 'um por lugar: o chapéu tira o laço');
select is(pg_temp.estado('laco'), 'guardado', 'que continua dele');
select public.usar_item('laco', true);
select is(public.meu_dia() #> '{heroi,usando}', '["laco"]'::jsonb, 'colocou o laço de volta sem pagar, e o chapéu saiu');
select public.usar_item('laco', false);
select is(public.meu_dia() #> '{heroi,usando}', '[]'::jsonb, 'dá para tirar tudo');
select public.usar_item('laco', true);
select throws_ok($$select public.usar_item('coroa', true)$$, 'P0001', 'item_nao_encontrado', 'só usa o que tem');

-- Visual ---------------------------------------------------------------------
select public.trocar_visual('radical');
select is(public.meu_heroi() ->> 'nome', 'Brasa', 'virou Brasa');
select is(public.meu_heroi() #>> '{nivel,titulo}', 'Aventureiro', 'nível e título não mudam');
select is(public.meu_heroi() #>> '{proximo,libera}', 'o skate', 'libera o item do visual');
select is(jsonb_array_length(public.meu_heroi() -> 'itens'), 11, '11 itens no Radical');
select is(public.meu_dia() #> '{heroi,usando}', '[]'::jsonb, 'o laço fica guardado');
select public.trocar_visual('fofo');
select is(public.meu_dia() #> '{heroi,usando}', '["laco"]'::jsonb, 'e volta como estava');
select throws_ok($$select public.trocar_visual(null)$$, 'P0001', 'visual_invalido', 'sem visual');

-- Raros ----------------------------------------------------------------------
select pg_temp.ganha(pg_temp.lia(), 100, 5700);
select is(public.meu_heroi() #>> '{nivel,numero}', '12', 'nível 12');
select is(public.meu_heroi() #> '{proximo,libera}', 'null'::jsonb, 'depois do 12 não há item novo');
select is(public.comprar_item('oculos_raros'), 78, 'óculos raros por 25');
select is(public.meu_dia() #> '{heroi,usando}', '["laco", "oculos_raros"]'::jsonb, 'lugares diferentes ficam juntos');
select is(pg_temp.estado('gravata'), 'disponivel', 'gravata no Fofo');
select public.trocar_visual('radical');
select is(pg_temp.estado('oculos_raros'), 'usando', 'raro vale nos dois visuais');
select is((select x ->> 'nome' from jsonb_array_elements(public.meu_heroi() -> 'itens') x where x ->> 'codigo' = 'oculos_raros'), 'Óculos neon', 'com o nome do visual');
select throws_ok($$select public.comprar_item('gravata')$$, 'P0001', 'item_nao_encontrado', 'gravata não existe no Radical');

select public.comprar_item('bone');
select is(public.meu_dia() #> '{heroi,usando}', '["bone", "oculos_raros"]'::jsonb, 'boné no Radical');
select public.trocar_visual('fofo');
select is(public.meu_dia() #> '{heroi,usando}', '["laco", "oculos_raros"]'::jsonb, 'o boné não tira o laço do outro visual');
select public.trocar_visual('radical');
select public.comprar_item('chapeu_cogumelo');
select is(public.meu_dia() #> '{heroi,usando}', '["oculos_raros", "chapeu_cogumelo"]'::jsonb, 'o raro tira o boné');
select public.trocar_visual('fofo');
select is(public.meu_dia() #> '{heroi,usando}', '["oculos_raros", "chapeu_cogumelo"]'::jsonb, 'e o laço, porque vale nos dois visuais');
select throws_ok($$select public._vestir(pg_temp.lia(), 'laco')$$, '42501', null, 'a função de dentro não abre para o app');

-- Quem pode ------------------------------------------------------------------
select pg_temp.entra('theo');
select is((select count(*)::int from public.itens_jogador), 0, 'Theo não vê os itens da Lia');
select is(public.meu_heroi() ->> 'nome', 'Brasa', 'Theo tem o dele');
select throws_ok($$insert into public.itens_jogador (jogador_id, item, guilda_id) values (pg_temp.theo(), 'bone', pg_temp.g())$$, '42501', null, 'ninguém grava direto');
select pg_temp.entra('ana');
select throws_ok($$select public.comprar_item('laco')$$, 'P0001', 'nao_e_jogador', 'Guardião não compra');
select throws_ok($$select public.usar_item('laco', false)$$, 'P0001', 'nao_e_jogador', 'nem tira');
select throws_ok($$select public.trocar_visual('fofo')$$, 'P0001', 'nao_e_jogador', 'nem troca o visual por aqui');
select is(public.meu_heroi(), null, 'e não tem herói');
select is((select count(*)::int from public.itens_jogador), 5, 'mas vê os itens da guilda');
select is(jsonb_array_length(public.dados_do_jogador(pg_temp.lia()) -> 'itens_do_heroi'), 5, 'os itens vão no arquivo de dados');
select pg_temp.entra('outra');
select is((select count(*)::int from public.itens_jogador), 0, 'outra guilda não vê nada');

reset role;
select is((select count(*)::int from public.historico_guilda), 0, 'o que o jogador faz no herói não vira histórico do Guardião');
select throws_ok($$insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, data) values (pg_temp.g(), pg_temp.lia(), -1, 'chefe', null)$$,
  '23514', null, 'estrela só sai na compra de item');
delete from public.jogadores where id = pg_temp.lia();
select is((select count(*)::int from public.itens_jogador), 0, 'excluir o jogador leva os itens');

select * from finish();
rollback;
