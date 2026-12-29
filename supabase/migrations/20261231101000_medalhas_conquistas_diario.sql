-- US-J08, US-D03 · Medalhas, Conquistas, Meu diário e Elogiar
--
-- medalhas / medalhas_jogador   as 8 medalhas e quem já ganhou. Medalha ganha nunca sai
-- _conferir_medalhas            roda sozinha quando entra XP de missão, estrela do dia, chefe vencido ou ideia aprovada
-- minhas_conquistas             tudo o que a tela Conquistas mostra
-- meu_diario(mes)               os dias do mês, com as missões de cada um
-- elogiar_missao                recado de parabéns depois da aprovação, um por missão. Chega em Novidades e Conquistas
-- missoes_por_mes e lancamentos_xp.missoes   guardam as contagens quando a limpeza de 12 meses apaga as missões
--
-- Chaves de erro: ocorrencia_nao_encontrada, missao_nao_concluida, recado_invalido, missao_ja_elogiada, nao_e_jogador

-- ---------------------------------------------------------------------------
-- Contagens que a limpeza de 12 meses não pode diminuir
-- ---------------------------------------------------------------------------
alter table public.lancamentos_xp add column missoes int not null default 1 check (missoes > 0);
comment on column public.lancamentos_xp.missoes is 'Quantas missões confirmadas este lançamento soma: 1, ou o total das que já saíram na limpeza.';

