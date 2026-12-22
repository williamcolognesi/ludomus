-- US-B03 · Geração das ocorrências da semana
--
-- gerar_ocorrencias  interna: cria as ocorrências de uma missão num intervalo, sem duplicar
-- gerar_semana       a rotina de domingo chama para a semana seguinte (só service_role)
-- _fim_janela        até que domingo criar e editar missão devem gerar

-- A data casa com a regra de repetição? (0 = domingo … 6 = sábado)
create function public._casa_regra(
  p_repeticao  public.repeticao_missao,
  p_dias       smallint[],
  p_data_unica date,
  p_data       date
)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case p_repeticao
    when 'todo_dia'    then true
    when 'dias_semana' then extract(dow from p_data)::smallint = any (p_dias)
    when 'uma_vez'     then p_data = p_data_unica
  end;
$$;

-- Domingo da última semana já gerada, nunca antes do domingo desta semana.
create function public._fim_janela()
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    public.inicio_semana(public.hoje_sp()) + 6,
    (select max(semana) + 6 from public.semanas_geradas)
  );
$$;

-- Cria as ocorrências da missão entre p_de e p_ate para cada jogador dela. Devolve quantas criou.
-- Sem p_permitir_passado (usado só no seed), nunca cria antes de hoje. Missão removida não gera nada.
create function public.gerar_ocorrencias(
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
                                  horario, confirmacao, xp, moedas)
  select m.guilda_id, m.id, mj.jogador_id, d::date, m.titulo, m.icone, m.habilidade, m.periodo,
         m.horario, m.confirmacao, public.xp_da_dificuldade(m.dificuldade), m.moedas
  from public.missoes m
  join public.missoes_jogadores mj on mj.missao_id = m.id
  cross join generate_series(v_de, p_ate, interval '1 day') d
  where m.id = p_missao_id
    and m.removida_em is null
    and public._casa_regra(m.repeticao, m.dias_semana, m.data_unica, d::date)
  on conflict (missao_id, jogador_id, data) do nothing;

  get diagnostics v_qtde = row_count;
  return v_qtde;
end;
$$;

-- Gera a semana que começa em p_segunda para todas as missões ativas e registra a semana. Idempotente.
create function public.gerar_semana(p_segunda date)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int := 0;
  v_id    uuid;
begin
  if p_segunda is null or extract(isodow from p_segunda) <> 1 then
    perform public._erro('data_nao_e_segunda', 'A semana começa na segunda-feira.');
  end if;

  for v_id in select id from public.missoes where removida_em is null loop
    v_total := v_total + public.gerar_ocorrencias(v_id, p_segunda, p_segunda + 6);
  end loop;

  insert into public.semanas_geradas (semana) values (p_segunda) on conflict (semana) do nothing;
  return v_total;
end;
$$;

revoke execute on function
  public._casa_regra(public.repeticao_missao, smallint[], date, date),
  public._fim_janela(),
  public.gerar_ocorrencias(uuid, date, date, boolean),
  public.gerar_semana(date)
from public, anon, authenticated;

grant execute on function public.gerar_semana(date) to service_role;
