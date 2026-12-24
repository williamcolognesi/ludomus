-- US-D03, US-B03, US-D02 · Nome do Guardião para o jogador, nível do herói e "Pedido para o jogador"
--
-- guardiao_para_o_jogador(guilda, usuario)  "Mãe Ana", "Avô José"; com Outro, só o primeiro nome ("Rosa").
--                                           Nulo se a pessoa não está mais na guilda.
-- nivel_do_xp(xp, passo)                    subir do nível n para o n+1 custa passo × n, contado dentro do nível:
--                                           100 no herói, 50 em cada habilidade.
-- nivel_do_heroi(jogador)                   número, título da faixa, XP dentro do nível e XP para o próximo.
--
-- Erro novo em salvar_missao: pedido_invalido (mais de 80 letras).

create function public.guardiao_para_o_jogador(p_guilda_id uuid, p_usuario_id uuid)
returns text
language sql
stable
security invoker
set search_path = ''
as $$
  select concat_ws(' ', case gg.papel
           when 'mae' then 'Mãe' when 'pai' then 'Pai' when 'avo_fem' then 'Avó' when 'avo_masc' then 'Avô'
           when 'tia' then 'Tia' when 'tio' then 'Tio' when 'professora' then 'Professora'
           when 'professor' then 'Professor' end,
         split_part(trim(g.nome), ' ', 1))
    from public.guardioes_guildas gg
    join public.guardioes g on g.id = gg.usuario_id
   where gg.guilda_id = p_guilda_id and gg.usuario_id = p_usuario_id;
$$;

create function public.nivel_do_xp(p_xp int, p_passo int, out numero int, out xp int, out xp_do_proximo int)
language sql
immutable
set search_path = ''
as $$
  -- O nível n começa em passo × n × (n - 1) / 2.
  select n, p_xp - p_passo * n * (n - 1) / 2, p_passo * n
    from (select floor((1 + sqrt(1 + 8 * p_xp::numeric / p_passo)) / 2)::int as n) t;
$$;

create function public.nivel_do_heroi(p_jogador_id uuid)
returns table (numero int, titulo text, xp int, xp_do_proximo int)
language sql
stable
security invoker
set search_path = ''
as $$
  select n.numero,
         case j.versao
           when 'kid' then case when n.numero >= 10 then 'Lenda' when n.numero >= 7 then 'Campeão'
                                when n.numero >= 4 then 'Aventureiro' else 'Aprendiz' end
           else            case when n.numero >= 10 then 'Lenda' when n.numero >= 7 then 'Elite'
                                when n.numero >= 4 then 'Veterano' else 'Novato' end
         end,
         n.xp, n.xp_do_proximo
    from public.jogadores j
   cross join lateral public.nivel_do_xp(
     coalesce((select sum(l.xp) from public.lancamentos_xp l where l.jogador_id = j.id), 0)::int, 100) n
   where j.id = p_jogador_id;
$$;

revoke execute on function public.guardiao_para_o_jogador(uuid, uuid), public.nivel_do_xp(int, int),
  public.nivel_do_heroi(uuid) from public, anon;
grant execute on function public.guardiao_para_o_jogador(uuid, uuid), public.nivel_do_xp(int, int),
  public.nivel_do_heroi(uuid) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Devolver: a novidade diz quem pediu
-- ---------------------------------------------------------------------------
create or replace function public.devolver_missao(p_ocorrencia_id uuid, p_recado text)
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
                                 coalesce(public.guardiao_para_o_jogador(o.guilda_id, v_uid), 'O Guardião')
                                   || ' pediu para revisar: ' || o.titulo, o.id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Pedido para o jogador
-- ---------------------------------------------------------------------------
alter table public.missoes add column pedido text
  check (char_length(trim(pedido)) between 1 and 80),
  add constraint missoes_pedido_so_com_prova check (pedido is null or confirmacao in ('foto', 'audio', 'frase'));
comment on column public.missoes.pedido is 'O que o jogador vê ao mandar a prova. Nulo: o app usa o texto padrão da prova e da faixa.';

drop function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean);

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
  p_pedido      text default null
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
    delete from public.missoes_jogadores where missao_id = v_id;
  end if;

  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select v_id, j, p_guilda_id from unnest(v_jogadores) j;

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
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text)
  from public, anon;
grant execute on function public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao,
  public.confirmacao_missao, text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid, boolean, text)
  to authenticated;
