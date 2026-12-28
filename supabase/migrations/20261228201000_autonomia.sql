-- US-B03, US-D02 · Autonomia ("Virou autonomia" no painel, selo "Já sei fazer sozinho" no app)
-- A missão que o jogador já domina continua no dia e dá XP, mas para de dar moedas.
-- Vale daqui para frente: moeda que entrou ou foi enviada para confirmar não muda. Dá para desfazer sem tirar nada.
--
-- salvar_missao   ganhou p_autonomia: true liga, false desliga, nulo mantém. Vale para todos os jogadores da missão.
--                 Erro novo: autonomia_invalida (missão de uma vez só).
-- meu_dia         ganhou "autonomia" em cada missão.
-- ja_sei_fazer    lista dos selos de um jogador, com a data de cada um.
-- quase_la        a missão mais perto de virar hábito ("11 de 14 dias sem ajuda"), a partir de 10. Vazio se não houver.
-- sem_ajuda_da_missao  o mesmo número para o Guardião, por jogador da missão.

alter table public.missoes_jogadores add column autonomia_desde date;
comment on column public.missoes_jogadores.autonomia_desde is
  'Dia em que a missão virou autonomia para o jogador. O valor em missoes.moedas fica guardado para quando desfizer.';

alter table public.missoes_dia add column autonomia boolean not null default false;
alter table public.missoes_dia add constraint missoes_dia_autonomia_sem_moedas check (not autonomia or moedas = 0);
comment on column public.missoes_dia.autonomia is 'A missão já era autonomia neste dia: dá XP e não dá moedas.';

create or replace function public.gerar_ocorrencias(
  p_missao_id        uuid,
  p_de               date,
  p_ate              date,
  p_permitir_passado boolean default false
)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_de   date := case when p_permitir_passado then p_de else greatest(p_de, public.hoje_sp()) end;
  v_qtde int;
begin
  insert into public.missoes_dia (guilda_id, missao_id, jogador_id, data, titulo, icone, habilidade, periodo,
                                  horario, confirmacao, xp, moedas, autonomia, uma_vez, so_neste_dia)
  select m.guilda_id, m.id, mj.jogador_id, d::date, m.titulo, m.icone, m.habilidade, m.periodo,
         m.horario, m.confirmacao, public.xp_da_dificuldade(m.dificuldade),
         case when mj.autonomia_desde is null then m.moedas else 0 end, mj.autonomia_desde is not null,
         m.repeticao = 'uma_vez', m.so_neste_dia
  from public.missoes m
  join public.missoes_jogadores mj on mj.missao_id = m.id
  cross join generate_series(v_de, p_ate, interval '1 day') d
  where m.id = p_missao_id
    and m.removida_em is null
    and public._casa_regra(m.repeticao, m.dias_semana, m.data_unica, d::date)
    and (m.repeticao <> 'uma_vez' or not exists (
      select 1 from public.missoes_dia o
       where o.missao_id = m.id and o.jogador_id = mj.jogador_id and o.uma_vez
         and not (o.status in ('pendente', 'devolvida') and public._encerrada(o, public.hoje_sp()))
    ))
  on conflict (missao_id, jogador_id, data) do nothing;

  get diagnostics v_qtde = row_count;
  return v_qtde;
end;
$$;

