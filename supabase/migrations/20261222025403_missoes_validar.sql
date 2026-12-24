-- US-B03 · Guardião aprova ou devolve a missão
--
-- aprovar_missao   aguardando → concluída, com quem e quando, e lança XP e moedas.
--                  Aprovar de novo não dá erro e não conta outra vez: devolve quem aprovou primeiro.
-- devolver_missao  aguardando → devolvida, com recado obrigatório. Não tira nada.
--                  As duas avisam o jogador no sino (US-B13, _criar_novidade) na mesma transação,
--                  só quando o estado muda: aprovar de novo não manda outro aviso.
--                  Missão removida não é devolvida: o jogador não conseguiria refazer (só pode ser aprovada).
--
-- Erros (chave na mensagem, texto no HINT):
--   ocorrencia_nao_encontrada  a ocorrência não existe ou não é da guilda de quem chamou
--   missao_nao_aguardando      a missão não está esperando confirmação
--   missao_removida            devolver missão que saiu do app (aprovar continua valendo)
--   recado_obrigatorio         devolver sem recado
--   recado_invalido            recado com mais de 280 letras

create function public.aprovar_missao(p_ocorrencia_id uuid, p_recado text default null)
returns table (aprovado_por uuid, aprovado_em timestamptz, ja_estava_aprovada boolean)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_recado text := nullif(trim(p_recado), '');
  o        public.missoes_dia;
begin
  select * into o from public.missoes_dia md where md.id = p_ocorrencia_id for update;
  if not found or not public.eh_guardiao(o.guilda_id) then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está na sua guilda.');
  end if;

  if char_length(v_recado) > 280 then
    perform public._erro('recado_invalido', 'O recado pode ter até 280 letras.');
  end if;

  if o.status = 'concluida' then
    return query select o.aprovado_por, o.aprovado_em, true;
    return;
  end if;
  if o.status <> 'aguardando' then
    perform public._erro('missao_nao_aguardando', 'Essa missão não está esperando confirmação.');
  end if;

  update public.missoes_dia md
     set status = 'concluida', aprovado_por = v_uid, aprovado_em = now(), recado_aprovacao = v_recado
   where md.id = o.id
  returning md.aprovado_por, md.aprovado_em into o.aprovado_por, o.aprovado_em;

  perform public._lancar_pontos(o.id, v_uid);
  perform public._criar_novidade(o.jogador_id, 'missao_confirmada', 'Missão confirmada: ' || o.titulo, o.id);

  return query select o.aprovado_por, o.aprovado_em, false;
end;
$$;

create function public.devolver_missao(p_ocorrencia_id uuid, p_recado text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_recado text := nullif(trim(p_recado), '');
  o        public.missoes_dia;
begin
  select * into o from public.missoes_dia where id = p_ocorrencia_id for update;
  if not found or not public.eh_guardiao(o.guilda_id) then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está na sua guilda.');
  end if;

  if exists (select 1 from public.missoes where id = o.missao_id and removida_em is not null) then
    perform public._erro('missao_removida', 'Essa missão saiu do app. Ela só pode ser aprovada.');
  end if;

  if v_recado is null then
    perform public._erro('recado_obrigatorio', 'Escreva um recado dizendo o que falta.');
  end if;
  if char_length(v_recado) > 280 then
    perform public._erro('recado_invalido', 'O recado pode ter até 280 letras.');
  end if;
  if o.status <> 'aguardando' then
    perform public._erro('missao_nao_aguardando', 'Essa missão não está esperando confirmação.');
  end if;

  update public.missoes_dia
     set status = 'devolvida', devolvido_por = v_uid, devolvido_em = now(), recado_devolucao = v_recado
   where id = o.id;

  perform public._criar_novidade(o.jogador_id, 'missao_para_revisar',
                                 'O Guardião pediu para revisar: ' || o.titulo, o.id);
end;
$$;

revoke execute on function public.aprovar_missao(uuid, text), public.devolver_missao(uuid, text) from public, anon;
grant execute on function public.aprovar_missao(uuid, text), public.devolver_missao(uuid, text) to authenticated;
