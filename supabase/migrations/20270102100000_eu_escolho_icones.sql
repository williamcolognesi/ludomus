-- US-J10, US-D02 · Eu escolho: um ícone por opção
--
-- salvar_missao   ganhou p_opcoes_icones: 3 ícones, na ordem das opções. Nulo mantém; na missão nova, livro nas 3.
-- escolher_opcao  a missão do dia passa a usar o ícone da opção
-- meu_dia         "opcoes_icones" ao lado de "opcoes"
--
-- Na lista do painel, a missão continua com o ícone de lista (missoes.icone = 'choice').
-- Erros: icone_invalido e os que já existiam.

create function public._icones_validos(p_icones text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p_icones is not null
     and not exists (select 1 from unnest(p_icones) i where i is null or char_length(trim(i)) not between 1 and 30);
$$;
revoke execute on function public._icones_validos(text[]) from public, anon, authenticated;
grant execute on function public._icones_validos(text[]) to service_role;

alter table public.missoes add column opcoes_icones text[] not null default '{}';
update public.missoes set opcoes_icones = array_fill('book'::text, array[3]) where opcoes <> '{}';
alter table public.missoes add constraint missoes_opcoes_icones_check
  check (public._icones_validos(opcoes_icones) and cardinality(opcoes_icones) = cardinality(opcoes));
comment on column public.missoes.opcoes_icones is 'Eu escolho: o ícone de cada opção, na mesma ordem. Vazio na missão comum.';

drop function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean, text[]);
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
  p_autonomia   boolean default null,
  p_opcoes      text[] default null,
  p_opcoes_icones text[] default null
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
  v_opcoes    text[];
  v_icones    text[] := '{}';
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

  -- Eu escolho (1 de 3). Nulo mantém como estava; vazio volta a ser uma missão comum.
  v_opcoes := case when p_opcoes is null then coalesce(v_antes.opcoes, '{}')
                   else array(select coalesce(public._limpar_texto(x), '') from unnest(p_opcoes) with ordinality t(x, n) order by n) end;
  if v_opcoes <> '{}' then
    if not public._opcoes_validas(v_opcoes) then
      perform public._erro('opcoes_invalidas', 'Escreva 3 opções diferentes, de 3 a 60 letras cada.');
    end if;
    -- Um ícone por opção. Sem dizer nada, fica como estava; na missão nova, o livro.
    v_icones := case when p_opcoes_icones is not null
                     then array(select coalesce(trim(x), '') from unnest(p_opcoes_icones) with ordinality t(x, n) order by n)
                     when cardinality(v_antes.opcoes_icones) = 3 then v_antes.opcoes_icones
                     else array_fill('book'::text, array[3]) end;
    if not public._icones_validos(v_icones) or cardinality(v_icones) <> 3 then
      perform public._erro('icone_invalido', 'Escolha um ícone para cada opção.');
    end if;
    p_titulo := 'Eu escolho';
    p_icone := 'choice';
    p_etapas := '{}';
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
  if p_autonomia and (p_repeticao = 'uma_vez' or v_opcoes <> '{}') then
    perform public._erro('autonomia_invalida', case when p_repeticao = 'uma_vez' then 'Autonomia é para missão que se repete.'
                                                    else 'Autonomia não vale para "Eu escolho".' end);
  end if;
  v_autonomia := p_repeticao <> 'uma_vez' and v_opcoes = '{}' and coalesce(p_autonomia, exists (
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
                                horario, repeticao, dias_semana, data_unica, so_neste_dia, etapas, minutos, pedido, opcoes, opcoes_icones, criado_por)
    values (p_guilda_id, trim(p_titulo), trim(p_icone), p_habilidade, p_dificuldade, p_moedas, p_confirmacao,
            p_periodo, p_horario, p_repeticao, v_dias, v_data, v_so_dia, v_etapas, p_minutos, v_pedido, v_opcoes, v_icones, v_uid)
    returning id into v_id;
  else
    update public.missoes
       set titulo = trim(p_titulo), icone = trim(p_icone), habilidade = p_habilidade, dificuldade = p_dificuldade,
           moedas = p_moedas, confirmacao = p_confirmacao, periodo = p_periodo, horario = p_horario,
           repeticao = p_repeticao, dias_semana = v_dias, data_unica = v_data,
           so_neste_dia = v_so_dia, etapas = v_etapas,
           minutos = p_minutos, pedido = v_pedido, opcoes = v_opcoes, opcoes_icones = v_icones, atualizado_por = v_uid, atualizado_em = now()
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
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean, text[], text[]) from public, anon;
grant execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text, boolean, text[], text[]) to authenticated;

