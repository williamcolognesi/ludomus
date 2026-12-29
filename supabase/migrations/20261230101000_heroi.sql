-- US-J06 · Herói: acessórios comprados com estrelas e visual Fofo ou Radical
--
-- itens_heroi      o catálogo. Os comuns são de um visual só; os raros valem nos dois (a gravata, só no Fofo)
-- itens_jogador    o que cada jogador já tem e o que está usando. Item comprado nunca sai
-- meu_heroi        tudo o que a tela Herói mostra, com o estado de cada item
-- comprar_item     confere nível e estrelas e já coloca no herói. Tocar duas vezes compra uma vez só
-- usar_item        coloca ou tira. Um item por lugar: colocar o chapéu tira o laço, que continua guardado
-- trocar_visual    Fofo ou Radical, quando quiser. Nível e itens não mudam: os do outro visual ficam guardados
-- meu_dia          ganhou "heroi": o visual e os itens em uso
--
-- Chaves de erro: nao_e_jogador, item_nao_encontrado, item_bloqueado, sem_estrelas, visual_invalido

create table public.itens_heroi (
  codigo         text primary key,
  lugar          text not null check (lugar in ('cabeca', 'olhos', 'orelhas', 'boca', 'pescoco', 'corpo', 'costas', 'mao', 'pes', 'chao')),
  nivel          smallint not null check (nivel >= 1),
  preco          smallint not null check (preco > 0),
  raro           boolean not null default false,
  -- Nulo: não existe nesse visual. O artigo serve para "libera a coroa".
  nome_fofo      text,
  artigo_fofo    text check (artigo_fofo in ('o', 'a', 'os', 'as')),
  nome_radical   text,
  artigo_radical text check (artigo_radical in ('o', 'a', 'os', 'as')),
  check (coalesce(nome_fofo, nome_radical) is not null),
  check ((nome_fofo is null) = (artigo_fofo is null) and (nome_radical is null) = (artigo_radical is null))
);
comment on table public.itens_heroi is 'Catálogo de acessórios do herói, comprados com estrelas e liberados por nível.';

insert into public.itens_heroi (codigo, lugar, nivel, preco, raro, nome_fofo, artigo_fofo, nome_radical, artigo_radical) values
  ('laco',             'cabeca',  1,  4, false, 'Laço',                'o',  null,                 null),
  ('chapeu_festa',     'cabeca',  2,  6, false, 'Chapéu de festa',     'o',  null,                 null),
  ('oculos_redondos',  'olhos',   3,  8, false, 'Óculos redondos',     'os', null,                 null),
  ('cachecol',         'pescoco', 4, 10, false, 'Cachecol',            'o',  null,                 null),
  ('coroa',            'cabeca',  5, 12, false, 'Coroa',               'a',  null,                 null),
  ('capa',             'costas',  6, 15, false, 'Capa de herói',       'a',  null,                 null),
  ('bone',             'cabeca',  1,  4, false, null,                  null, 'Boné',               'o'),
  ('tenis',            'pes',     2,  6, false, null,                  null, 'Tênis neon',         'o'),
  ('oculos_escuros',   'olhos',   3,  8, false, null,                  null, 'Óculos escuros',     'os'),
  ('fone',             'cabeca',  4, 10, false, null,                  null, 'Fone de ouvido',     'o'),
  ('skate',            'chao',    5, 12, false, null,                  null, 'Skate',              'o'),
  ('jaqueta',          'corpo',   6, 15, false, null,                  null, 'Jaqueta',            'a'),
  ('oculos_raros',     'olhos',   7, 25, true,  'Óculos de estrela',   'os', 'Óculos neon',        'os'),
  ('brinco',           'orelhas', 8, 30, true,  'Brinco de argola',    'o',  'Brinco de argola',   'o'),
  ('chapeu_cogumelo',  'cabeca',  9, 35, true,  'Chapéu de cogumelo',  'o',  'Chapéu de cogumelo', 'o'),
  ('espada',          'mao',     10, 40, true,  'Espada de madeira',   'a',  'Espada',             'a'),
  ('dente_morcego',   'boca',    11, 45, true,  'Dentinho de morcego', 'o',  'Presa de morcego',   'a'),
  ('gravata',         'pescoco', 12, 50, true,  'Gravata-borboleta',   'a',  null,                 null);

