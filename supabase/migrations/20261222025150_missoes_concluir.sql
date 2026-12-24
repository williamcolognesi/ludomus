-- US-B03 · Jogador conclui a missão
--
-- _lancar_pontos   interna: lança XP e moedas de uma ocorrência; os índices únicos garantem crédito uma vez só
-- concluir_missao  o jogador marca a missão como feita
--
-- Erros (chave na mensagem, texto no HINT):
--   nao_e_jogador              a sessão não é de um jogador
--   ocorrencia_nao_encontrada  a ocorrência não existe ou é de outro jogador
--   missao_removida            o Guardião tirou a missão do app
--   missao_futura              a missão é de um dia que ainda não chegou
--   missao_nao_pendente        a missão já foi feita (esperando o Guardião ou concluída)
--   frase_obrigatoria          a missão pede uma frase e ela não veio
--   frase_invalida             frase com mais de 280 letras

create function public._lancar_pontos(p_ocorrencia_id uuid, p_autor uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.missoes_dia;
begin
  select * into o from public.missoes_dia where id = p_ocorrencia_id;

  insert into public.lancamentos_xp (guilda_id, jogador_id, habilidade, xp, ocorrencia_id)
  values (o.guilda_id, o.jogador_id, o.habilidade, o.xp, o.id)
  on conflict (ocorrencia_id) do nothing;

  if o.moedas > 0 then
    insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, ocorrencia_id, criado_por)
    values (o.guilda_id, o.jogador_id, o.moedas, 'missao', o.id, p_autor)
    on conflict (ocorrencia_id) where tipo = 'missao' do nothing;
  end if;
end;
$$;

create function public.concluir_missao(p_ocorrencia_id uuid, p_frase text default null)
returns public.status_ocorrencia
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  o         public.missoes_dia;
  v_frase   text := nullif(trim(p_frase), '');
  v_status  public.status_ocorrencia;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode marcar a missão como feita.');
  end if;

  select * into o from public.missoes_dia
   where id = p_ocorrencia_id and jogador_id = v_jogador
     for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;

  if exists (select 1 from public.missoes where id = o.missao_id and removida_em is not null) then
    perform public._erro('missao_removida', 'Essa missão saiu do app.');
  end if;
  if o.data > public.hoje_sp() then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status not in ('pendente', 'devolvida') then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;

  if o.confirmacao = 'frase' then
    if v_frase is null then
      perform public._erro('frase_obrigatoria', 'Escreva uma frase contando o que você fez.');
    end if;
    if char_length(v_frase) > 280 then
      perform public._erro('frase_invalida', 'A frase pode ter até 280 letras.');
    end if;
  else
    v_frase := null;
  end if;

  v_status := case when o.confirmacao = 'na_hora' then 'concluida' else 'aguardando' end;

  update public.missoes_dia
     set status = v_status, feita_em = now(), frase = coalesce(v_frase, frase)
   where id = o.id;

  if v_status = 'concluida' then
    perform public._lancar_pontos(o.id, null);
  end if;

  return v_status;
end;
$$;

revoke execute on function public._lancar_pontos(uuid, uuid) from public, anon, authenticated;
revoke execute on function public.concluir_missao(uuid, text) from public, anon;
grant execute on function public.concluir_missao(uuid, text) to authenticated;