create table public.missoes_por_mes (
  jogador_id uuid not null,
  mes        date not null check (extract(day from mes) = 1),
  guilda_id  uuid not null,
  missoes    int not null check (missoes > 0),
  primary key (jogador_id, mes),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index missoes_por_mes_guilda_idx on public.missoes_por_mes (guilda_id);
comment on table public.missoes_por_mes is 'Missões confirmadas que já saíram na limpeza de 12 meses, somadas por mês, para o recorde.';

-- ---------------------------------------------------------------------------
-- Medalhas
-- ---------------------------------------------------------------------------
create table public.medalhas (
  codigo    text primary key,
  nome_kid  text not null,
  nome_teen text not null,
  meta      smallint not null check (meta > 0),
  ordem     smallint not null unique
);
comment on table public.medalhas is 'As 8 medalhas. A meta do Caçador de chefes é o total de chefes do rodízio.';
insert into public.medalhas (codigo, nome_kid, nome_teen, meta, ordem) values
  ('primeira_missao',  'Primeira missão',   'Primeira missão',   1,  1),
  ('sete_estrelas',    '7 estrelas',        '7 estrelas',        7,  2),
  ('primeiro_chefe',   'Primeiro chefe',    'Primeiro chefe',    1,  3),
  ('ideia_aprovada',   'Ideia aprovada',    'Ideia aprovada',    1,  4),
  ('semana_cheia',     'Semana cheia',      'Semana cheia',      5,  5),
  ('dez_estudos',      '10 de estudos',     '10 de intelecto',   10, 6),
  ('cinquenta',        '50 missões',        '50 missões',        50, 7),
  ('cacador_chefes',   'Caçador de chefes', 'Caçador de chefes', 4,  8);

create table public.medalhas_jogador (
  jogador_id uuid not null,
  medalha    text not null references public.medalhas (codigo),
  guilda_id  uuid not null,
  ganha_em   timestamptz not null default now(),
  primary key (jogador_id, medalha),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index medalhas_jogador_guilda_idx on public.medalhas_jogador (guilda_id);
create index medalhas_jogador_medalha_idx on public.medalhas_jogador (medalha);
comment on table public.medalhas_jogador is 'Medalhas ganhas. Ficam para sempre.';

alter table public.medalhas enable row level security;
alter table public.medalhas_jogador enable row level security;
alter table public.missoes_por_mes enable row level security;
revoke all on public.medalhas, public.medalhas_jogador, public.missoes_por_mes from anon, authenticated;
grant select on public.medalhas, public.medalhas_jogador, public.missoes_por_mes to authenticated;
grant select, insert, update, delete on public.medalhas, public.medalhas_jogador, public.missoes_por_mes to service_role;
create policy medalhas_select on public.medalhas for select to authenticated using (true);
create policy medalhas_jogador_select on public.medalhas_jogador
  for select to authenticated using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());
create policy missoes_por_mes_select on public.missoes_por_mes
  for select to authenticated using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

-- Quanto o jogador já fez de cada medalha. Só missão confirmada conta: é a que lança XP.
create function public._progresso_das_medalhas(p_jogador_id uuid)
returns table (medalha text, feitas int, meta int)
language sql
stable
security invoker
set search_path = ''
as $$
  with x as (
    select coalesce(sum(missoes), 0)::int as total,
           coalesce(sum(missoes) filter (where habilidade = 'estudos'), 0)::int as estudos
      from public.lancamentos_xp where jogador_id = p_jogador_id
  ), e as (
    select coalesce(sum(n), 0)::int as total, coalesce(max(n), 0)::int as semana
      from (select count(*) as n from public.lancamentos_estrelas
             where jogador_id = p_jogador_id and tipo = 'dia' group by public.inicio_semana(data)) s
  ), c as (
    select count(distinct chefe)::int as chefes from public.chefes_semana
     where jogador_id = p_jogador_id and derrotado_em is not null
  )
  select m.codigo,
         case m.codigo
           when 'primeira_missao' then x.total
           when 'cinquenta'       then x.total
           when 'dez_estudos'     then x.estudos
           when 'sete_estrelas'   then e.total
           when 'semana_cheia'    then e.semana
           when 'primeiro_chefe'  then c.chefes
           when 'cacador_chefes'  then c.chefes
           when 'ideia_aprovada'  then (select count(*)::int from public.sugestoes s
                                         where s.jogador_id = p_jogador_id and s.status = 'virou_missao')
         end,
         case m.codigo when 'cacador_chefes' then (select count(*)::int from public.chefes) else m.meta end
    from public.medalhas m cross join x cross join e cross join c;
$$;

create function public._conferir_medalhas(p_jogador_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
begin
  -- Duas confirmações ao mesmo tempo: a segunda espera e conta a primeira.
  perform pg_advisory_xact_lock(hashtextextended('medalha:' || p_jogador_id::text, 0));
  for r in
    with novas as (
      insert into public.medalhas_jogador (jogador_id, medalha, guilda_id)
      select j.id, p.medalha, j.guilda_id
        from public.jogadores j cross join lateral public._progresso_das_medalhas(j.id) p
       where j.id = p_jogador_id and p.feitas >= p.meta
      on conflict do nothing
      returning medalha)
    select case j.versao when 'kid' then m.nome_kid || '!' else m.nome_teen end as nome
      from novas n join public.medalhas m on m.codigo = n.medalha join public.jogadores j on j.id = p_jogador_id
     order by m.ordem
  loop
    perform public._criar_novidade(p_jogador_id, 'medalha', 'Medalha nova: ' || r.nome);
  end loop;
end;
$$;

create function public._ao_ganhar_medalha()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._conferir_medalhas(new.jogador_id);
  return null;
end;
$$;

-- No fim da transação: a trava da medalha é sempre a última, depois das travas da estrela e do chefe.
create constraint trigger confere_medalhas after insert on public.lancamentos_xp
  deferrable initially deferred for each row when (new.ocorrencia_id is not null) execute function public._ao_ganhar_medalha();
create constraint trigger confere_medalhas after insert on public.lancamentos_estrelas
  deferrable initially deferred for each row when (new.tipo = 'dia') execute function public._ao_ganhar_medalha();
create constraint trigger confere_medalhas after update on public.chefes_semana
  deferrable initially deferred for each row when (old.derrotado_em is null and new.derrotado_em is not null)
  execute function public._ao_ganhar_medalha();
create constraint trigger confere_medalhas after update on public.sugestoes
  deferrable initially deferred for each row when (old.status = 'esperando' and new.status = 'virou_missao')
  execute function public._ao_ganhar_medalha();

-- ---------------------------------------------------------------------------
-- Elogiar: o recado de parabéns depois da aprovação
-- ---------------------------------------------------------------------------
alter table public.missoes_dia
  add column elogiado_por uuid references auth.users (id) on delete set null,
  add column elogiado_em  timestamptz,
  add constraint missoes_dia_elogio_check check (elogiado_em is null or recado_aprovacao is not null);
create index missoes_dia_recado_idx on public.missoes_dia (jogador_id, coalesce(elogiado_em, aprovado_em) desc)
  where recado_aprovacao is not null;
comment on column public.missoes_dia.elogiado_em is 'Recado mandado depois da aprovação (Elogiar). Nulo: o recado, se houver, veio com a aprovação.';

create function public.elogiar_missao(p_ocorrencia_id uuid, p_recado text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_recado text := public._limpar_texto(p_recado);
  v_de     text;
  o        public.missoes_dia;
begin
  select * into o from public.missoes_dia where id = p_ocorrencia_id for update;
  if not found or not public.eh_guardiao(o.guilda_id) then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está na sua guilda.');
  end if;
  if o.status <> 'concluida' then
    perform public._erro('missao_nao_concluida', 'Dá para elogiar depois que a missão for aprovada.');
  end if;
  if v_recado is null or char_length(v_recado) not between 2 and 280 then
    perform public._erro('recado_invalido', 'Escreva um recado de 2 a 280 letras.');
  end if;
  if o.recado_aprovacao is not null then
    -- Toque duplo: o mesmo recado já foi.
    if o.recado_aprovacao = v_recado and coalesce(o.elogiado_por, o.aprovado_por) = v_uid then
      return;
    end if;
    perform public._erro('missao_ja_elogiada', 'Essa missão já tem um recado de parabéns.');
  end if;

  update public.missoes_dia set recado_aprovacao = v_recado, elogiado_por = v_uid, elogiado_em = now() where id = o.id;
  v_de := public.guardiao_para_o_jogador(o.guilda_id, v_uid);
  perform public._criar_novidade(o.jogador_id, 'elogio', 'Recado · ' || v_de || ': “' || v_recado || '”', o.id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Conquistas
-- ---------------------------------------------------------------------------
create function public.minhas_conquistas()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'nivel',    (select to_jsonb(n) from public.nivel_do_heroi(j.id) n),
    'estrelas', public.saldo_estrelas(j.id),
    -- Ainda sem medalha: a tela explica como ganhar a primeira.
    'novo',     not exists (select 1 from public.medalhas_jogador t where t.jogador_id = j.id),
    'recado',   (select jsonb_build_object('texto', o.recado_aprovacao, 'missao', o.titulo,
                          'de', public.guardiao_para_o_jogador(o.guilda_id, coalesce(o.elogiado_por, o.aprovado_por)),
                          'em', coalesce(o.elogiado_em, o.aprovado_em))
                   from public.missoes_dia o
                  where o.jogador_id = j.id and o.recado_aprovacao is not null
                  order by coalesce(o.elogiado_em, o.aprovado_em) desc, o.id limit 1),
    'sei_fazer', (select coalesce(jsonb_agg(jsonb_build_object('titulo', s.titulo, 'icone', s.icone, 'desde', s.desde)
                                            order by s.desde, s.titulo), '[]')
                    from public.ja_sei_fazer(j.id) s),
    'quase_la', (select jsonb_build_object('titulo', q.titulo, 'vezes', q.vezes, 'de', q.de) from public.quase_la(j.id) q),
    'habilidades', (
      select jsonb_agg(jsonb_build_object(
               'codigo', h.codigo, 'nome', case j.versao when 'kid' then h.nome_kid else h.nome_teen end,
               'nivel', n.numero, 'xp', n.xp, 'xp_do_proximo', n.xp_do_proximo) order by h.ordem)
        from public.habilidades h
        cross join lateral public.nivel_do_xp(coalesce((
          select sum(l.xp) from public.lancamentos_xp l where l.jogador_id = j.id and l.habilidade = h.codigo), 0)::int, 50) n),
    -- "faltam" só nas que se contam uma a uma.
    'medalhas', (
      select jsonb_agg(jsonb_build_object(
               'codigo', m.codigo, 'nome', case j.versao when 'kid' then m.nome_kid else m.nome_teen end,
               'ganha_em', t.ganha_em,
               'faltam', case when t.ganha_em is null and m.codigo in ('sete_estrelas', 'dez_estudos', 'cinquenta', 'cacador_chefes')
                              then greatest(p.meta - p.feitas, 0) end) order by m.ordem)
        from public.medalhas m
        join public._progresso_das_medalhas(j.id) p on p.medalha = m.codigo
        left join public.medalhas_jogador t on t.jogador_id = j.id and t.medalha = m.codigo),
    'chefes', jsonb_build_object(
      'total', (select count(*) from public.chefes),
      'vencidos', (select coalesce(jsonb_agg(jsonb_build_object('codigo', v.codigo, 'nome', v.nome, 'em', v.em, 'vezes', v.vezes)
                                             order by v.em), '[]')
                     from (select k.codigo, k.nome, min(c.derrotado_em) as em, count(*) as vezes
                             from public.chefes_semana c join public.chefes k on k.codigo = c.chefe
                            where c.jogador_id = j.id and c.derrotado_em is not null group by k.codigo, k.nome) v)),
    'recordes', jsonb_build_object(
      'melhor_semana', (select max(s.n) from (select count(*) as n from public.lancamentos_estrelas l
                          where l.jogador_id = j.id and l.tipo = 'dia' group by public.inicio_semana(l.data)) s),
      'melhor_mes', (select jsonb_build_object('mes', s.mes, 'missoes', s.n)
                       from (select q.mes, sum(q.n) as n
                               from (select t.mes, t.missoes as n from public.missoes_por_mes t where t.jogador_id = j.id
                                     union all
                                     select date_trunc('month', o.contou_em)::date, count(*) from public.missoes_dia o
                                      where o.jogador_id = j.id and o.contou_em is not null and o.status = 'concluida' group by 1) q
                              group by q.mes) s
                      order by s.n desc, s.mes desc limit 1)))
    from public.jogadores j
   where j.id = (select public.meu_jogador_id());
$$;

-- ---------------------------------------------------------------------------
-- Meu diário
-- ---------------------------------------------------------------------------
-- A missão feita aparece no dia em que a criança fez; a que não foi feita, no dia dela. A de uma vez só que ainda
-- está por fazer não aparece em dia que passou: ela continua no Meu dia.
create function public.meu_diario(p_mes date default null)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with h as (
    select public.hoje_sp() as hoje, date_trunc('month', coalesce(p_mes, public.hoje_sp()))::date as mes
  ), t as (
    select coalesce(o.contou_em, o.data) as dia, o.id, o.titulo, o.icone, o.periodo, o.horario,
           o.contou_em is not null as feita, public.situacao_missao(o) as situacao
      from h
      join public.missoes_dia o on o.jogador_id = (select public.meu_jogador_id())
      join public.missoes m on m.id = o.missao_id
     where coalesce(o.contou_em, o.data) between h.mes and least(h.hoje, (h.mes + interval '1 month')::date - 1)
       and (o.contou_em is not null
            or (m.removida_em is null and (o.data = h.hoje or public.situacao_missao(o) = 'nao_feita')))
  ), e as (
    select l.data as dia from h join public.lancamentos_estrelas l
        on l.jogador_id = (select public.meu_jogador_id()) and l.tipo = 'dia'
       and l.data >= h.mes and l.data < h.mes + interval '1 month'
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
    from h where (select public.meu_jogador_id()) is not null;
$$;

revoke execute on function public._conferir_medalhas(uuid), public._ao_ganhar_medalha() from public, anon, authenticated;
revoke execute on function public._progresso_das_medalhas(uuid), public.minhas_conquistas(), public.meu_diario(date),
  public.elogiar_missao(uuid, text) from public, anon;
grant execute on function public._progresso_das_medalhas(uuid), public.minhas_conquistas(), public.meu_diario(date),
  public.elogiar_missao(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Limpeza de 12 meses e baixar os dados: iguais aos anteriores, mais as contagens, as medalhas e os elogios
-- ---------------------------------------------------------------------------
create or replace function public._resumir_jogador(p_jogador_id uuid, p_corte date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_desde    timestamptz := p_corte::timestamp at time zone 'America/Sao_Paulo';
  v_hoje     date := public.hoje_sp();
  v_missoes  uuid[];
  v_pedidos  uuid[];
  v_guilda   uuid;
  v_soma     int;
  v_ultimo   timestamptz;
begin
  select array_agg(o.id) into v_missoes
    from public.missoes_dia o
    join public.missoes m on m.id = o.missao_id
   where o.jogador_id = p_jogador_id and o.data < p_corte
     and case o.status
           when 'aguardando' then false
           when 'concluida' then not exists (select 1 from public.lancamentos_xp x where x.ocorrencia_id = o.id and x.criado_em >= v_desde)
           else (public._encerrada(o, v_hoje) or m.removida_em is not null) and coalesce(o.devolvido_em < v_desde, true)
         end
     and not exists (select 1 from public.pedidos_ajuda a where a.ocorrencia_id = o.id and a.respondido_em is null)
     -- De uma vez só, dividida com um irmão que ainda não terminou: espera, senão ela voltaria para quem já fez.
     and not (o.uma_vez and m.removida_em is null and exists (
           select 1 from public.missoes_dia i
            where i.missao_id = o.missao_id and i.id <> o.id
              and (i.status = 'aguardando' or (i.status in ('pendente', 'devolvida') and not public._encerrada(i, v_hoje)))));
  select array_agg(id) into v_pedidos
    from public.pedidos_loja
   where jogador_id = p_jogador_id and status <> 'aguardando' and resolvido_em < v_desde;

  select guilda_id into v_guilda from public.jogadores where id = p_jogador_id;

  if exists (select 1 from public.lancamentos_moedas where ocorrencia_id = any (v_missoes) or pedido_id = any (v_pedidos)) then
    with fora as (
      delete from public.lancamentos_moedas
       where jogador_id = p_jogador_id
         and (tipo = 'saldo_anterior' or ocorrencia_id = any (v_missoes) or pedido_id = any (v_pedidos))
      returning valor, criado_em)
    select sum(valor), max(criado_em) into v_soma, v_ultimo from fora;
    if v_soma <> 0 then
      insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, criado_em)
      values (v_guilda, p_jogador_id, v_soma, 'saldo_anterior', v_ultimo);
    end if;
  end if;

  insert into public.lancamentos_xp as l (guilda_id, jogador_id, habilidade, xp, missoes, criado_em)
  select v_guilda, p_jogador_id, habilidade, sum(xp), sum(missoes), max(criado_em)
    from public.lancamentos_xp where ocorrencia_id = any (v_missoes) group by habilidade
  on conflict (jogador_id, habilidade) where ocorrencia_id is null
  do update set xp = l.xp + excluded.xp, missoes = l.missoes + excluded.missoes, criado_em = greatest(l.criado_em, excluded.criado_em);

  -- O recorde do mês não diminui.
  insert into public.missoes_por_mes as t (jogador_id, mes, guilda_id, missoes)
  select p_jogador_id, date_trunc('month', contou_em)::date, v_guilda, count(*)
    from public.missoes_dia where id = any (v_missoes) and contou_em is not null and status = 'concluida' group by 2
  on conflict (jogador_id, mes) do update set missoes = t.missoes + excluded.missoes;

  -- O XP de cada missão sai junto com ela.
  delete from public.missoes_dia where id = any (v_missoes);
  delete from public.pedidos_loja where id = any (v_pedidos);
end;
$$;

create or replace function public.dados_do_jogador(p_jogador_id uuid)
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
    'itens_do_heroi', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.comprado_em, x.item), '[]')
      from public.itens_jogador x where x.jogador_id = j.id),
    'medalhas', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.ganha_em, x.medalha), '[]')
      from public.medalhas_jogador x where x.jogador_id = j.id),
    'missoes_por_mes', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.mes), '[]')
      from public.missoes_por_mes x where x.jogador_id = j.id),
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
    'escolhe_a_ordem', (select coalesce(jsonb_agg(x.periodo order by x.periodo), '[]')
      from public.ordem_livre x where x.jogador_id = j.id),
    'agenda_escolar', (select coalesce(jsonb_agg(public._para_baixar(to_jsonb(x)) order by x.data, x.id), '[]')
      from public.agenda_escolar x join public.agenda_jogadores aj on aj.agenda_id = x.id where aj.jogador_id = j.id),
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

