-- US-D08, US-D01 · Acompanhamento e Visão geral: leituras do painel, com a conta feita no banco
--
-- _missoes_dos_dias    em que dia cada missão aparece. A mesma regra para o Meu diário e o painel
-- acompanhamento       a semana de cada jogador, dia a dia, e o histórico de moedas da mesma semana
-- visao_geral          o que espera o Guardião e o resumo de hoje de cada jogador
--
-- Nomes iguais nas duas telas: "feitas" já valem (confirmadas ou de só marcar), "aguardando" esperam o Guardião,
-- "devolvidas" voltaram com recado, "pendentes" são as de hoje por fazer e "nao_feitas" encerraram sem ser feitas.
--
-- Chaves de erro: sem_permissao, semana_invalida, jogador_nao_encontrado

-- ---------------------------------------------------------------------------
-- Em que dia a missão aparece
-- ---------------------------------------------------------------------------
-- A feita aparece no dia em que a criança fez; a que não foi feita, no dia dela. A de uma vez só que ainda está por
-- fazer não aparece em dia que passou: ela continua no Meu dia.
create function public._missoes_dos_dias(p_jogador_id uuid, p_de date, p_ate date)
returns table (dia date, id uuid, titulo text, icone text, periodo public.periodo_dia, horario time, feita boolean, situacao text)
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(o.contou_em, o.data), o.id, o.titulo, o.icone, o.periodo, o.horario,
         o.contou_em is not null, public.situacao_missao(o)
    from public.missoes_dia o
    join public.missoes m on m.id = o.missao_id
   where o.jogador_id = p_jogador_id
     and coalesce(o.contou_em, o.data) between p_de and least(p_ate, public.hoje_sp())
     and (o.contou_em is not null
          or (m.removida_em is null and (o.data = public.hoje_sp() or public.situacao_missao(o) = 'nao_feita')));
$$;

create or replace function public.meu_diario(p_mes date default null)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with h as (
    select j.id, public.hoje_sp() as hoje, date_trunc('month', coalesce(p_mes, public.hoje_sp()))::date as mes
      from public.jogadores j where j.id = (select public.meu_jogador_id())
  ), t as (
    select d.* from h cross join lateral public._missoes_dos_dias(h.id, h.mes, (h.mes + interval '1 month')::date - 1) d
  ), e as (
    select l.data as dia from h join public.lancamentos_estrelas l
        on l.jogador_id = h.id and l.tipo = 'dia' and l.data >= h.mes and l.data < h.mes + interval '1 month'
  )
  select jsonb_build_object(
    'mes', h.mes, 'hoje', h.hoje,
    'estrelas', (select count(*) from e),
    'feitas', (select count(*) from t where t.feita),
    'dias', (select coalesce(jsonb_agg(jsonb_build_object(
                      'dia', d.dia, 'feitas', d.feitas, 'total', d.total, 'estrela', d.dia in (select e.dia from e),
                      'missoes', d.missoes) order by d.dia), '[]')
               from (select t.dia, count(*) filter (where t.feita) as feitas, count(*) as total,
                            jsonb_agg(jsonb_build_object('titulo', t.titulo, 'icone', t.icone, 'feita', t.feita, 'situacao', t.situacao)
                                      order by t.periodo, t.horario nulls last, t.titulo, t.id) as missoes
                       from t group by t.dia) d))
    from h;
$$;

-- Quantas de cada situação, num intervalo de dias.
create function public._contar_missoes(p_jogador_id uuid, p_de date, p_ate date)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'total', count(*),
    'feitas', count(*) filter (where situacao = 'concluida'),
    'aguardando', count(*) filter (where situacao = 'aguardando'),
    'devolvidas', count(*) filter (where situacao = 'devolvida'),
    'pendentes', count(*) filter (where situacao = 'pendente'),
    'nao_feitas', count(*) filter (where situacao = 'nao_feita'))
    from public._missoes_dos_dias(p_jogador_id, p_de, p_ate);
$$;

-- O primeiro nome, como no histórico da guilda. Quem saiu, ou excluiu a conta, vira "Ex-Guardião".
create function public._quem_fez(p_guilda_id uuid, p_usuario_id uuid)
returns text
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((select split_part(trim(g.nome), ' ', 1)
                     from public.guardioes_guildas gg join public.guardioes g on g.id = gg.usuario_id
                    where gg.guilda_id = p_guilda_id and gg.usuario_id = p_usuario_id), 'Ex-Guardião');