alter table public.itens_heroi enable row level security;
revoke all on public.itens_heroi from anon, authenticated;
grant select on public.itens_heroi to authenticated;
grant select, insert, update, delete on public.itens_heroi to service_role;
create policy itens_heroi_select on public.itens_heroi for select to authenticated using (true);

create table public.itens_jogador (
  jogador_id  uuid not null,
  item        text not null references public.itens_heroi (codigo),
  guilda_id   uuid not null,
  usando      boolean not null default true,
  comprado_em timestamptz not null default now(),
  primary key (jogador_id, item),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index itens_jogador_guilda_idx on public.itens_jogador (guilda_id);
create index itens_jogador_item_idx on public.itens_jogador (item);
comment on table public.itens_jogador is 'Acessórios que o jogador já tem. Só entra item; nenhum sai.';

alter table public.itens_jogador enable row level security;
revoke all on public.itens_jogador from anon, authenticated;
grant select on public.itens_jogador to authenticated;
grant select, insert, update, delete on public.itens_jogador to service_role;
create policy itens_jogador_select on public.itens_jogador
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = public.meu_jogador_id());

-- A compra no extrato de estrelas: uma por item, com o preço do dia.
alter table public.lancamentos_estrelas
  add column item text,
  add foreign key (jogador_id, item) references public.itens_jogador (jogador_id, item) on delete cascade,
  add constraint lancamentos_estrelas_item_check check (
    (tipo = 'item') = (item is not null) and (tipo = 'item') = (valor < 0));
create unique index lancamentos_estrelas_um_por_item on public.lancamentos_estrelas (jogador_id, item) where item is not null;

-- ---------------------------------------------------------------------------
-- Leitura
-- ---------------------------------------------------------------------------
-- Os itens em uso que existem no visual de agora.
create function public._itens_em_uso(p_jogador_id uuid)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(jsonb_agg(i.codigo order by i.nivel, i.codigo), '[]'::jsonb)
    from public.itens_jogador t
    join public.itens_heroi i on i.codigo = t.item
    join public.jogadores j on j.id = t.jogador_id
   where t.jogador_id = p_jogador_id and t.usando
     and case j.estilo_heroi when 'fofo' then i.nome_fofo else i.nome_radical end is not null;
$$;

create function public.meu_heroi()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with eu as (
    select j.id, j.estilo_heroi, public.saldo_estrelas(j.id) as estrelas, n.*
      from public.jogadores j cross join lateral public.nivel_do_heroi(j.id) n
     where j.id = (select public.meu_jogador_id())
  ), itens as (
    select i.codigo, i.lugar, i.nivel, i.preco, i.raro, t.item is not null as tem, coalesce(t.usando, false) as usando,
           case eu.estilo_heroi when 'fofo' then i.nome_fofo else i.nome_radical end as nome,
           case eu.estilo_heroi when 'fofo' then i.artigo_fofo else i.artigo_radical end as artigo
      from eu cross join public.itens_heroi i
      left join public.itens_jogador t on t.jogador_id = eu.id and t.item = i.codigo
  )
  select jsonb_build_object(
    'estilo',   eu.estilo_heroi,
    'nome',     case eu.estilo_heroi when 'fofo' then 'Faísca' else 'Brasa' end,
    'estrelas', eu.estrelas,
    -- Ainda não ganhou nenhuma estrela: a tela explica como começar.
    'novo',     not exists (select 1 from public.lancamentos_estrelas l where l.jogador_id = eu.id and l.valor > 0),
    'nivel',    jsonb_build_object('numero', eu.numero, 'titulo', eu.titulo, 'xp', eu.xp, 'xp_do_proximo', eu.xp_do_proximo),
    -- "Faltam 80 XP para o nível 5, que libera a coroa." Sem item no próximo nível, "libera" é nulo.
    'proximo',  jsonb_build_object('nivel', eu.numero + 1, 'faltam', eu.xp_do_proximo - eu.xp,
                  'libera', (select i.artigo || ' ' || lower(i.nome) from itens i
                              where i.nivel = eu.numero + 1 and i.nome is not null and not i.tem)),
    'itens',    (select jsonb_agg(jsonb_build_object(
                          'codigo', i.codigo, 'nome', i.nome, 'lugar', i.lugar, 'raro', i.raro, 'nivel', i.nivel, 'preco', i.preco,
                          'estado', case when i.usando then 'usando' when i.tem then 'guardado'
                                         when i.nivel > eu.numero then 'bloqueado'
                                         when i.preco > eu.estrelas then 'sem_estrelas' else 'disponivel' end)
                        order by i.nivel)
                   from itens i where i.nome is not null))
    from eu;
