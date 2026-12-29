-- US-B10 · O seed traz as missões da semana da Lia e do Theo e estados variados, sem criar conta para eles.
begin;
select plan(13);

select is((select count(*)::int from public.missoes
           where guilda_id = 'b0000000-0000-4000-8000-000000000001' and removida_em is null), 10,
  '10 missões ativas na Guilda Souza');
select results_eq(
  $$select mj.jogador_id, m.titulo, m.habilidade, m.repeticao::text, m.periodo::text, m.confirmacao::text,
           m.dificuldade::text, m.moedas
      from public.missoes m join public.missoes_jogadores mj on mj.missao_id = m.id
     order by mj.jogador_id, m.titulo$$,
  $$values
    ('c0000000-0000-4000-8000-000000000001'::uuid, 'Arrumar a cama',           'organizacao', 'dias_semana', 'manha', 'foto',     'media',   10),
    ('c0000000-0000-4000-8000-000000000001'::uuid, 'Escovar os dentes',        'cuidado',     'todo_dia',    'manha', 'na_hora',  'facil',    5),
    ('c0000000-0000-4000-8000-000000000001'::uuid, 'Guardar os brinquedos',    'organizacao', 'todo_dia',    'noite', 'guardiao', 'media',   10),
    ('c0000000-0000-4000-8000-000000000001'::uuid, 'Tomar banho',              'cuidado',     'todo_dia',    'noite', 'na_hora',  'facil',    5),
    ('c0000000-0000-4000-8000-000000000001'::uuid, 'Vestir o pijama',          'cuidado',     'todo_dia',    'noite', 'na_hora',  'facil',    5),
    ('c0000000-0000-4000-8000-000000000002'::uuid, 'Estudar matemática 30 min','estudos',     'dias_semana', 'tarde', 'foto',     'desafio', 20),
    ('c0000000-0000-4000-8000-000000000002'::uuid, 'Ler 10 páginas',           'estudos',     'todo_dia',    'noite', 'frase',    'media',   10),
    ('c0000000-0000-4000-8000-000000000002'::uuid, 'Organizar a mochila',      'organizacao', 'dias_semana', 'manha', 'na_hora',  'facil',    5),
    ('c0000000-0000-4000-8000-000000000002'::uuid, 'Separar a roupa de amanhã', 'organizacao', 'dias_semana', 'noite', 'na_hora', 'facil',    5),
    ('c0000000-0000-4000-8000-000000000002'::uuid, 'Tomar banho',              'cuidado',     'todo_dia',    'noite', 'na_hora',  'facil',    5)$$,
  'as missões do protótipo, com os valores da tela Missões');
select is((select cardinality(etapas) from public.missoes where titulo = 'Arrumar a cama'), 3,
  'Arrumar a cama tem 3 etapas');

select is((select count(*)::int from public.ordem_livre where periodo = 'noite'), 2,
  'os dois escolhem a ordem das missões da noite');

select is_empty($$select 1 from auth.users where email in ('lia@souza.example', 'theo@souza.example')
                    or raw_app_meta_data ->> 'tipo' = 'jogador'$$,
  'Lia e Theo não têm conta no Auth');
select is_empty('select 1 from public.aparelhos', 'o aparelho usado para montar o seed não fica no banco');

select is((select min(data) from public.missoes_dia), public.inicio_semana(public.hoje_sp()),
  'a semana começa na segunda');
select cmp_ok((select max(data) from public.missoes_dia), '>=', public.inicio_semana(public.hoje_sp()) + 6,
  'a semana vai até domingo');

select ok(exists (select 1 from public.missoes_dia where status = 'concluida'), 'há missões concluídas');
select ok(exists (select 1 from public.missoes_dia where status = 'devolvida' and recado_devolucao is not null),
  'há missão devolvida com recado');
select ok(exists (select 1 from public.missoes_dia where status = 'aguardando'),
  'há sempre missão esperando o Guardião, mesmo na segunda-feira');
select ok(not exists (select 1 from public.missoes_dia where status <> 'pendente' and data > public.hoje_sp()),
  'nada feito em dia que ainda não chegou');
select is(public.saldo_moedas('c0000000-0000-4000-8000-000000000001'),
          (select coalesce(sum(valor), 0)::int from public.lancamentos_moedas
            where jogador_id = 'c0000000-0000-4000-8000-000000000001'),
  'saldo da Lia é a soma dos lançamentos');

select * from finish();
rollback;
