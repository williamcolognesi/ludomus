-- US-B09 · Baixar os dados (telas: Excluir jogador e Minha conta)
--
-- dados_do_jogador(jogador)  tudo o que o app guarda do jogador. Só um Guardião da guilda.
-- meus_dados()               a conta do Guardião e o que ele fez nas guildas em que está.
--
-- As funções devolvem JSON; o painel monta o arquivo. "arquivos" traz os caminhos das provas e dos recados que ainda
-- existem, para o painel baixar por link assinado e pôr junto. Não saem: hash de figuras, PIN e senha, tokens de
-- aparelho e o id das outras pessoas.

-- A linha inteira, sem o que é interno ou de outra pessoa.
create function public._para_baixar(p_linha jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(k, v), '{}'::jsonb)
    from jsonb_each(p_linha) as x(k, v)
   where k !~ '(^id|_id|_por|_caminho|_de)$' and v <> 'null'::jsonb;
$$;

create function public.dados_do_jogador(p_jogador_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  j public.jogadores;
begin
  perform public._exigir_guardiao_logado();
  select * into j from public.jogadores where id = p_jogador_id;
  if not found or not public.eh_guardiao(j.guilda_id) then
    perform public._erro('jogador_nao_encontrado', 'Esse jogador não está mais na guilda.');
  end if;
  return jsonb_build_object(
    'gerado_em', now(),
    'jogador', public._para_baixar(to_jsonb(j)),
    'preferencias', (select public._para_baixar(to_jsonb(x)) from public.preferencias_jogador x where x.jogador_id = j.id),
    'saldo_moedas', public.saldo_moedas(j.id),
    'saldo_estrelas', public.saldo_estrelas(j.id),
    'missoes_cadastradas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(m)) order by m.criado_em, m.id), '[]')
      from public.missoes m join public.missoes_jogadores mj on mj.missao_id = m.id where mj.jogador_id = j.id),
    'missoes', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.data, x.id), '[]')
      from public.missoes_dia x where x.jogador_id = j.id),
    'moedas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_moedas x where x.jogador_id = j.id),
    'xp', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_xp x where x.jogador_id = j.id),
    'estrelas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.lancamentos_estrelas x where x.jogador_id = j.id),
    'chefes', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.semana), '[]')
      from public.chefes_semana x where x.jogador_id = j.id),
    'recompensas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.recompensas x where x.jogador_id = j.id),
    'pedidos_da_loja', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.pedido_em, x.id), '[]')
      from public.pedidos_loja x where x.jogador_id = j.id),
    'ideias', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.sugestoes x where x.jogador_id = j.id),
    -- Rascunho é do Guardião e o jogador nunca viu: fica de fora.
    'combinados', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.combinados x where x.jogador_id = j.id and x.status <> 'rascunho'),
    'pedidos_de_ajuda', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.pedidos_ajuda x where x.jogador_id = j.id),
    'novidades', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.novidades x where x.jogador_id = j.id),
    'alertas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.criado_em, x.id), '[]')
      from public.alertas x where x.jogador_id = j.id),
    'arquivos', (select coalesce(jsonb_agg(c order by c), '[]') from (
      select o.prova_caminho as c from public.missoes_dia o where o.jogador_id = j.id and public._prova_em_uso(o)
      union all
      select a.recado_caminho from public.pedidos_ajuda a where a.jogador_id = j.id and public._recado_em_uso(a)) q));
end;
$$;

create function public.meus_dados()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  return jsonb_build_object(
    'gerado_em', now(),
    'conta', (select jsonb_build_object('nome', g.nome, 'email', u.email, 'criada_em', u.created_at,
                                        'tem_pin', exists (select 1 from public.pins_guardiao p where p.usuario_id = v_uid))
                from auth.users u join public.guardioes g on g.id = u.id where u.id = v_uid),
    'guildas', (select coalesce(jsonb_agg(jsonb_build_object('nome', g.nome, 'papel', gg.papel, 'desde', gg.criado_em)
                                          order by gg.criado_em, g.id), '[]')
                  from public.guardioes_guildas gg join public.guildas g on g.id = gg.guilda_id where gg.usuario_id = v_uid),
    'aparelhos', (select coalesce(jsonb_agg(jsonb_build_object('nome', a.nome, 'uso', a.uso, 'conectado_em', a.criado_em,
                                            'ultimo_uso_em', a.ultimo_uso_em, 'desconectado_em', a.desconectado_em)
                                            order by a.criado_em, a.id), '[]')
                    from public.aparelhos a where a.conectado_por = v_uid and public.eh_guardiao(a.guilda_id)),
    'convites_enviados', (select coalesce(jsonb_agg(jsonb_build_object('email', c.email, 'papel', c.papel,
                                                    'status', c.status, 'criado_em', c.criado_em)
                                                    order by c.criado_em, c.id), '[]')
                            from public.convites c where c.convidado_por = v_uid and public.eh_guardiao(c.guilda_id)),
    -- Só nas guildas de que ainda faz parte: de onde saiu, não lê mais nada.
    'acoes', (select coalesce(jsonb_agg(jsonb_build_object('guilda', g.nome, 'acao', q.acao, 'sobre', q.sobre, 'em', q.em)
                                        order by q.em, q.acao, q.sobre), '[]')
      from (
        select guilda_id, 'cadastrou_jogador' as acao, nome as sobre, criado_em as em from public.jogadores where criado_por = v_uid
        union all select guilda_id, 'criou_missao', titulo, criado_em from public.missoes where criado_por = v_uid
        union all select guilda_id, 'mudou_missao', titulo, atualizado_em from public.missoes where atualizado_por = v_uid
        union all select guilda_id, 'aprovou_missao', titulo, aprovado_em from public.missoes_dia where aprovado_por = v_uid
        union all select guilda_id, 'devolveu_missao', titulo, devolvido_em from public.missoes_dia where devolvido_por = v_uid
        union all select guilda_id, 'criou_recompensa', titulo, criado_em from public.recompensas where criado_por = v_uid
        union all select guilda_id, 'mudou_recompensa', titulo, atualizado_em from public.recompensas where atualizado_por = v_uid
        union all select guilda_id, 'respondeu_pedido_da_loja', titulo, resolvido_em from public.pedidos_loja where resolvido_por = v_uid
        union all select guilda_id, 'respondeu_ideia', titulo, respondido_em from public.sugestoes where respondido_por = v_uid
        union all select guilda_id, 'criou_combinado', titulo, criado_em from public.combinados where criado_por = v_uid
        union all select guilda_id, 'mudou_combinado', titulo, alterado_em from public.combinados where alterado_por = v_uid
        union all select guilda_id, 'pausou_combinado', titulo, pausado_em from public.combinados where pausado_por = v_uid
        union all select guilda_id, 'encerrou_combinado', titulo, encerrado_em from public.combinados where encerrado_por = v_uid
        union all select a.guilda_id, 'respondeu_ajuda', o.titulo, a.respondido_em
          from public.pedidos_ajuda a join public.missoes_dia o on o.id = a.ocorrencia_id where a.respondido_por = v_uid
        union all select guilda_id, 'aviso_da_guilda', titulo, criado_em from public.alertas where autor_id = v_uid
      ) q join public.guildas g on g.id = q.guilda_id
     where q.em is not null and public.eh_guardiao(q.guilda_id)));
end;
$$;

revoke execute on function public._para_baixar(jsonb) from public, anon, authenticated;
revoke execute on function public.dados_do_jogador(uuid), public.meus_dados() from public, anon;
grant execute on function public.dados_do_jogador(uuid), public.meus_dados() to authenticated;
