-- US-B12 · Guarda dos dados: por quanto tempo cada coisa fica
--
-- 12 meses  missões feitas ou encerradas, com frases, recados e pedidos de ajuda; moedas e pedidos da loja; ideias
--           respondidas; novidades e alertas, que repetem o texto das missões
-- 6 meses   registros de segurança: celulares desconectados, códigos de conexão, tentativas de senha e PIN, convites que
--           ninguém aceitou e o registro de entradas do Supabase
-- 30 dias   histórico da guilda
-- 14 dias   avisos da guilda (limpar_avisos_da_guilda, US-B09)
--
-- Nada é tirado do jogador: antes de apagar, as moedas viram um lançamento 'saldo_anterior' e o XP, uma soma por
-- habilidade. Saldo, XP e nível não mudam. Estrelas, chefes derrotados e combinados ficam.
--
-- O que ainda está aberto nunca sai: missão esperando o Guardião, missão de uma vez só por fazer, pedido da loja
-- esperando e pedido de ajuda sem resposta.
--
-- Roda todo dia às 7h. Rodar de novo não muda nada.

alter table public.lancamentos_moedas
  drop constraint lancamentos_moedas_tipo_check,
  add constraint lancamentos_moedas_tipo_check check (
    case tipo
      when 'missao'          then valor > 0 and ocorrencia_id is not null and pedido_id is null
      when 'troca'           then valor < 0 and pedido_id is not null and ocorrencia_id is null
      when 'troca_devolvida' then valor > 0 and pedido_id is not null and ocorrencia_id is null
      when 'saldo_anterior'  then valor > 0 and pedido_id is null and ocorrencia_id is null
      else false
    end);
create unique index lancamentos_moedas_um_saldo_anterior on public.lancamentos_moedas (jogador_id) where tipo = 'saldo_anterior';

alter table public.lancamentos_xp alter column ocorrencia_id drop not null;
create unique index lancamentos_xp_um_anterior on public.lancamentos_xp (jogador_id, habilidade) where ocorrencia_id is null;
comment on column public.lancamentos_xp.ocorrencia_id is 'Nulo: a soma do XP com mais de 12 meses nesta habilidade.';

-- Chaves sem índice completo: apagar uma missão ou um jogador varria a tabela inteira.
create index lancamentos_moedas_ocorrencia_idx on public.lancamentos_moedas (ocorrencia_id);
create index lancamentos_estrelas_jogador_idx on public.lancamentos_estrelas (jogador_id);
create index codigos_conexao_aparelho_idx on public.codigos_conexao (aparelho_id);

