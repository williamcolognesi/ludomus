-- US-B03 · Cadastro de missões pelo Guardião
--
-- salvar_missao   cria (p_missao_id nulo) ou edita. Editar vale daqui para frente.
-- remover_missao  marca a missão como removida. Nada que o jogador ganhou é tirado.
--
-- Erros (chave na mensagem, texto no HINT):
--   sem_permissao          quem chamou não é Guardião desta guilda
--   missao_nao_encontrada  missão de outra guilda, inexistente ou já removida
--   titulo_invalido        título vazio ou com mais de 60 caracteres
--   icone_invalido         ícone vazio ou com mais de 30 caracteres
--   jogadores_invalidos    nenhum jogador, ou jogador que não é desta guilda
--   habilidade_invalida    habilidade que não existe
--   periodo_invalido       sem período
--   moedas_invalidas       fora de 0 a 1000
--   repeticao_invalida     sem repetição, dias da semana ausentes ou fora de 0–6, data única ausente ou no passado
--   etapas_invalidas       mais de 6 etapas, ou etapa vazia ou com mais de 80 caracteres
--   minutos_invalidos      fora de 1 a 240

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
  p_missao_id   uuid default null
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
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;

  if v_id is not null then
    perform 1 from public.missoes
     where id = v_id and guilda_id = p_guilda_id and removida_em is null
       for update;
    if not found then
      perform public._erro('missao_nao_encontrada', 'Essa missão não existe mais.');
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

  if p_repeticao is null then
    perform public._erro('repeticao_invalida', 'Escolha quando a missão se repete.');
  elsif p_repeticao = 'dias_semana' then
    if p_dias_semana is null or cardinality(p_dias_semana) = 0
       or not (p_dias_semana <@ array[0, 1, 2, 3, 4, 5, 6]::smallint[]) then
      perform public._erro('repeticao_invalida', 'Escolha pelo menos um dia da semana.');
    end if;
    v_dias := (select array_agg(distinct d order by d) from unnest(p_dias_semana) d);
  elsif p_repeticao = 'uma_vez' then
    if p_data_unica is null or p_data_unica < public.hoje_sp() then
      perform public._erro('repeticao_invalida', 'Escolha uma data de hoje em diante.');
    end if;
    v_data := p_data_unica;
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

  if v_id is null then
    insert into public.missoes (guilda_id, titulo, icone, habilidade, dificuldade, moedas, confirmacao, periodo,
                                horario, repeticao, dias_semana, data_unica, etapas, minutos, criado_por)
    values (p_guilda_id, trim(p_titulo), trim(p_icone), p_habilidade, p_dificuldade, p_moedas, p_confirmacao,
            p_periodo, p_horario, p_repeticao, v_dias, v_data, v_etapas, p_minutos, v_uid)
    returning id into v_id;
  else
    update public.missoes
       set titulo = trim(p_titulo), icone = trim(p_icone), habilidade = p_habilidade, dificuldade = p_dificuldade,
           moedas = p_moedas, confirmacao = p_confirmacao, periodo = p_periodo, horario = p_horario,
           repeticao = p_repeticao, dias_semana = v_dias, data_unica = v_data, etapas = v_etapas,
           minutos = p_minutos, atualizado_por = v_uid, atualizado_em = now()
     where id = v_id;

    -- Daqui para frente: só as pendentes de hoje em diante são refeitas (de todos os jogadores, inclusive quem saiu).
    delete from public.missoes_dia
     where missao_id = v_id and status = 'pendente' and data >= public.hoje_sp();
    delete from public.missoes_jogadores where missao_id = v_id;
  end if;

  insert into public.missoes_jogadores (missao_id, jogador_id, guilda_id)
  select v_id, j, p_guilda_id from unnest(v_jogadores) j;

  perform public.gerar_ocorrencias(v_id, public.hoje_sp(), public._fim_janela());
  return v_id;
end;
$$;

create function public.remover_missao(p_missao_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_guilda uuid;
begin
  perform public._exigir_guardiao_logado();

  select guilda_id into v_guilda
    from public.missoes
   where id = p_missao_id and removida_em is null
     for update;
  if v_guilda is null or not public.eh_guardiao(v_guilda) then
    perform public._erro('missao_nao_encontrada', 'Essa missão não existe mais.');
  end if;

  update public.missoes set removida_em = now(), atualizado_por = (select auth.uid()), atualizado_em = now()
   where id = p_missao_id;
  delete from public.missoes_dia
   where missao_id = p_missao_id and status = 'pendente' and data >= public.hoje_sp();
end;
$$;

revoke execute on function
  public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao, public.confirmacao_missao,
                       text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid),
  public.remover_missao(uuid)
from public, anon;
grant execute on function
  public.salvar_missao(uuid, text, text, uuid[], public.periodo_dia, public.repeticao_missao, public.confirmacao_missao,
                       text, public.dificuldade_missao, int, time, smallint[], date, text[], int, uuid),
  public.remover_missao(uuid)
to authenticated;
