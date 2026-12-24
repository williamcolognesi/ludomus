-- US-B03 · Leitura única do Meu dia (US-J01)
--
-- meu_dia()  tudo o que a tela mostra, já calculado, para o jogador da sessão. Nulo quando a sessão acabou.
--
-- Missões: as de hoje, em qualquer estado, e as de uma vez só que ficaram de antes e ainda estão por fazer ou
-- foram feitas hoje. As que encerraram ("não feita", ou devolvida de ontem) não aparecem para a criança.
--
-- recado  da missão devolvida ("Para revisar"), com quem devolveu ("Mãe Ana"; nulo se saiu da guilda)
-- dica    "Dica do Guardião": o recado da devolução mais recente da missão que se repete, se não houve
--         aprovação depois dela, com quem devolveu. Calculada, não é um campo guardado (US-B13)

create index if not exists missoes_dia_missao_jogador_idx
  on public.missoes_dia (missao_id, jogador_id, devolvido_em desc) where devolvido_em is not null;

create function public._dica_do_guardiao(p_missao_id uuid, p_jogador_id uuid)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object('texto', d.recado_devolucao,
                            'de', public.guardiao_para_o_jogador(d.guilda_id, d.devolvido_por))
    from public.missoes_dia d
   where d.missao_id = p_missao_id and d.jogador_id = p_jogador_id and d.devolvido_em is not null
     and not exists (
       select 1 from public.missoes_dia a
        where a.missao_id = d.missao_id and a.jogador_id = d.jogador_id and a.status = 'concluida'
          and coalesce(a.aprovado_em, a.feita_em) > d.devolvido_em)
   order by d.devolvido_em desc
   limit 1;
$$;

create function public.meu_dia()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'jogador',   jsonb_build_object('id', j.id, 'nome', j.nome, 'versao', j.versao),
    'data',      h.hoje,
    'estrelas',  public.saldo_estrelas(j.id),
    'moedas',    public.saldo_moedas(j.id),
    'novidades', (select count(*) from public.minhas_novidades() n where n.vista_em is null),
    'nivel',     (select to_jsonb(v) from public.nivel_do_heroi(j.id) v),
    'estrela',   (select jsonb_build_object('feitas', e.feitas, 'meta', e.meta, 'ganhou', e.ganhou)
                    from public.estrela_do_dia(j.id, h.hoje) e),
    'chefe',     (select jsonb_build_object('id', c.id, 'codigo', c.chefe, 'nome', c.nome,
                                            'habilidade', case j.versao when 'kid' then b.nome_kid else b.nome_teen end,
                                            'missoes', c.missoes, 'vida', c.vida, 'vida_total', c.vida_total,
                                            'vez', c.vez, 'bau_aberto', c.bau_aberto)
                    from public.chefe_da_semana(j.id, h.hoje) c
                    join public.habilidades b on b.codigo = c.habilidade),
    'missoes',   coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', o.id, 'titulo', o.titulo, 'icone', o.icone, 'periodo', o.periodo, 'horario', o.horario,
               'confirmacao', o.confirmacao, 'status', o.status, 'xp', o.xp, 'moedas', o.moedas,
               'etapas', m.etapas, 'minutos', m.minutos, 'pedido', m.pedido,
               'conta_para_chefe', public.conta_para_chefe(o),
               'ficou_de_antes', o.data < h.hoje, 'so_neste_dia', o.so_neste_dia,
               'recado', case when o.status = 'devolvida' then jsonb_build_object(
                 'texto', o.recado_devolucao,
                 'de', public.guardiao_para_o_jogador(o.guilda_id, o.devolvido_por)) end,
               'dica', case when o.status = 'pendente' and not o.uma_vez
                            then public._dica_do_guardiao(o.missao_id, o.jogador_id) end)
             order by o.periodo, o.horario nulls last, o.data, m.criado_em, m.id, o.id)
        from public.missoes_dia o
        join public.missoes m on m.id = o.missao_id
       where o.jogador_id = j.id
         and (m.removida_em is null or o.status in ('aguardando', 'concluida'))
         and (o.data = h.hoje
              or (o.data < h.hoje and o.uma_vez and not o.so_neste_dia
                  and (o.status in ('pendente', 'devolvida') or o.contou_em = h.hoje)))
    ), '[]'::jsonb))
  from public.jogadores j
  cross join (select public.hoje_sp() as hoje) h
  where j.id = (select public.meu_jogador_id());
$$;

revoke execute on function public.meu_dia(), public._dica_do_guardiao(uuid, uuid) from public, anon;
grant execute on function public.meu_dia(), public._dica_do_guardiao(uuid, uuid) to authenticated;