drop function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text);
create function public.salvar_missao(
  p_guilda_id   uuid,
  p_titulo      text,
  p_icone       text,
  p_jogadores   uuid[],
  p_periodo     public.periodo_dia,
  p_repeticao   public.repeticao_missao,
  p_confirmacao public.confirmacao_missao default 'na_hora',
  p_habilidade  text default 'cuidado',
  p_dificuldade public.dificuldade_missao default 'facil',
  p_moedas      int default 5,
  p_horario     time default null,
  p_dias_semana smallint[] default null,
  p_data_unica  date default null,
  p_etapas      text[] default '{}',
  p_minutos     int default null,
  p_missao_id   uuid default null,
  p_so_neste_dia boolean default false,
  p_pedido      text default null,
  p_autonomia   boolean default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid       uuid := public._exigir_guardiao_logado();
  v_id        uuid := p_missao_id;
  v_etapas    text[];
  v_dias      smallint[];
  v_data      date;
  v_jogadores uuid[];
  v_so_dia    boolean := coalesce(p_so_neste_dia, false);
  v_antes     public.missoes;
  -- Sem prova, não há o que pedir.
  v_pedido    text := case when p_confirmacao in ('foto', 'audio', 'frase') then nullif(trim(p_pedido), '') end;
  v_conferir  uuid[];
  v_autonomia boolean;
  v_ganhou    uuid[];
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  if v_id is not null then
    select * into v_antes from public.missoes
     where id = v_id and guilda_id = p_guilda_id and removida_em is null
       for update;
    if not found then
      perform public._erro('missao_nao_encontrada', 'Essa missão não existe mais.');
    end if;
    if public._uma_vez_concluida(v_id) then
      perform public._erro('missao_concluida', 'Essa missão já foi feita. Use "Usar de novo" para criar outra.');
    end if;
  end if;

  if p_titulo is null or char_length(trim(p_titulo)) not between 1 and 60 then
    perform public._erro('titulo_invalido', 'Dê um nome de até 60 letras para a missão.');
  end if;
  if p_icone is null or char_length(trim(p_icone)) not between 1 and 30 then
    perform public._erro('icone_invalido', 'Escolha um ícone para a missão.');
  end if;
  if p_habilidade is null or not exists (select 1 from public.habilidades where codigo = p_habilidade) then
    perform public._erro('habilidade_invalida', 'Escolha uma das habilidades.');
  end if;
  if p_periodo is null then
    perform public._erro('periodo_invalido', 'Escolha manhã, tarde ou noite.');
  end if;
  if p_moedas is null or p_moedas not between 0 and 1000 then
    perform public._erro('moedas_invalidas', 'As moedas vão de 0 a 1000.');
  end if;
  if p_minutos is not null and p_minutos not between 1 and 240 then
    perform public._erro('minutos_invalidos', 'O tempo estimado vai de 1 a 240 minutos.');
  end if;

  if char_length(v_pedido) > 80 then
    perform public._erro('pedido_invalido', 'O pedido para o jogador pode ter até 80 letras.');
  end if;

  if p_repeticao is null then
    perform public._erro('repeticao_invalida', 'Escolha quando a missão se repete.');
  elsif p_repeticao = 'dias_semana' then
    if p_dias_semana is null or cardinality(p_dias_semana) = 0
       or not (p_dias_semana <@ array[0, 1, 2, 3, 4, 5, 6]::smallint[]) then
      perform public._erro('repeticao_invalida', 'Escolha pelo menos um dia da semana.');
    end if;
    v_dias := (select array_agg(distinct d order by d) from unnest(p_dias_semana) d);
  elsif p_repeticao = 'uma_vez' then
    -- Data que já passou, só ao editar a missão sem prazo que ficou de antes, mantendo a data dela.
    if p_data_unica is null
       or (p_data_unica < public.hoje_sp()
           and not (coalesce(v_antes.data_unica = p_data_unica and not v_antes.so_neste_dia, false)
                    and not v_so_dia)) then
      perform public._erro('repeticao_invalida', 'Escolha uma data de hoje em diante.');
    end if;
    if p_data_unica > (public.hoje_sp() + interval '3 months')::date then
      perform public._erro('repeticao_invalida', 'Escolha uma data até 3 meses à frente.');
    end if;
    v_data := p_data_unica;
  end if;

  if v_so_dia and p_repeticao <> 'uma_vez' then
    perform public._erro('repeticao_invalida', '"Vale só neste dia" é só para missão de uma vez só.');
  end if;

  -- Sem dizer nada, fica como estava. Autonomia é de missão que vira hábito: a de uma vez só não tem.
  if p_autonomia and p_repeticao = 'uma_vez' then
    perform public._erro('autonomia_invalida', 'Autonomia é para missão que se repete.');
  end if;
  v_autonomia := p_repeticao <> 'uma_vez' and coalesce(p_autonomia, exists (
    select 1 from public.missoes_jogadores where missao_id = v_id and autonomia_desde is not null));

  v_etapas := (select coalesce(array_agg(trim(e) order by ord), '{}')
               from unnest(coalesce(p_etapas, '{}')) with ordinality as t(e, ord));
  if cardinality(coalesce(p_etapas, '{}')) > 6
     or exists (select 1 from unnest(coalesce(p_etapas, '{}')) e where e is null)
     or not public._etapas_validas(v_etapas) then
    perform public._erro('etapas_invalidas', 'Use até 6 etapas, cada uma com até 80 letras.');
  end if;

  v_jogadores := (select array_agg(distinct j) from unnest(p_jogadores) j where j is not null);
  if v_jogadores is null
     or (select count(*) from public.jogadores
          where id = any (v_jogadores) and guilda_id = p_guilda_id) <> cardinality(v_jogadores) then
    perform public._erro('jogadores_invalidos', 'Escolha jogadores desta guilda.');
  end if;

  -- Quem estava na missão e quem entra: o total de hoje pode mudar para os dois.
  v_conferir := v_jogadores || array(select jogador_id from public.missoes_jogadores where missao_id = v_id);

  if v_id is null then
    insert into public.missoes (guilda_id, titulo, icone, habilidade, dificuldade, moedas, confirmacao, periodo,
                                horario, repeticao, dias_semana, data_unica, so_neste_dia, etapas, minutos, pedido, criado_por)
    values (p_guilda_id, trim(p_titulo), trim(p_icone), p_habilidade, p_dificuldade, p_moedas, p_confirmacao,
            p_periodo, p_horario, p_repeticao, v_dias, v_data, v_so_dia, v_etapas, p_minutos, v_pedido, v_uid)
    returning id into v_id;
  else
    update public.missoes
       set titulo = trim(p_titulo), icone = trim(p_icone), habilidade = p_habilidade, dificuldade = p_dificuldade,
           moedas = p_moedas, confirmacao = p_confirmacao, periodo = p_periodo, horario = p_horario,
           repeticao = p_repeticao, dias_semana = v_dias, data_unica = v_data,
           so_neste_dia = v_so_dia, etapas = v_etapas,
           minutos = p_minutos, pedido = v_pedido, atualizado_por = v_uid, atualizado_em = now()
     where id = v_id;

    -- Daqui para frente: só as pendentes que ainda valem são refeitas (de todos os jogadores, inclusive quem saiu).
    -- A sem prazo que ficou de antes também, para nunca ficarem duas iguais.
    delete from public.missoes_dia o
     where o.missao_id = v_id and o.status = 'pendente' and not public._encerrada(o, public.hoje_sp());
    delete from public.missoes_jogadores where missao_id = v_id and jogador_id <> all (v_jogadores);
  end if;

  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select v_id, j, p_guilda_id from unnest(v_jogadores) j
  on conflict (missao_id, jogador_id) do nothing;

  if v_autonomia then
    -- Quem já tinha o selo mantém a data em que ganhou.
    with n as (
      update public.missoes_jogadores set autonomia_desde = public.hoje_sp()
       where missao_id = v_id and autonomia_desde is null returning jogador_id
    ) select array_agg(jogador_id order by jogador_id) into v_ganhou from n;
    perform public._criar_novidade(j, 'missao_sozinho',
              'Novo selo “Já sei fazer sozinho”: ' || trim(p_titulo) || '. Ela continua no seu dia e dá XP.', v_id)
       from unnest(v_ganhou) j;
  else
    update public.missoes_jogadores set autonomia_desde = null
     where missao_id = v_id and autonomia_desde is not null;
  end if;

  if p_repeticao = 'uma_vez' then
    -- Nasce já na data escolhida, mesmo em outra semana, sem esperar a rotina de domingo.
    perform public.gerar_ocorrencias(v_id, v_data, v_data, true);
  else
    perform public.gerar_ocorrencias(v_id, public.hoje_sp(), public._fim_janela());
  end if;

  perform public._conferir_estrela(j, public.hoje_sp()) from (select distinct unnest(v_conferir) as j order by j) x;
  perform public._conferir_chefe(j, public.inicio_semana(public.hoje_sp()))
     from (select distinct unnest(v_conferir) as j order by j) x;
  return v_id;
end;
$$;
revoke execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean)
  from public, anon;