create or replace function public.escolher_opcao(p_ocorrencia_id uuid, p_opcao int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  o         public.missoes_dia;
  v_opcoes  text[];
  v_icones  text[];
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode escolher a missão.');
  end if;
  select * into o from public.missoes_dia where id = p_ocorrencia_id and jogador_id = v_jogador for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;
  if o.data > public.hoje_sp() then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status <> 'pendente' then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  -- Sem conferir se o dia acabou: a escolha feita sem internet pode chegar depois, junto com o "Terminei".
  select opcoes, opcoes_icones into v_opcoes, v_icones from public.missoes where id = o.missao_id and removida_em is null;
  if p_opcao is null or p_opcao not between 1 and coalesce(cardinality(v_opcoes), 0) then
    perform public._erro('escolha_invalida', 'Escolha uma das 3 opções.');
  end if;
  update public.missoes_dia set escolha = p_opcao, titulo = v_opcoes[p_opcao], icone = v_icones[p_opcao] where id = o.id;
end;
$$;

create or replace function public.meu_dia()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'jogador',   jsonb_build_object('id', j.id, 'nome', j.nome, 'versao', j.versao),
    'heroi',     jsonb_build_object('estilo', j.estilo_heroi, 'usando', public._itens_em_uso(j.id)),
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
    'agenda',    coalesce((
      select jsonb_agg(jsonb_build_object('id', a.id, 'tipo', a.tipo, 'titulo', a.titulo, 'data', a.data,
                                          'horario', a.horario, 'faltam_dias', a.data - h.hoje)
                       order by a.data, a.horario nulls last, a.criado_em, a.id)
        from public.agenda_jogadores aj join public.agenda_escolar a on a.id = aj.agenda_id
       where aj.jogador_id = j.id and a.data between h.hoje and h.hoje + 7), '[]'::jsonb),
    'pode_ordenar', (select coalesce(jsonb_agg(p order by p), '[]'::jsonb)
                       from unnest(enum_range(null::public.periodo_dia)) p where public._pode_ordenar(j.id, p)),
    'missoes',   coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', o.id, 'titulo', o.titulo, 'icone', o.icone, 'periodo', o.periodo, 'horario', o.horario,
               'confirmacao', o.confirmacao, 'status', o.status, 'xp', o.xp, 'moedas', o.moedas,
               'autonomia', o.autonomia,
               'etapas', m.etapas, 'minutos', m.minutos, 'pedido', m.pedido,
               'opcoes', case when o.status = 'pendente' then m.opcoes else '{}' end, 'escolha', o.escolha,
               'opcoes_icones', case when o.status = 'pendente' then m.opcoes_icones else '{}' end,
               'conta_para_chefe', public.conta_para_chefe(o),
               'ficou_de_antes', o.data < h.hoje, 'so_neste_dia', o.so_neste_dia,
               'recado', case when o.status = 'devolvida' then jsonb_build_object(
                 'texto', o.recado_devolucao,
                 'de', public.guardiao_para_o_jogador(o.guilda_id, o.devolvido_por)) end,
               'dica', case when o.status = 'pendente' and not o.uma_vez
                            then public._dica_do_guardiao(o.missao_id, o.jogador_id, case when m.opcoes <> '{}' then o.titulo end) end,
               'ajuda', case when o.status in ('pendente', 'devolvida') then (
                 select jsonb_build_object('etapa', a.etapa, 'esperando', a.respondido_em is null, 'resposta', a.resposta,
                                           'de', public.guardiao_para_o_jogador(a.guilda_id, a.respondido_por))
                   from public.pedidos_ajuda a where a.ocorrencia_id = o.id and a.escolha = coalesce(o.escolha, 0)
                  order by (a.respondido_em is null) desc, a.criado_em desc, a.id limit 1) end)
             order by o.periodo, array_position(d.ocorrencias, o.id) nulls last, o.horario nulls last, o.data, m.criado_em, m.id, o.id)
        from public.missoes_dia o
        join public.missoes m on m.id = o.missao_id
        left join public.ordem_do_dia d on d.jogador_id = o.jogador_id and d.periodo = o.periodo and d.data = h.hoje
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