$$;

-- ---------------------------------------------------------------------------
-- Acompanhamento
-- ---------------------------------------------------------------------------
-- p_semana: qualquer dia da semana que se quer ver; nulo, a atual. p_jogador_id: nulo, todos.
create function public.acompanhamento(p_guilda_id uuid, p_semana date default null, p_jogador_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_hoje date := public.hoje_sp();
  v_seg  date := public.inicio_semana(coalesce(p_semana, v_hoje));
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if v_seg > v_hoje then
    perform public._erro('semana_invalida', 'Essa semana ainda não chegou.');
  end if;
  if p_jogador_id is not null
     and not exists (select 1 from public.jogadores where id = p_jogador_id and guilda_id = p_guilda_id) then
    perform public._erro('jogador_nao_encontrado', 'Esse jogador não está mais na guilda.');
  end if;

  return jsonb_build_object(
    'de', v_seg, 'ate', v_seg + 6, 'hoje', v_hoje,
    'jogadores', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', j.id, 'nome', j.nome, 'faixa_idade', j.faixa_idade, 'versao', j.versao,
               'semana', public._contar_missoes(j.id, v_seg, v_seg + 6),
               -- Dia que ainda não chegou vem nulo: a tela mostra "—".
               'dias', (select jsonb_agg(jsonb_build_object('dia', v_seg + n, 'missoes',
                                 case when v_seg + n <= v_hoje then public._contar_missoes(j.id, v_seg + n, v_seg + n) end) order by n)
                          from generate_series(0, 6) n))
               order by j.criado_em, j.nome, j.id), '[]')
        from public.jogadores j
       where j.guilda_id = p_guilda_id and (p_jogador_id is null or j.id = p_jogador_id)),
    'moedas', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', l.id, 'jogador_id', l.jogador_id, 'jogador', j.nome, 'tipo', l.tipo, 'valor', l.valor, 'em', l.criado_em,
               'titulo', coalesce(o.titulo, p.titulo), 'pedido', p.status,
               -- Nulo quando ninguém precisou confirmar, ou quando o próprio jogador pediu ou cancelou.
               'quem', case when o.aprovado_em is not null then public._quem_fez(l.guilda_id, o.aprovado_por)
                            when p.status in ('entregue', 'recusado') then public._quem_fez(l.guilda_id, p.resolvido_por) end)
               order by l.criado_em desc, l.valor desc, l.id), '[]')
        from public.lancamentos_moedas l
        join public.jogadores j on j.id = l.jogador_id
        left join public.missoes_dia o on o.id = l.ocorrencia_id
        left join public.pedidos_loja p on p.id = l.pedido_id
       where l.guilda_id = p_guilda_id and l.tipo <> 'saldo_anterior'
         and (p_jogador_id is null or l.jogador_id = p_jogador_id)
         and l.criado_em >= v_seg::timestamp at time zone 'America/Sao_Paulo'
         and l.criado_em < (v_seg + 7)::timestamp at time zone 'America/Sao_Paulo'));
end;
$$;

