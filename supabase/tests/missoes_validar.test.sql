-- US-B03 · Guardião aprova ou devolve a missão.
-- Aprovar duas vezes conta uma vez e mantém quem aprovou primeiro; devolver não tira nada.
-- Depende do seed (Guilda Souza, Ana a0..01, Carlos a0..02, Lia c0..01).
begin;
select plan(27);

-- Sessões da Lia e do Theo (US-B07): o passe leva só o sessao_id, sem sub.
insert into public.aparelhos (id, guilda_id, nome, uso, token_hash) values
  ('f1000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Teste Lia',  'jogadores', 'teste-lia'),
  ('f1000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-000000000001', 'Teste Theo', 'jogadores', 'teste-theo');
insert into public.sessoes_jogador (aparelho_id, id, guilda_id, jogador_id, expira_em) values
  ('f1000000-0000-4000-8000-000000000001', 'f2000000-0000-4000-8000-000000000001',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', now() + interval '1 hour'),
  ('f1000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002',
   'b0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000002', now() + interval '1 hour');

-- Começa sem as missões do seed: este teste monta os próprios dados (o delete leva ocorrências e lançamentos).
delete from public.missoes where guilda_id = 'b0000000-0000-4000-8000-000000000001';

-- ---------------------------------------------------------------------------
-- Preparação (como postgres)
-- ---------------------------------------------------------------------------
insert into auth.users (id, aud, role, email, raw_user_meta_data)
values ('e0000000-0000-4000-8000-000000000001', 'authenticated', 'authenticated',
        'bruno@martins.example', '{"nome":"Bruno"}');
insert into public.guildas (id, nome, criado_por)
values ('f0000000-0000-4000-8000-000000000001', 'Guilda Martins', 'e0000000-0000-4000-8000-000000000001');
insert into public.guardioes_guildas (guilda_id, usuario_id, papel)
values ('f0000000-0000-4000-8000-000000000001', 'e0000000-0000-4000-8000-000000000001', 'pai');

insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao, confirmacao, moedas)
values ('e2000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Guardar brinquedos', 'box',
        'tarde', 'todo_dia', 'guardiao', 6);

create function pg_temp.oc(p_id text, p_data date, p_status public.status_ocorrencia) returns void language sql as $$
  insert into public.missoes_dia (id, guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  confirmacao, xp, moedas, status, feita_em)
  values (('e3000000-0000-4000-8000-0000000000' || p_id)::uuid, 'b0000000-0000-4000-8000-000000000001',
          'e2000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', p_data, 'Guardar brinquedos',
          'box', 'organizacao', 'tarde', 'guardiao', 15, 6, p_status,
          case when p_status = 'pendente' then null else now() end);
$$;
create function pg_temp.id(p text) returns uuid language sql as $$ select ('e3000000-0000-4000-8000-0000000000' || p)::uuid $$;
create function pg_temp.como(p_sub text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', p_sub, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.lancamentos(p text) returns int language sql as $$
  select ((select count(*) from public.lancamentos_xp where ocorrencia_id = pg_temp.id(p))
        + (select count(*) from public.lancamentos_moedas where ocorrencia_id = pg_temp.id(p)))::int
$$;

select pg_temp.oc('01', public.hoje_sp(),     'aguardando');
select pg_temp.oc('02', public.hoje_sp() + 1, 'pendente');
select pg_temp.oc('03', public.hoje_sp() - 1, 'aguardando');
-- Sem prazo (de uma vez só), para poder ser refeita no dia seguinte.
update public.missoes_dia set uma_vez = true where id = pg_temp.id('03');

set local role authenticated;

-- ---------------------------------------------------------------------------
-- Aprovar
-- ---------------------------------------------------------------------------
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana
select results_eq($$select aprovado_por, ja_estava_aprovada from public.aprovar_missao(pg_temp.id('01'), 'Muito bem!')$$,
  $$values ('a0000000-0000-4000-8000-000000000001'::uuid, false)$$, 'Ana aprova: devolve ela e ja_estava_aprovada falso');
select results_eq($$select status::text, aprovado_por, recado_aprovacao from public.missoes_dia where id = pg_temp.id('01')$$,
  $$values ('concluida', 'a0000000-0000-4000-8000-000000000001'::uuid, 'Muito bem!')$$,
  'aprovada: concluída, com quem aprovou e o recado');
select is(pg_temp.lancamentos('01'), 2, 'aprovar lança XP e moedas');
select is((select xp from public.lancamentos_xp where ocorrencia_id = pg_temp.id('01')), 15, 'XP copiado da ocorrência');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 6, 'saldo da Lia é 6');

select pg_temp.como('a0000000-0000-4000-8000-000000000002');  -- Carlos
select results_eq($$select aprovado_por, ja_estava_aprovada from public.aprovar_missao(pg_temp.id('01'))$$,
  $$values ('a0000000-0000-4000-8000-000000000001'::uuid, true)$$,
  'Carlos aprova de novo: não dá erro e mostra que Ana aprovou');