-- Um jogador por vez. p_corte: o que é de antes deste dia sai.
create function public._resumir_jogador(p_jogador_id uuid, p_corte date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_desde    timestamptz := p_corte::timestamp at time zone 'America/Sao_Paulo';
  v_hoje     date := public.hoje_sp();
  v_missoes  uuid[];
  v_pedidos  uuid[];
  v_guilda   uuid;
  v_soma     int;
  v_ultimo   timestamptz;
begin
  select array_agg(o.id) into v_missoes
    from public.missoes_dia o
    join public.missoes m on m.id = o.missao_id
   where o.jogador_id = p_jogador_id and o.data < p_corte
     and case o.status
           when 'aguardando' then false
           when 'concluida' then not exists (select 1 from public.lancamentos_xp x where x.ocorrencia_id = o.id and x.criado_em >= v_desde)
           else (public._encerrada(o, v_hoje) or m.removida_em is not null) and coalesce(o.devolvido_em < v_desde, true)
         end
     and not exists (select 1 from public.pedidos_ajuda a where a.ocorrencia_id = o.id and a.respondido_em is null)
     -- De uma vez só, dividida com um irmão que ainda não terminou: espera, senão ela voltaria para quem já fez.
     and not (o.uma_vez and m.removida_em is null and exists (
           select 1 from public.missoes_dia i
            where i.missao_id = o.missao_id and i.id <> o.id
              and (i.status = 'aguardando' or (i.status in ('pendente', 'devolvida') and not public._encerrada(i, v_hoje)))));
  select array_agg(id) into v_pedidos
    from public.pedidos_loja
   where jogador_id = p_jogador_id and status <> 'aguardando' and resolvido_em < v_desde;

  select guilda_id into v_guilda from public.jogadores where id = p_jogador_id;

  if exists (select 1 from public.lancamentos_moedas where ocorrencia_id = any (v_missoes) or pedido_id = any (v_pedidos)) then
    with fora as (
      delete from public.lancamentos_moedas
       where jogador_id = p_jogador_id
         and (tipo = 'saldo_anterior' or ocorrencia_id = any (v_missoes) or pedido_id = any (v_pedidos))
      returning valor, criado_em)
    select sum(valor), max(criado_em) into v_soma, v_ultimo from fora;
    if v_soma <> 0 then
      insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, criado_em)
      values (v_guilda, p_jogador_id, v_soma, 'saldo_anterior', v_ultimo);
    end if;
  end if;

  insert into public.lancamentos_xp as l (guilda_id, jogador_id, habilidade, xp, criado_em)
  select v_guilda, p_jogador_id, habilidade, sum(xp), max(criado_em)
    from public.lancamentos_xp where ocorrencia_id = any (v_missoes) group by habilidade
  on conflict (jogador_id, habilidade) where ocorrencia_id is null
  do update set xp = l.xp + excluded.xp, criado_em = greatest(l.criado_em, excluded.criado_em);

  -- O XP de cada missão sai junto com ela.
  delete from public.missoes_dia where id = any (v_missoes);
  delete from public.pedidos_loja where id = any (v_pedidos);
end;
$$;

create function public.apagar_dados_vencidos()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_corte     date := (public.hoje_sp() - interval '12 months')::date;
  v_desde     timestamptz := v_corte::timestamp at time zone 'America/Sao_Paulo';
  v_seguranca timestamptz := now() - interval '6 months';
  v_jogador   uuid;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('apagar_dados_vencidos', 0)) then
    return;
  end if;

  for v_jogador in
    select jogador_id from public.missoes_dia where data < v_corte
    union select jogador_id from public.pedidos_loja where resolvido_em < v_desde
  loop
    begin
      perform public._resumir_jogador(v_jogador, v_corte);
    exception when others then
      -- Um jogador com problema não apaga nada dele nem para os outros.
      raise warning 'guarda dos dados: jogador % ficou para a próxima: %', v_jogador, sqlerrm;
    end;
  end loop;

  delete from public.missoes m
   where (m.removida_em < v_desde or (m.repeticao = 'uma_vez' and m.data_unica < v_corte))
     and not exists (select 1 from public.missoes_dia o where o.missao_id = m.id);
  delete from public.recompensas r
   where r.removida_em < v_desde and not exists (select 1 from public.pedidos_loja p where p.recompensa_id = r.id);
  delete from public.sugestoes where respondido_em < v_desde;
  delete from public.novidades where criado_em < v_desde;
  delete from public.alertas
   where criado_em < v_desde and (not precisa or resolvido_em < v_desde);

  delete from public.historico_guilda where criado_em < now() - interval '30 days';

  delete from public.aparelhos where desconectado_em < v_seguranca;
  delete from public.codigos_conexao where criado_em < v_seguranca;
  delete from public.tentativas_acesso where atualizado_em < v_seguranca;
  delete from public.convites where status <> 'aceito' and coalesce(respondido_em, expira_em) < v_seguranca;
  delete from auth.audit_log_entries where created_at < v_seguranca;
end;
$$;

revoke execute on function public._resumir_jogador(uuid, date), public.apagar_dados_vencidos() from public, anon, authenticated;
grant execute on function public.apagar_dados_vencidos() to service_role;

select cron.schedule('apagar-dados-vencidos', '0 10 * * *', 'select public.apagar_dados_vencidos()');