-- ---------------------------------------------------------------------------
-- Visão geral
-- ---------------------------------------------------------------------------
create function public.visao_geral(p_guilda_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_hoje date := public.hoje_sp();
  v_seg  date := public.inicio_semana(v_hoje);
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  return jsonb_build_object(
    'hoje', v_hoje,
    -- Em cada um, quantos esperam e o que espera há mais tempo.
    'esperando', jsonb_build_object(
      'ajuda', (
        select jsonb_build_object('total', count(*), 'primeiro', (array_agg(jsonb_build_object(
                 'jogador', j.nome, 'titulo', coalesce(m.opcoes[a.escolha], o.titulo), 'motivo', public.texto_do_motivo(a.motivo))
                 order by a.criado_em, a.id))[1])
          from public.pedidos_ajuda a
          join public.jogadores j on j.id = a.jogador_id
          join public.missoes_dia o on o.id = a.ocorrencia_id
          join public.missoes m on m.id = o.missao_id
         where a.guilda_id = p_guilda_id and a.respondido_em is null),
      'missoes', (
        select jsonb_build_object('total', coalesce(sum(q.n), 0),
                 'por_jogador', coalesce(jsonb_agg(jsonb_build_object('jogador', j.nome, 'total', q.n) order by j.criado_em, j.nome, j.id), '[]'),
                 -- "a mais antiga é de Lia, de anteontem": o dia em que a criança mandou.
                 'primeiro', (select jsonb_build_object('jogador', k.nome, 'titulo', o.titulo,
                                       'dia', (o.feita_em at time zone 'America/Sao_Paulo')::date)
                                from public.missoes_dia o join public.jogadores k on k.id = o.jogador_id
                               where o.guilda_id = p_guilda_id and o.status = 'aguardando' order by o.feita_em, o.id limit 1))
          from (select o.jogador_id, count(*) as n from public.missoes_dia o
                 where o.guilda_id = p_guilda_id and o.status = 'aguardando' group by o.jogador_id) q
          join public.jogadores j on j.id = q.jogador_id),
      'pedidos', (
        select jsonb_build_object('total', count(*), 'primeiro', (array_agg(jsonb_build_object('jogador', j.nome, 'titulo', p.titulo)
                 order by p.pedido_em, p.id))[1])
          from public.pedidos_loja p join public.jogadores j on j.id = p.jogador_id
         where p.guilda_id = p_guilda_id and p.status = 'aguardando'),
      'sugestoes', (
        select jsonb_build_object('total', count(*), 'primeiro', (array_agg(jsonb_build_object('jogador', j.nome, 'titulo', s.titulo)
                 order by s.criado_em, s.id))[1])
          from public.sugestoes s join public.jogadores j on j.id = s.jogador_id
         where s.guilda_id = p_guilda_id and s.status = 'esperando')),
    'jogadores', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', j.id, 'nome', j.nome, 'faixa_idade', j.faixa_idade, 'versao', j.versao,
               'heroi', jsonb_build_object('estilo', j.estilo_heroi, 'usando', public._itens_em_uso(j.id)),
               'nivel', (select jsonb_build_object('numero', n.numero, 'titulo', n.titulo) from public.nivel_do_heroi(j.id) n),
               'moedas', public.saldo_moedas(j.id),
               'hoje', public._contar_missoes(j.id, v_hoje, v_hoje),
               'estrela', (select jsonb_build_object('feitas', e.feitas, 'meta', e.meta, 'ganhou', e.ganhou)
                             from public.estrela_do_dia(j.id, v_hoje) e),
               'semana', public._contar_missoes(j.id, v_seg, v_hoje),
               'chefe', (select jsonb_build_object('situacao', c.situacao, 'codigo', c.chefe, 'nome', c.nome,
                                  'habilidade', case j.versao when 'kid' then h.nome_kid else h.nome_teen end,
                                  'vida', c.vida, 'vida_total', c.vida_total, 'bau_aberto', c.bau_aberto)
                           from public.chefe_da_semana(j.id, v_hoje) c left join public.habilidades h on h.codigo = c.habilidade),
               'habilidades', (
                 select jsonb_agg(jsonb_build_object('codigo', h.codigo, 'nome', case j.versao when 'kid' then h.nome_kid else h.nome_teen end,
                                                     'nivel', n.numero) order by h.ordem)
                   from public.habilidades h
                   cross join lateral public.nivel_do_xp(coalesce((
                     select sum(l.xp) from public.lancamentos_xp l where l.jogador_id = j.id and l.habilidade = h.codigo), 0)::int, 50) n))
               order by j.criado_em, j.nome, j.id), '[]')
        from public.jogadores j where j.guilda_id = p_guilda_id));
end;
$$;

revoke execute on function public._missoes_dos_dias(uuid, date, date), public._contar_missoes(uuid, date, date),
  public._quem_fez(uuid, uuid), public.acompanhamento(uuid, date, uuid), public.visao_geral(uuid) from public, anon;
revoke execute on function public._contar_missoes(uuid, date, date), public._quem_fez(uuid, uuid) from authenticated;
grant execute on function public._missoes_dos_dias(uuid, date, date), public.acompanhamento(uuid, date, uuid),
  public.visao_geral(uuid) to authenticated;
