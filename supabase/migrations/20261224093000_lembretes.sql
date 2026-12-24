-- US-B08 · Lembrete de missões esperando: sexta e domingo, às 7h de Brasília
--
-- Um aviso só por guilda e por dia, em "Para saber". O número não fica guardado: alertas_da_guilda conta na hora,
-- e o aviso some quando não há mais nada esperando ou quando o dia acaba.
-- Rodar de novo no mesmo dia não duplica. Em outro dia da semana, não faz nada.

create unique index alertas_lembrete_do_dia_idx on public.alertas (guilda_id, vale_ate) where categoria = 'missao';

create function public.criar_lembretes(p_dia date default public.hoje_sp())
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int;
begin
  if extract(dow from p_dia) not in (0, 5) then
    return 0;
  end if;
  insert into public.alertas (guilda_id, categoria, titulo, vale_ate)
  select o.guilda_id, 'missao', 'Missões esperando você', p_dia
    from public.missoes_dia o where o.status = 'aguardando' group by o.guilda_id
  on conflict (guilda_id, vale_ate) where categoria = 'missao' do nothing;
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
revoke execute on function public.criar_lembretes(date) from public, anon, authenticated;
grant execute on function public.criar_lembretes(date) to service_role;

-- 10h em UTC é 7h em Brasília, no mesmo dia da semana.
select cron.schedule('lembretes', '0 10 * * 0,5', 'select public.criar_lembretes()');
