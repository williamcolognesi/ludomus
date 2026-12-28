-- US-B11 · E-mail de aparelho novo: a rotina de cada minuto e a fila que a Edge Function avisar-entradas lê.
-- O texto e o envio ficam na função; aqui só se decide o que enviar e quando.

alter table public.entradas_da_conta add column tentativa_em timestamptz;
comment on column public.entradas_da_conta.tentativa_em is 'Última vez que o envio do aviso foi tentado. Falhou: tenta de novo em 5 minutos.';

-- Separa os próximos avisos para enviar. Duas rotinas ao mesmo tempo nunca pegam o mesmo.
create function public.pegar_entradas_para_avisar(p_limite int default 20)
returns table (sessao_id uuid, email text, nome_do_guardiao text, aparelho text, navegador text, entrou_em timestamptz)
language sql
volatile
security definer
set search_path = ''
as $$
  with livres as (
    select e.sessao_id from public.entradas_da_conta e
     where e.sessao_id in (select f.sessao_id from public.entradas_para_avisar() f)
       and (e.tentativa_em is null or e.tentativa_em < now() - interval '5 minutes')
     order by e.criado_em, e.sessao_id
     limit least(greatest(p_limite, 1), 100)
       for update skip locked
  ), pegas as (
    update public.entradas_da_conta e set tentativa_em = now()
      from livres l where e.sessao_id = l.sessao_id
    returning e.*
  )
  select p.sessao_id, u.email::text, g.nome, p.nome, p.navegador, p.criado_em
    from pegas p
    join auth.users u on u.id = p.usuario_id
    join public.guardioes g on g.id = p.usuario_id;
$$;

-- Só chama a função quando há o que enviar.
create function public.pedir_aviso_de_entradas()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url   text;
  v_chave text;
begin
  if not exists (select 1 from public.entradas_para_avisar() f
                   join public.entradas_da_conta e on e.sessao_id = f.sessao_id
                  where e.tentativa_em is null or e.tentativa_em < now() - interval '5 minutes') then
    return;
  end if;
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'ludomus_url_funcoes';
  select decrypted_secret into v_chave from vault.decrypted_secrets where name = 'ludomus_chave_rotinas';
  if v_url is null or v_chave is null then
    return;
  end if;
  perform net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/avisar-entradas',
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-ludomus-rotina', v_chave),
    timeout_milliseconds := 50000);
end;
$$;

revoke execute on function public.pegar_entradas_para_avisar(int), public.pedir_aviso_de_entradas()
  from public, anon, authenticated;
grant execute on function public.pegar_entradas_para_avisar(int), public.pedir_aviso_de_entradas() to service_role;

select cron.schedule('avisar-entradas', '* * * * *', 'select public.pedir_aviso_de_entradas()');
-- Uma rotina por minuto enche o registro do Cron: guarda só 7 dias.
select cron.schedule('limpar-registro-do-cron', '30 10 * * *',
                     $$delete from cron.job_run_details where end_time < now() - interval '7 days'$$);