select is(pg_temp.lancamentos('01'), 2, 'aprovar duas vezes conta uma vez');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'), 6, 'o saldo não muda');
select is((select count(*)::int from public.novidades where referencia_id = pg_temp.id('01')), 1,
  'aprovar avisa no sino uma vez só, mesmo aprovando duas vezes');
select results_eq($$select jogador_id, tipo::text, texto from public.novidades where referencia_id = pg_temp.id('01')$$,
  $$values ('c0000000-0000-4000-8000-000000000001'::uuid, 'missao_confirmada', 'Missão confirmada: Guardar brinquedos')$$,
  'o aviso de aprovação vai para a Lia, com o nome da missão');

select throws_ok($$select * from public.aprovar_missao(pg_temp.id('02'))$$, 'P0001', 'missao_nao_aguardando',
  'missão pendente não pode ser aprovada');
select throws_ok(format('select * from public.aprovar_missao(%L, %L)', pg_temp.id('03'), repeat('a', 281)),
  'P0001', 'recado_invalido', 'recado de aprovação com mais de 280 letras');

select pg_temp.como('e0000000-0000-4000-8000-000000000001');  -- Bruno (Martins)
select throws_ok($$select * from public.aprovar_missao(pg_temp.id('03'))$$, 'P0001', 'ocorrencia_nao_encontrada',
  'Guardião de outra guilda não aprova');

select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);
select throws_ok($$select * from public.aprovar_missao(pg_temp.id('03'))$$, 'P0001', 'nao_autenticado',
  'jogador não aprova a própria missão');

-- ---------------------------------------------------------------------------
-- Devolver
-- ---------------------------------------------------------------------------
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana
select throws_ok($$select public.devolver_missao(pg_temp.id('03'), null)$$, 'P0001', 'recado_obrigatorio',
  'devolver sem recado é recusado');
select throws_ok($$select public.devolver_missao(pg_temp.id('03'), '  ')$$, 'P0001', 'recado_obrigatorio',
  'devolver com recado só de espaços é recusado');
select lives_ok($$select public.devolver_missao(pg_temp.id('03'), 'Faltou guardar os blocos')$$, 'Ana devolve com recado');
select results_eq($$select status::text, devolvido_por, recado_devolucao from public.missoes_dia where id = pg_temp.id('03')$$,
  $$values ('devolvida', 'a0000000-0000-4000-8000-000000000001'::uuid, 'Faltou guardar os blocos')$$,
  'devolvida: com quem devolveu e o recado');
select ok(pg_temp.lancamentos('03') = 0 and public.saldo_moedas('c0000000-0000-4000-8000-000000000001') = 6,
  'devolver não lança nem tira nada');
select results_eq($$select jogador_id, tipo::text, texto from public.novidades where referencia_id = pg_temp.id('03')$$,
  $$values ('c0000000-0000-4000-8000-000000000001'::uuid, 'missao_para_revisar',
            'O Guardião pediu para revisar: Guardar brinquedos')$$,
  'devolver avisa a Lia no sino');
select throws_ok($$select public.devolver_missao(pg_temp.id('01'), 'Ops')$$, 'P0001', 'missao_nao_aguardando',
  'missão concluída não pode ser devolvida');

-- ---------------------------------------------------------------------------
-- Ciclo: devolvida → feita de novo → aprovada
-- ---------------------------------------------------------------------------
select set_config('request.jwt.claims',
  '{"role":"authenticated","sessao_id":"f2000000-0000-4000-8000-000000000001"}', true);
select is(public.concluir_missao(pg_temp.id('03')), 'aguardando'::public.status_ocorrencia, 'Lia faz a devolvida de novo');
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana
select results_eq($$select ja_estava_aprovada from public.aprovar_missao(pg_temp.id('03'))$$, $$values (false)$$,
  'Ana aprova depois da nova tentativa: lança os pontos');

-- ---------------------------------------------------------------------------
-- Missão removida: o que estava esperando só pode ser aprovado (devolver deixaria a criança sem poder refazer)
-- ---------------------------------------------------------------------------
reset role;
select pg_temp.oc('04', public.hoje_sp() - 2, 'aguardando');
update public.missoes set removida_em = now() where id = 'e2000000-0000-4000-8000-000000000001';
set local role authenticated;
select pg_temp.como('a0000000-0000-4000-8000-000000000001');  -- Ana
select throws_ok($$select public.devolver_missao(pg_temp.id('04'), 'Refaz')$$, 'P0001', 'missao_removida',
  'missão removida não pode ser devolvida');
select is((select status::text from public.missoes_dia where id = pg_temp.id('04')), 'aguardando',
  'a ocorrência continua esperando');
select is_empty($$select 1 from public.novidades where referencia_id = pg_temp.id('04') and tipo = 'missao_para_revisar'$$,
  'devolver recusado não manda aviso');
select results_eq($$select ja_estava_aprovada from public.aprovar_missao(pg_temp.id('04'))$$, $$values (false)$$,
  'missão removida que estava esperando ainda pode ser aprovada');

select * from finish();
rollback;
