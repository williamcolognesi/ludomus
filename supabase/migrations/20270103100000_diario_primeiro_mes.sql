-- US-J08 · Meu diário: as setas de mês voltam até o mês da primeira missão do jogador.
-- Igual à anterior, mais `primeiro_mes`.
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
    -- Até onde a seta de voltar vai. Sem missão ainda, é o mês atual.
    'primeiro_mes', (select date_trunc('month', coalesce(min(p.dia), h.hoje))::date
                       from public._missoes_dos_dias(h.id, date '0001-01-01', h.hoje) p),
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
