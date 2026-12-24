-- US-B06 · Rotina semanal: gera as missões da semana seguinte
--
-- Todo dia às 23h59 de Brasília. No domingo gera a semana seguinte; nos outros dias só faz algo se a semana
-- atual ficou sem gerar (projeto pausado no domingo, por exemplo). Rodar de novo não duplica nada.
-- O fechamento do chefe da semana entra aqui com a US-B04.

create extension if not exists pg_cron with schema pg_catalog;

create function public.rotina_semanal()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hoje    date := public.hoje_sp();
  v_semana  date := public.inicio_semana(v_hoje);
  v_total   int := 0;
begin
  if not exists (select 1 from public.semanas_geradas where semana = v_semana) then
    v_total := v_total + public.gerar_semana(v_semana);
  end if;
  if extract(isodow from v_hoje) = 7 then
    v_total := v_total + public.gerar_semana(v_semana + 7);
  end if;
  return v_total;
end;
$$;
revoke execute on function public.rotina_semanal() from public, anon, authenticated;
grant execute on function public.rotina_semanal() to service_role;

-- O Cron usa UTC: 2h59 em UTC é 23h59 em Brasília (o Brasil não tem horário de verão desde 2019).
select cron.schedule('rotina-semanal', '59 2 * * *', 'select public.rotina_semanal()');
