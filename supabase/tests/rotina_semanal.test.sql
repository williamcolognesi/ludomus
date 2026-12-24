-- US-B06 · Rotina semanal: no domingo gera a semana seguinte; se faltou, recupera a atual; rodar de novo não duplica.
-- Troca hoje_sp() por uma data fixa só dentro desta transação.
begin;
select plan(11);

delete from public.missoes;
delete from public.semanas_geradas;
delete from public.chefes_semana;
insert into public.missoes (id, guilda_id, titulo, icone, periodo, repeticao) values
  ('e2000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001', 'Cama', 'bed', 'manha', 'todo_dia');
insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id) values
  ('e2000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001');

create or replace function public.hoje_sp() returns date language sql stable set search_path = '' as $$ select '2027-01-06'::date $$;
select is(public.rotina_semanal(), 5, 'quarta, semana sem gerar: recupera de hoje até domingo');
select is(public.rotina_semanal(), 0, 'quarta, de novo: não faz nada');

create or replace function public.hoje_sp() returns date language sql stable set search_path = '' as $$ select '2027-01-10'::date $$;
select is(public.rotina_semanal(), 7, 'domingo: gera a semana seguinte');
select is(public.rotina_semanal(), 0, 'domingo, de novo: não duplica');
select results_eq($$select semana, chefe, vida_total from public.chefes_semana
    where jogador_id = 'c0000000-0000-4000-8000-000000000001' order by 1$$,
  $$values ('2027-01-04'::date, 'cogumelo', 4), ('2027-01-11'::date, 'sofa', 6)$$, 'define o chefe junto com as missões');
select is((select count(*)::int from public.chefes_semana where jogador_id <> 'c0000000-0000-4000-8000-000000000001'
    and chefe is null), 2, 'quem não tem missões descansa nas duas semanas');
select results_eq('select min(data), max(data), count(*)::int from public.missoes_dia',
  $$values ('2027-01-06'::date, '2027-01-17'::date, 12)$$, 'sem buraco entre as semanas');
select results_eq('select semana from public.semanas_geradas order by 1',
  $$values ('2027-01-04'::date), ('2027-01-11'::date)$$, 'as duas semanas ficam registradas');

select results_eq($$select schedule, command, active from cron.job where jobname = 'rotina-semanal'$$,
  $$values ('59 2 * * *', 'select public.rotina_semanal()', true)$$, 'agendada para 23h59 de Brasília');
select is((select count(*)::int from cron.job where jobname = 'rotina-semanal'), 1, 'um agendamento só');
select ok(not has_function_privilege('authenticated', 'public.rotina_semanal()', 'execute'), 'só o servidor roda');

select * from finish();
rollback;