grant execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean)
  to authenticated;

create or replace function public.meu_dia()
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
               'autonomia', o.autonomia,
               'etapas', m.etapas, 'minutos', m.minutos, 'pedido', m.pedido,
               'conta_para_chefe', public.conta_para_chefe(o),
               'ficou_de_antes', o.data < h.hoje, 'so_neste_dia', o.so_neste_dia,
               'recado', case when o.status = 'devolvida' then jsonb_build_object(
                 'texto', o.recado_devolucao,
                 'de', public.guardiao_para_o_jogador(o.guilda_id, o.devolvido_por)) end,
               'dica', case when o.status = 'pendente' and not o.uma_vez
                            then public._dica_do_guardiao(o.missao_id, o.jogador_id) end,
               'ajuda', case when o.status in ('pendente', 'devolvida') then (
                 select jsonb_build_object('etapa', a.etapa, 'esperando', a.respondido_em is null, 'resposta', a.resposta,
                                           'de', public.guardiao_para_o_jogador(a.guilda_id, a.respondido_por))
                   from public.pedidos_ajuda a where a.ocorrencia_id = o.id
                  order by (a.respondido_em is null) desc, a.criado_em desc, a.id limit 1) end)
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

-- RLS decide quem lê: o próprio jogador ou um Guardião da guilda.
create function public.ja_sei_fazer(p_jogador_id uuid)
returns table (missao_id uuid, titulo text, icone text, desde date)
language sql
stable
security invoker
set search_path = ''
as $$
  select m.id, m.titulo, m.icone, mj.autonomia_desde
    from public.missoes_jogadores mj
    join public.missoes m on m.id = mj.missao_id
   where mj.jogador_id = p_jogador_id and mj.autonomia_desde is not null and m.removida_em is null
   order by mj.autonomia_desde, m.titulo, m.id;