create or replace function public.meus_dados()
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
        union all select guilda_id, 'elogiou_missao', titulo, elogiado_em from public.missoes_dia where elogiado_por = v_uid
        union all select guilda_id, 'devolveu_missao', titulo, devolvido_em from public.missoes_dia where devolvido_por = v_uid
        union all select guilda_id, 'criou_recompensa', titulo, criado_em from public.recompensas where criado_por = v_uid
        union all select guilda_id, 'mudou_recompensa', titulo, atualizado_em from public.recompensas where atualizado_por = v_uid
        union all select guilda_id, 'respondeu_pedido_da_loja', titulo, resolvido_em from public.pedidos_loja where resolvido_por = v_uid
        union all select guilda_id, 'respondeu_ideia', titulo, respondido_em from public.sugestoes where respondido_por = v_uid
        union all select guilda_id, 'criou_combinado', titulo, criado_em from public.combinados where criado_por = v_uid
        union all select guilda_id, 'mudou_combinado', titulo, alterado_em from public.combinados where alterado_por = v_uid
        union all select guilda_id, 'pausou_combinado', titulo, pausado_em from public.combinados where pausado_por = v_uid
        union all select guilda_id, 'encerrou_combinado', titulo, encerrado_em from public.combinados where encerrado_por = v_uid
        union all select guilda_id, 'criou_agenda', titulo, criado_em from public.agenda_escolar where criado_por = v_uid
        union all select guilda_id, 'mudou_agenda', titulo, atualizado_em from public.agenda_escolar where atualizado_por = v_uid
        union all select a.guilda_id, 'respondeu_ajuda', o.titulo, a.respondido_em
          from public.pedidos_ajuda a join public.missoes_dia o on o.id = a.ocorrencia_id where a.respondido_por = v_uid
        union all select guilda_id, 'aviso_da_guilda', titulo, criado_em from public.alertas where autor_id = v_uid
      ) q join public.guildas g on g.id = q.guilda_id
     where q.em is not null and public.eh_guardiao(q.guilda_id)));
end;
$$;