$$;

-- ---------------------------------------------------------------------------
-- Ações do jogador
-- ---------------------------------------------------------------------------
-- Um item por lugar. Laço e boné não disputam: nunca aparecem no mesmo visual.
create function public._vestir(p_jogador_id uuid, p_item text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.itens_jogador t
     set usando = (t.item = p_item)
    from public.itens_heroi novo, public.itens_heroi i
   where t.jogador_id = p_jogador_id and novo.codigo = p_item and i.codigo = t.item and i.lugar = novo.lugar
     and ((i.nome_fofo is not null and novo.nome_fofo is not null)
          or (i.nome_radical is not null and novo.nome_radical is not null))
     and t.usando <> (t.item = p_item);
$$;

-- Devolve o saldo de estrelas.
create function public.comprar_item(p_item text)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_saldo   int;
  j         public.jogadores;
  i         public.itens_heroi;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode trocar estrelas.');
  end if;
  -- Uma compra por vez: duas ao mesmo tempo não gastam as mesmas estrelas.
  select * into j from public.jogadores where id = v_jogador for no key update;

  select * into i from public.itens_heroi
   where codigo = p_item and case j.estilo_heroi when 'fofo' then nome_fofo else nome_radical end is not null;
  if not found then
    perform public._erro('item_nao_encontrado', 'Esse item não existe neste visual.');
  end if;

  v_saldo := public.saldo_estrelas(v_jogador);
  -- Toque duplo, ou a resposta que se perdeu na internet: já é dele.
  if exists (select 1 from public.itens_jogador where jogador_id = v_jogador and item = i.codigo) then
    return v_saldo;
  end if;
  if (select numero from public.nivel_do_heroi(v_jogador)) < i.nivel then
    perform public._erro('item_bloqueado', format('Esse item libera no nível %s.', i.nivel));
  end if;
  if v_saldo < i.preco then
    perform public._erro('sem_estrelas', case i.preco - v_saldo when 1 then 'Falta 1 estrela para esse item.'
      else format('Faltam %s estrelas para esse item.', i.preco - v_saldo) end);
  end if;

  insert into public.itens_jogador (jogador_id, item, guilda_id) values (v_jogador, i.codigo, j.guilda_id);
  perform public._vestir(v_jogador, i.codigo);
  insert into public.lancamentos_estrelas (guilda_id, jogador_id, valor, tipo, item)
  values (j.guilda_id, v_jogador, -i.preco, 'item', i.codigo);
  return v_saldo - i.preco;
end;
$$;

create function public.usar_item(p_item text, p_usar boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode arrumar o herói.');
  end if;
  perform 1 from public.jogadores where id = v_jogador for no key update;
  if not exists (select 1 from public.itens_jogador where jogador_id = v_jogador and item = p_item) then
    perform public._erro('item_nao_encontrado', 'Você ainda não tem esse item.');
  end if;
  if p_usar then
    perform public._vestir(v_jogador, p_item);
  else
    update public.itens_jogador set usando = false where jogador_id = v_jogador and item = p_item;
  end if;
end;
$$;

create function public.trocar_visual(p_estilo public.estilo_heroi)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode trocar o visual.');
  end if;
  if p_estilo is null then
    perform public._erro('visual_invalido', 'Escolha Fofo ou Radical.');
  end if;
  update public.jogadores set estilo_heroi = p_estilo where id = v_jogador and estilo_heroi <> p_estilo;
end;
$$;

revoke execute on function public._vestir(uuid, text) from public, anon, authenticated;
revoke execute on function public._itens_em_uso(uuid), public.meu_heroi(), public.comprar_item(text),
  public.usar_item(text, boolean), public.trocar_visual(public.estilo_heroi) from public, anon;
grant execute on function public._itens_em_uso(uuid), public.meu_heroi(), public.comprar_item(text),
  public.usar_item(text, boolean), public.trocar_visual(public.estilo_heroi) to authenticated;

-- ---------------------------------------------------------------------------
-- Meu dia e baixar os dados: iguais aos anteriores, mais o herói
-- ---------------------------------------------------------------------------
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