$$;
revoke execute on function public.ja_sei_fazer(uuid) from public, anon;
grant execute on function public.ja_sei_fazer(uuid) to authenticated;

-- Das últimas 14 vezes que a missão veio, quantas foram feitas no próprio dia, sem pedir ajuda e sem devolução.
-- Não é sequência: dia sem fazer só não soma. A de hoje só entra depois de feita.
create function public._vezes_sem_ajuda(p_missao_id uuid, p_jogador_id uuid)
returns int
language sql
stable
security invoker
set search_path = ''
as $$
  select count(*) filter (where u.contou_em = u.data and u.devolvido_em is null
                            and not exists (select 1 from public.pedidos_ajuda a where a.ocorrencia_id = u.id))::int
    from (select o.id, o.data, o.contou_em, o.devolvido_em
            from public.missoes_dia o
           where o.missao_id = p_missao_id and o.jogador_id = p_jogador_id
             and (o.data < public.hoje_sp() or (o.data = public.hoje_sp() and o.contou_em is not null))
           order by o.data desc limit 14) u;
$$;

create function public.quase_la(p_jogador_id uuid)
returns table (missao_id uuid, titulo text, icone text, vezes int, de int)
language sql
stable
security invoker
set search_path = ''
as $$
  select m.id, m.titulo, m.icone, v.n, 14
    from public.missoes_jogadores mj
    join public.missoes m on m.id = mj.missao_id
    cross join lateral (select public._vezes_sem_ajuda(m.id, mj.jogador_id) as n) v
   where mj.jogador_id = p_jogador_id and mj.autonomia_desde is null
     and m.removida_em is null and m.repeticao <> 'uma_vez' and v.n >= 10
   order by v.n desc, m.titulo, m.id
   limit 1;
$$;

create function public.sem_ajuda_da_missao(p_missao_id uuid)
returns table (jogador_id uuid, nome text, vezes int, de int)
language sql
stable
security invoker
set search_path = ''
as $$
  select j.id, j.nome, public._vezes_sem_ajuda(m.id, j.id), 14
    from public.missoes m
    join public.missoes_jogadores mj on mj.missao_id = m.id
    join public.jogadores j on j.id = mj.jogador_id
   where m.id = p_missao_id and m.removida_em is null and m.repeticao <> 'uma_vez' and public.eh_guardiao(m.guilda_id)
   order by j.nome, j.id;
$$;

revoke execute on function public._vezes_sem_ajuda(uuid, uuid), public.quase_la(uuid), public.sem_ajuda_da_missao(uuid)
  from public, anon;
grant execute on function public._vezes_sem_ajuda(uuid, uuid), public.quase_la(uuid), public.sem_ajuda_da_missao(uuid)
  to authenticated;
