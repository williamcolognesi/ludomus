-- US-J08 · Minhas ideias: como está a missão que a ideia virou.
-- Igual à anterior, mais `situacao` (vai_aparecer, no_meu_dia, feita, saiu) e `feita_em`.
-- Roda como dona: antes da data, a RLS esconde a missão de uma vez só do jogador, e a ideia aprovada
-- para outro dia vinha sem dia nem moedas. O filtro continua sendo o jogador da sessão.
create or replace function public.minhas_ideias()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'esperando', e.total, 'limite', 3, 'pode_sugerir', e.total < 3,
    'ideias', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', s.id, 'titulo', s.titulo, 'habilidade', s.habilidade, 'quando', s.quando, 'status', s.status,
               'enviada_em', (s.criado_em at time zone 'America/Sao_Paulo')::date,
               'recado', s.recado, 'de', public.guardiao_para_o_jogador(s.guilda_id, s.respondido_por),
               'missao', case when m.id is not null then jsonb_build_object(
                 'data', m.data_unica, 'periodo', m.periodo, 'moedas', m.moedas,
                 'xp', public.xp_da_dificuldade(m.dificuldade),
                 'situacao', case when m.data_unica > public.hoje_sp() then 'vai_aparecer'
                                  when m.data_unica is null then 'no_meu_dia'
                                  when o.status in ('aguardando', 'concluida') then 'feita'
                                  when o.id is not null and not public._encerrada(o, public.hoje_sp()) then 'no_meu_dia'
                                  else 'saiu' end,
                 'feita_em', case when m.data_unica is not null and o.status in ('aguardando', 'concluida')
                                  then o.contou_em end) end)
             order by s.criado_em desc, s.id)
        from public.sugestoes s
        left join public.missoes m on m.id = s.missao_id and m.removida_em is null
        left join public.missoes_dia o on o.missao_id = m.id and o.jogador_id = j.id and o.data = m.data_unica
       where s.jogador_id = j.id
         and (s.status = 'esperando' or s.respondido_em > now() - interval '30 days')), '[]'::jsonb))
  from public.jogadores j
  cross join lateral (select count(*)::int as total from public.sugestoes s
                       where s.jogador_id = j.id and s.status = 'esperando') e
  where j.id = (select public.meu_jogador_id());
$$;
