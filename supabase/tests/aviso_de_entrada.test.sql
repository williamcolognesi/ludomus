-- US-B11 · Fila e rotina do e-mail de aparelho novo
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

update public.entradas_da_conta set avisar = false;
insert into auth.users (id, email, raw_user_meta_data, created_at) values
  ('e2100000-0000-4000-8000-000000000001', 'gui@aviso.example', '{"nome":"Gui"}', now() - interval '30 days');

select public.pedir_aviso_de_entradas();
select is((select count(*)::int from net.http_request_queue where url like '%/avisar-entradas'), 0, 'fila vazia: não chama a função');

insert into public.entradas_da_conta (sessao_id, usuario_id, nome, navegador, avisar, conferida_em, criado_em) values
  ('e2300000-0000-4000-8000-000000000001', 'e2100000-0000-4000-8000-000000000001', 'Notebook', 'Chrome', true, now(), now() - interval '2 minutes'),
  ('e2300000-0000-4000-8000-000000000002', 'e2100000-0000-4000-8000-000000000001', 'Tablet', 'Chrome', true, now(), now() - interval '1 minute'),
  ('e2300000-0000-4000-8000-000000000003', 'e2100000-0000-4000-8000-000000000001', 'Conhecido', 'Chrome', false, now(), now());

select public.pedir_aviso_de_entradas();
select is((select count(*)::int from net.http_request_queue where url like '%/avisar-entradas'),
          (select count(*)::int from vault.secrets where name = 'ludomus_url_funcoes'), 'com aviso na fila, chama uma vez');

select results_eq($$select email, nome_do_guardiao, aparelho from public.pegar_entradas_para_avisar(1)$$,
  $$values ('gui@aviso.example', 'Gui', 'Notebook')$$, 'pega a mais antiga');
select results_eq($$select aparelho from public.pegar_entradas_para_avisar()$$, $$values ('Tablet')$$,
  'a que já foi pega não sai de novo, e a conhecida nunca sai');
select is((select count(*)::int from public.pegar_entradas_para_avisar()), 0, 'fila esvaziada');

delete from net.http_request_queue where url like '%/avisar-entradas';
select public.pedir_aviso_de_entradas();
select is((select count(*)::int from net.http_request_queue where url like '%/avisar-entradas'), 0, 'enquanto tenta, não chama de novo');

select public.marcar_entrada_avisada('e2300000-0000-4000-8000-000000000001');
update public.entradas_da_conta set tentativa_em = now() - interval '6 minutes' where usuario_id = 'e2100000-0000-4000-8000-000000000001';
select results_eq($$select aparelho from public.pegar_entradas_para_avisar()$$, $$values ('Tablet')$$,
  'o que falhou volta em 5 minutos; o enviado, não');

select ok(not has_function_privilege('authenticated', 'public.pegar_entradas_para_avisar(int)', 'execute')
      and not has_function_privilege('authenticated', 'public.pedir_aviso_de_entradas()', 'execute'), 'o app e o web não chamam');
select ok(has_function_privilege('service_role', 'public.pegar_entradas_para_avisar(int)', 'execute'), 'a Edge Function chama');
select is((select schedule from cron.job where jobname = 'avisar-entradas' and active), '* * * * *', 'roda a cada minuto');
select is((select count(*)::int from cron.job where jobname = 'limpar-registro-do-cron' and active), 1, 'o registro do Cron é limpo');

select * from finish();
rollback;
