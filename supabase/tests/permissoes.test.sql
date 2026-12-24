-- Permissões iguais às do projeto remoto: nada é liberado sozinho no schema public.
-- No remoto, tabela, sequência e função novas não ficam abertas para anon, authenticated nem service_role.
-- A service_role (Edge Functions e Cron) precisa de acesso explícito a todas as tabelas.
begin;
select plan(7);

-- Objetos criados aqui só existem dentro desta transação.
create table public._t_permissao (id int);
create sequence public._s_permissao;

select ok(not has_table_privilege('authenticated', 'public._t_permissao', 'SELECT'),
  'tabela nova não fica liberada para authenticated');
select ok(not has_table_privilege('anon', 'public._t_permissao', 'SELECT'),
  'tabela nova não fica liberada para anon');
select ok(not has_table_privilege('service_role', 'public._t_permissao', 'SELECT'),
  'tabela nova não fica liberada para service_role');
select ok(not has_sequence_privilege('authenticated', 'public._s_permissao', 'USAGE'),
  'sequência nova não fica liberada para authenticated');

drop table public._t_permissao;
drop sequence public._s_permissao;

-- Usa o oid da tabela (e não o nome) para não depender da ordem em que o Postgres avalia o filtro.
select is(
  (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p')
      and not (has_table_privilege('service_role', c.oid, 'SELECT')
           and has_table_privilege('service_role', c.oid, 'INSERT')
           and has_table_privilege('service_role', c.oid, 'UPDATE')
           and has_table_privilege('service_role', c.oid, 'DELETE'))),
  0::bigint,
  'toda tabela de public tem select, insert, update e delete para service_role');

select is(
  (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r', 'p', 'v')
      and has_table_privilege('anon', c.oid, 'SELECT')),
  0::bigint,
  'nenhuma tabela ou view de public é legível por anon');

select is(
  (select string_agg(p.proname, ', ' order by p.proname) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'EXECUTE')),
  null,
  'nenhuma função de public pode ser chamada sem login');

select * from finish();
rollback;
