-- US-D05 · Agenda escolar (tela Agenda do painel e "Escola" no Meu dia)
--
-- salvar_agenda      cria (p_item_id nulo) ou edita. Prova com p_estudo cria a missão de estudo nos 2 dias antes.
-- remover_agenda     apaga o item e as missões de estudo por fazer. O "Desfazer" da tela é antes de chamar.
-- agenda_da_guilda   "Próximos dias" e "Já passaram" (30 dias)
-- meu_dia            ganhou "agenda": os itens do jogador de hoje até 7 dias à frente
-- avisar_agenda      rotina das 7h: alerta para os Guardiões, lembrete para o jogador e limpeza dos itens com mais de 30 dias
--
-- Erros: sem_permissao, item_nao_encontrado, item_ja_passou, titulo_invalido, jogadores_invalidos, data_invalida,
--        aviso_invalido.
--
-- Mudar a data de uma prova: a missão de estudo por fazer sai do dia antigo (mesmo que já tenha passado) e entra no novo.
-- O que já foi feito fica.

create type public.tipo_agenda as enum ('prova', 'entrega', 'evento');

create table public.agenda_escolar (
  id             uuid primary key default gen_random_uuid(),
  guilda_id      uuid not null references public.guildas (id) on delete cascade,
  tipo           public.tipo_agenda not null,
  titulo         text not null check (char_length(trim(titulo)) between 3 and 40),
  data           date not null,
  horario        time,
  aviso_dias     smallint not null default 1 check (aviso_dias between 0 and 2),
  estudo         boolean not null default false,
  criado_por     uuid references auth.users (id) on delete set null,
  criado_em      timestamptz not null default now(),
  atualizado_por uuid references auth.users (id) on delete set null,
  atualizado_em  timestamptz,
  unique (id, guilda_id),
  constraint agenda_estudo_check check (tipo = 'prova' or not estudo)
);
create index agenda_escolar_guilda_idx on public.agenda_escolar (guilda_id, data);
create index agenda_escolar_criado_por_idx on public.agenda_escolar (criado_por);
create index agenda_escolar_atualizado_por_idx on public.agenda_escolar (atualizado_por);
comment on table public.agenda_escolar is 'Provas, entregas e eventos da escola. Sai do banco 30 dias depois da data.';
comment on column public.agenda_escolar.aviso_dias is 'Avisar no dia (0), 1 ou 2 dias antes, às 7h.';

create table public.agenda_jogadores (
  agenda_id  uuid not null,
  jogador_id uuid not null,
  guilda_id  uuid not null,
  primary key (agenda_id, jogador_id),
  foreign key (agenda_id, guilda_id)  references public.agenda_escolar (id, guilda_id) on delete cascade,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index agenda_jogadores_jogador_idx on public.agenda_jogadores (jogador_id);

alter table public.missoes add column agenda_id uuid references public.agenda_escolar (id) on delete set null;
create index missoes_agenda_idx on public.missoes (agenda_id) where agenda_id is not null;
comment on column public.missoes.agenda_id is 'Missão de estudo criada pela prova da agenda escolar.';

revoke all on public.agenda_escolar, public.agenda_jogadores from anon, authenticated;
grant select on public.agenda_escolar, public.agenda_jogadores to authenticated;
grant select, insert, update, delete on public.agenda_escolar, public.agenda_jogadores to service_role;
alter table public.agenda_escolar enable row level security;
alter table public.agenda_jogadores enable row level security;

create policy agenda_jogadores_select on public.agenda_jogadores
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = (select public.meu_jogador_id()));
-- O jogador vê só o que é dele e ainda não passou.
create policy agenda_escolar_select on public.agenda_escolar
  for select to authenticated
  using (public.eh_guardiao(guilda_id)
         or (data >= public.hoje_sp() and exists (
               select 1 from public.agenda_jogadores aj
                where aj.agenda_id = agenda_escolar.id and aj.jogador_id = (select public.meu_jogador_id()))));

alter publication supabase_realtime add table public.agenda_escolar;

-- Um alerta por item e um lembrete por jogador: a rotina pode rodar de novo.
create unique index alertas_um_por_item_da_agenda on public.alertas (referencia_id) where categoria = 'escola';
create unique index novidades_um_lembrete_da_escola on public.novidades (jogador_id, referencia_id) where tipo = 'lembrete_escola';

-- ---------------------------------------------------------------------------
-- Apoio
-- ---------------------------------------------------------------------------
create function public._dia_da_semana(p_data date)
returns text
language sql
immutable
set search_path = ''
as $$
  select (array['domingo', 'segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado'])[extract(dow from p_data)::int + 1];
$$;

-- "Hoje", "Amanhã", "Quinta" (até 6 dias à frente) ou "17/12".
create function public._quando_e(p_data date)
returns text
language sql
stable
set search_path = ''
as $$
  select case p_data - public.hoje_sp()
           when 0 then 'Hoje'
           when 1 then 'Amanhã'
           else case when p_data - public.hoje_sp() between 2 and 6 then initcap(public._dia_da_semana(p_data))
                     else to_char(p_data, 'DD/MM') end end;
$$;

-- Fica 7 dias no sino, por isso leva a data, e não "amanhã".
create function public._texto_do_lembrete(a public.agenda_escolar)
returns text
language sql
immutable
set search_path = ''
as $$
  select 'Escola: ' || a.titulo || ', ' || public._dia_da_semana(a.data) || ', ' || to_char(a.data, 'DD/MM')
         || coalesce(', às ' || to_char(a.horario, 'HH24:MI'), '');
$$;

-- "Prova de Theo. A missão “Estudar: Prova de Ciências” entra hoje e amanhã, à tarde." Calculado na leitura, como o título.
create function public._texto_do_aviso(a public.agenda_escolar)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case a.tipo when 'prova' then 'Prova de ' when 'entrega' then 'Entrega de ' else 'Evento de ' end
         || (select string_agg(j.nome, ' e ' order by j.nome, j.id)
               from public.agenda_jogadores aj join public.jogadores j on j.id = aj.jogador_id where aj.agenda_id = a.id) || '.'
         || case when a.data < public.hoje_sp() then ''
                 else coalesce((
                   select ' A missão “' || min(e.titulo) || '” entra '
                          || string_agg(case e.dia - public.hoje_sp() when 0 then 'hoje' when 1 then 'amanhã'
                                             else public._dia_da_semana(e.dia) end, ' e ' order by e.dia)
                          || case when count(distinct e.periodo) = 1
                                  then case min(e.periodo) when 'manha' then ', de manhã' when 'tarde' then ', à tarde' else ', à noite' end
                                  else '' end || '.'
                     from (select m.data_unica as dia, min(m.titulo) as titulo, min(m.periodo) as periodo from public.missoes m
                            where m.agenda_id = a.id and m.removida_em is null and m.data_unica >= public.hoje_sp()
                              and exists (select 1 from public.missoes_dia o where o.missao_id = m.id and o.contou_em is null)
                            group by m.data_unica) e
                   having count(*) > 0), ' Já aparece no Meu dia.') end;
$$;

-- Item sem nenhum jogador não serve para nada (o último foi excluído da guilda).
create function public._agenda_sem_jogador()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.agenda_escolar a
   where a.id = old.agenda_id and not exists (select 1 from public.agenda_jogadores x where x.agenda_id = a.id);
  return null;
end;
$$;
create trigger agenda_sem_jogador after delete on public.agenda_jogadores
  for each row execute function public._agenda_sem_jogador();

create function public._agenda_apagada()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.alertas where categoria = 'escola' and referencia_id = old.id;
  delete from public.novidades where tipo = 'lembrete_escola' and referencia_id = old.id;
  return null;
end;
$$;
create trigger agenda_apagada after delete on public.agenda_escolar
  for each row execute function public._agenda_apagada();

-- ---------------------------------------------------------------------------
-- Missões de estudo: deixa as de hoje em diante iguais ao que o item pede
-- ---------------------------------------------------------------------------
-- p_criar: falso quando só o título mudou, para não trazer de volta a missão que o Guardião apagou em Missões.
create function public._conferir_estudo(a public.agenda_escolar, p_titulo_antigo text, p_criar boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogadores uuid[] := array(select jogador_id from public.agenda_jogadores where agenda_id = a.id order by 1);
  v_dias      date[] := array(select d from unnest(array[a.data - 2, a.data - 1]) d where a.estudo and d >= public.hoje_sp());
  v_faltam    uuid[];
  v_dia       date;
  v_missao    uuid;
  m           public.missoes;
begin
  perform set_config('ludomus.agenda', '1', true);
  for m in select * from public.missoes
            where agenda_id = a.id and removida_em is null and repeticao = 'uma_vez' and data_unica >= public.hoje_sp()
            order by data_unica, id
  loop
    continue when public._uma_vez_concluida(m.id);
    if not (m.data_unica = any (v_dias)) then
      perform public.remover_missao(m.id);
    else
      -- O que o Guardião mudou na missão (moedas, etapas, prova) continua.
      perform public.salvar_missao(
        p_guilda_id => m.guilda_id, p_missao_id => m.id,
        p_titulo => case when m.titulo = 'Estudar: ' || p_titulo_antigo then 'Estudar: ' || a.titulo else m.titulo end,
        p_icone => m.icone, p_jogadores => v_jogadores, p_periodo => m.periodo, p_repeticao => m.repeticao,
        p_confirmacao => m.confirmacao, p_habilidade => m.habilidade, p_dificuldade => m.dificuldade, p_moedas => m.moedas,
        p_horario => m.horario, p_data_unica => m.data_unica, p_etapas => m.etapas, p_minutos => m.minutos,
        p_so_neste_dia => m.so_neste_dia, p_pedido => m.pedido);
    end if;
  end loop;

  if p_criar then
    foreach v_dia in array v_dias loop
      -- Quem já estudou neste dia não ganha outra igual.
      v_faltam := array(
        select j from unnest(v_jogadores) j
         where not exists (select 1 from public.missoes_dia o join public.missoes x on x.id = o.missao_id
                            where x.agenda_id = a.id and o.jogador_id = j and o.data = v_dia));
      continue when cardinality(v_faltam) = 0;
      v_missao := public.salvar_missao(
        p_guilda_id => a.guilda_id, p_titulo => 'Estudar: ' || a.titulo, p_icone => 'book', p_jogadores => v_faltam,
        p_periodo => 'tarde', p_repeticao => 'uma_vez', p_habilidade => 'estudos', p_dificuldade => 'media', p_moedas => 10,
        p_data_unica => v_dia, p_so_neste_dia => true, p_minutos => 20,
        p_etapas => array['Separe o caderno e o livro', 'Leia e marque o mais importante', 'Explique em voz alta o que lembrou']);
      update public.missoes set agenda_id = a.id where id = v_missao;
    end loop;
  end if;
  perform set_config('ludomus.agenda', '', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Guardião
-- ---------------------------------------------------------------------------
create function public.salvar_agenda(
  p_guilda_id  uuid,
  p_tipo       public.tipo_agenda,
  p_titulo     text,
  p_jogadores  uuid[],
  p_data       date,
  p_horario    time default null,
  p_aviso_dias int default 1,
  p_estudo     boolean default false,
  p_item_id    uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid       uuid := public._exigir_guardiao_logado();
  v_titulo    text := public._limpar_texto(p_titulo);
  v_estudo    boolean := coalesce(p_estudo, false) and p_tipo = 'prova';
  v_jogadores uuid[];
  v_antes     public.agenda_escolar;
  v_quem      uuid[];
  a           public.agenda_escolar;
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if p_item_id is not null then
    select * into v_antes from public.agenda_escolar where id = p_item_id and guilda_id = p_guilda_id for update;
    if not found then
      perform public._erro('item_nao_encontrado', 'Esse item não está mais na agenda.');
    end if;
    if v_antes.data < public.hoje_sp() then
      perform public._erro('item_ja_passou', 'Esse item já passou. Use "Usar de novo" para criar outro.');
    end if;
  end if;
  if p_tipo is null or v_titulo is null or char_length(v_titulo) not between 3 and 40 then
    perform public._erro('titulo_invalido', 'Dê um título de 3 a 40 letras.');
  end if;
  if p_data is null or p_data < public.hoje_sp() then
    perform public._erro('data_invalida', 'Escolha uma data de hoje em diante.');
  end if;
  if p_data > (public.hoje_sp() + interval '3 months')::date then
    perform public._erro('data_invalida', 'Escolha uma data até 3 meses à frente.');
  end if;
  if p_aviso_dias is null or p_aviso_dias not between 0 and 2 then
    perform public._erro('aviso_invalido', 'Escolha no dia, 1 ou 2 dias antes.');
  end if;
  v_jogadores := array(select distinct j from unnest(p_jogadores) j where j is not null order by j);
  if cardinality(v_jogadores) = 0
     or (select count(*) from public.jogadores
          where id = any (v_jogadores) and guilda_id = p_guilda_id) <> cardinality(v_jogadores) then
    perform public._erro('jogadores_invalidos', 'Escolha jogadores desta guilda.');
  end if;

  if p_item_id is null then
    insert into public.agenda_escolar (guilda_id, tipo, titulo, data, horario, aviso_dias, estudo, criado_por)
    values (p_guilda_id, p_tipo, v_titulo, p_data, p_horario, p_aviso_dias, v_estudo, v_uid)
    returning * into a;
  else
    v_quem := array(select jogador_id from public.agenda_jogadores where agenda_id = p_item_id order by 1);
    update public.agenda_escolar
       set tipo = p_tipo, titulo = v_titulo, data = p_data, horario = p_horario, aviso_dias = p_aviso_dias,
           estudo = v_estudo, atualizado_por = v_uid, atualizado_em = now()
     where id = p_item_id returning * into a;
  end if;
  insert into public.agenda_jogadores (agenda_id, jogador_id, guilda_id)
  select a.id, j, a.guilda_id from unnest(v_jogadores) j on conflict do nothing;
  delete from public.agenda_jogadores where agenda_id = a.id and jogador_id <> all (v_jogadores);

  if p_item_id is not null then
    -- Data nova, aviso novo. Se só o texto mudou, o lembrete que já está no sino acompanha.
    delete from public.alertas where categoria = 'escola' and referencia_id = a.id and a.data <> v_antes.data;
    delete from public.novidades
     where tipo = 'lembrete_escola' and referencia_id = a.id and (a.data <> v_antes.data or jogador_id <> all (v_jogadores));
    if a.data <> v_antes.data then
      -- Estudo que ficou por fazer num dia que já passou: era para a data antiga.
      delete from public.missoes_dia o using public.missoes m
       where m.id = o.missao_id and m.agenda_id = a.id and o.data < public.hoje_sp() and o.status = 'pendente';
      delete from public.missoes m
       where m.agenda_id = a.id and m.repeticao = 'uma_vez' and m.data_unica < public.hoje_sp()
         and not exists (select 1 from public.missoes_dia o where o.missao_id = m.id);
    end if;
    update public.novidades set texto = public._texto_do_lembrete(a)
     where tipo = 'lembrete_escola' and referencia_id = a.id and texto <> public._texto_do_lembrete(a);
  end if;

  if p_item_id is null
     or (a.data, a.estudo, a.titulo, v_jogadores) is distinct from (v_antes.data, v_antes.estudo, v_antes.titulo, v_quem) then
    perform public._conferir_estudo(a, coalesce(v_antes.titulo, a.titulo),
      p_item_id is null or (a.data, a.estudo, v_jogadores) is distinct from (v_antes.data, v_antes.estudo, v_quem));
  end if;
  return a.id;
end;
$$;

create function public.remover_agenda(p_item_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.agenda_escolar;
begin
  perform public._exigir_guardiao_logado();
  select * into a from public.agenda_escolar where id = p_item_id for update;
  if not found or not public.eh_guardiao(a.guilda_id) then
    perform public._erro('item_nao_encontrado', 'Esse item não está mais na agenda.');
  end if;
  a.estudo := false;
  perform public._conferir_estudo(a, a.titulo, false);
  delete from public.agenda_escolar where id = a.id;
end;
$$;

-- estudos: por jogador, em quantos dias estudou para a prova ("Estudou 2 de 2 dias").
create function public.agenda_da_guilda(p_guilda_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  return (
    with x as (
      select a.data, a.horario, a.criado_em, a.id, a.data < public.hoje_sp() as passou,
             jsonb_build_object(
               'id', a.id, 'tipo', a.tipo, 'titulo', a.titulo, 'data', a.data, 'horario', a.horario,
               'aviso_dias', a.aviso_dias, 'estudo', a.estudo,
               'cadastrado_por', public.guardiao_para_o_jogador(a.guilda_id, a.criado_por),
               'jogadores', (
                 select jsonb_agg(jsonb_build_object('id', j.id, 'nome', j.nome,
                          'estudos', case when a.estudo then (
                            select jsonb_build_object('feitos', count(distinct o.data) filter (where o.contou_em is not null),
                                                      'total', count(distinct o.data))
                              from public.missoes m join public.missoes_dia o on o.missao_id = m.id
                             where m.agenda_id = a.id and o.jogador_id = j.id) end) order by j.nome, j.id)
                   from public.agenda_jogadores aj join public.jogadores j on j.id = aj.jogador_id
                  where aj.agenda_id = a.id)) as item
        from public.agenda_escolar a
       where a.guilda_id = p_guilda_id and a.data >= public.hoje_sp() - 30
    )
    select jsonb_build_object(
      'proximos', coalesce(jsonb_agg(item order by data, horario nulls last, criado_em, id) filter (where not passou), '[]'::jsonb),
      'passaram', coalesce(jsonb_agg(item order by data desc, horario desc nulls last, criado_em, id) filter (where passou), '[]'::jsonb))
    from x);
end;
$$;

-- ---------------------------------------------------------------------------
-- Rotina das 7h
-- ---------------------------------------------------------------------------
-- Avisa do dia escolhido até a data. Assim, item criado na véspera ou dia em que a rotina falhou não fica sem aviso.
create function public.avisar_agenda(p_dia date default public.hoje_sp())
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int;
begin
  insert into public.alertas (guilda_id, jogador_id, categoria, titulo, texto, referencia_id, vale_ate)
  select a.guilda_id, case when q.n = 1 then q.um end, 'escola', a.titulo,
         public._texto_do_aviso(a), a.id, a.data
    from public.agenda_escolar a
    cross join lateral (select count(*) as n, (array_agg(aj.jogador_id))[1] as um
                          from public.agenda_jogadores aj where aj.agenda_id = a.id) q
   where p_dia between a.data - a.aviso_dias and a.data and q.n > 0
  on conflict (referencia_id) where categoria = 'escola' do nothing;
  get diagnostics v_total = row_count;

  insert into public.novidades (guilda_id, jogador_id, tipo, texto, referencia_id)
  select a.guilda_id, aj.jogador_id, 'lembrete_escola', public._texto_do_lembrete(a), a.id
    from public.agenda_escolar a join public.agenda_jogadores aj on aj.agenda_id = a.id
   where p_dia between a.data - a.aviso_dias and a.data
  on conflict (jogador_id, referencia_id) where tipo = 'lembrete_escola' do nothing;

  delete from public.agenda_escolar where data < p_dia - 30;
  return v_total;
end;
$$;

-- 10h em UTC é 7h em Brasília.
select cron.schedule('avisar-agenda', '0 10 * * *', 'select public.avisar_agenda()');

revoke execute on function public._dia_da_semana(date), public._quando_e(date), public._texto_do_lembrete(public.agenda_escolar),
  public._texto_do_aviso(public.agenda_escolar), public._agenda_sem_jogador(), public._agenda_apagada(), public._conferir_estudo(public.agenda_escolar, text, boolean),
  public.avisar_agenda(date) from public, anon, authenticated;
grant execute on function public.avisar_agenda(date) to service_role;
revoke execute on function public.salvar_agenda(uuid, public.tipo_agenda, text, uuid[], date, time, int, boolean, uuid),
  public.remover_agenda(uuid), public.agenda_da_guilda(uuid) from public, anon;
grant execute on function public.salvar_agenda(uuid, public.tipo_agenda, text, uuid[], date, time, int, boolean, uuid),
  public.remover_agenda(uuid), public.agenda_da_guilda(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Funções que já existiam, com a agenda
-- ---------------------------------------------------------------------------
-- O aviso da escola é calculado na leitura: "Amanhã: Prova de Ciências" vira "Hoje" no dia seguinte.
create or replace function public.alertas_da_guilda(p_guilda_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  return (
    with e as (
      select sum(q.n)::int as total, string_agg(j.nome || ' ' || q.n, ', ' order by j.nome, j.id) as por_jogador
        from (select o.jogador_id, count(*) as n from public.missoes_dia o
               where o.guilda_id = p_guilda_id and o.status = 'aguardando' group by o.jogador_id) q
        join public.jogadores j on j.id = q.jogador_id
    ), x as (
      select a.*, l.lido_em,
             case when a.categoria = 'missao' and (e.total is null or a.vale_ate <> public.hoje_sp()) then null
                  when a.precisa and a.resolvido_em is null then 'precisa'
                  when greatest(a.resolvido_em, case when not a.precisa then l.lido_em end)
                       > now() - interval '7 days' then 'anteriores'
                  when not a.precisa and l.lido_em is null and a.criado_em > now() - interval '7 days'
                       and (a.vale_ate is null or a.vale_ate >= public.hoje_sp()) then 'saber' end as grupo
        from public.alertas a
        cross join e
        left join public.alertas_lidos l on l.alerta_id = a.id and l.usuario_id = (select auth.uid())
       where a.guilda_id = p_guilda_id
    ), y as (
      select x.grupo, coalesce(x.resolvido_em, x.lido_em, x.criado_em) as quando, x.criado_em, x.id,
             jsonb_build_object(
               'id', x.id, 'categoria', x.categoria, 'jogador_id', x.jogador_id,
               'titulo', case when s.id is not null then public._quando_e(s.data) || ': ' || s.titulo
                              when x.categoria <> 'missao' then x.titulo
                              when e.total = 1 then '1 missão esperando você'
                              else e.total || ' missões esperando você' end,
               'texto', case when x.categoria = 'missao' then e.por_jogador when s.id is not null then public._texto_do_aviso(s) else x.texto end,
               'referencia_id', x.referencia_id, 'criado_em', x.criado_em,
               'novo', x.lido_em is null and x.resolvido_em is null,
               'autor', public.guardiao_para_o_jogador(x.guilda_id, x.autor_id),
               'resolvido_em', x.resolvido_em,
               'resolvido_por', case when x.resolvido_em is not null
                                     then public.guardiao_para_o_jogador(x.guilda_id, x.resolvido_por) end,
               'ajuda', case when p.id is not null then jsonb_build_object(
                 'ocorrencia_id', p.ocorrencia_id, 'etapa', p.etapa, 'resposta', p.resposta,
                 'recado', case when public._recado_em_uso(p) then p.recado_caminho end,
                 'recado_expirou', p.recado_caminho is not null and not public._recado_em_uso(p),
                 'ja_terminou', o.status in ('aguardando', 'concluida')) end) as j
        from x
        cross join e
        left join public.pedidos_ajuda p on x.categoria = 'ajuda' and p.id = x.referencia_id
        left join public.missoes_dia o on o.id = p.ocorrencia_id
        left join public.agenda_escolar s on x.categoria = 'escola' and s.id = x.referencia_id
       where x.grupo is not null
    )
    select jsonb_build_object(
      'precisa',    coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'precisa'), '[]'::jsonb),
      'saber',      coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'saber'), '[]'::jsonb),
      'anteriores', coalesce(jsonb_agg(j order by quando desc, id) filter (where grupo = 'anteriores'), '[]'::jsonb))
    from y);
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

create or replace function public._registrar_acao()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  h     public.historico_guilda;
begin
  case tg_table_name
    when 'missoes_dia' then
      h.acao := case new.status when 'concluida' then 'aprovou_missao' else 'devolveu_missao' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'agenda_escolar' then
      -- O último jogador do item foi excluído: quem fez a ação não mexeu na agenda.
      if tg_op = 'DELETE' and pg_trigger_depth() > 1 then return null; end if;
      h.acao := case tg_op when 'INSERT' then 'criou_agenda' when 'UPDATE' then 'mudou_agenda' else 'removeu_agenda' end;
      h.titulo := case tg_op when 'DELETE' then old.titulo else new.titulo end;
      h.guilda_id := case tg_op when 'DELETE' then old.guilda_id else new.guilda_id end;
    when 'missoes' then
      -- As missões de estudo entram no histórico como uma ação só: a do item da agenda.
      if current_setting('ludomus.agenda', true) = '1' then return null; end if;
      h.acao := case when tg_op = 'INSERT' then 'criou_missao'
                     when new.removida_em is not null then 'removeu_missao' else 'mudou_missao' end;
      h.titulo := new.titulo; h.missao_id := new.id;
    when 'recompensas' then
      h.acao := case when tg_op = 'INSERT' then 'criou_recompensa'
                     when new.removida_em is not null then 'removeu_recompensa'
                     when old.pausada_em is null and new.pausada_em is not null then 'pausou_recompensa'
                     when old.pausada_em is not null and new.pausada_em is null then 'retomou_recompensa'
                     else 'mudou_recompensa' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'pedidos_loja' then
      h.acao := case new.status when 'entregue' then 'entregou_pedido' else 'recusou_pedido' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'sugestoes' then
      h.acao := case new.status when 'virou_missao' then 'aprovou_ideia' else 'guardou_ideia' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'combinados' then
      -- Rascunho não entra: só vira ação quando passa a valer.
      if new.status = 'rascunho' then return null; end if;
      h.acao := case when tg_op = 'INSERT' then 'criou_combinado'
                     when old.status = 'rascunho' then 'criou_combinado'
                     when new.status = 'encerrado' and old.status <> 'encerrado' then 'encerrou_combinado'
                     when new.status = 'pausado' and old.status <> 'pausado' then 'pausou_combinado'
                     when new.status = 'valendo' and old.status = 'pausado' then 'retomou_combinado'
                     when new.alterado_em is distinct from old.alterado_em then 'mudou_combinado'
                     when old.conversa_em is not null and new.conversa_em is null then 'conversou_combinado' end;
      h.titulo := new.titulo; h.jogador_id := new.jogador_id;
    when 'pedidos_ajuda' then
      h.acao := 'cuidou_ajuda'; h.jogador_id := new.jogador_id;
      select titulo into h.titulo from public.missoes_dia where id = new.ocorrencia_id;
    when 'jogadores' then
      if tg_op = 'DELETE' then
        h.acao := 'excluiu_jogador'; h.guilda_id := old.guilda_id;
      else
        h.acao := case tg_op when 'INSERT' then 'adicionou_jogador' else 'mudou_jogador' end; h.jogador_id := new.id;
      end if;
    when 'credenciais_jogador' then
      h.acao := 'mudou_entrada'; h.jogador_id := new.jogador_id;
      select guilda_id into h.guilda_id from public.jogadores where id = new.jogador_id;
    when 'preferencias_jogador' then
      h.acao := 'mudou_acessibilidade'; h.jogador_id := new.jogador_id;
    when 'convites' then
      h.acao := case when tg_op = 'INSERT' then 'convidou'
                     when new.status = 'cancelado' then 'cancelou_convite' else 'reenviou_convite' end;
      h.convite_id := new.id;
    when 'aparelhos' then
      -- Quem lê o QR é o celular do jogador, sem conta: o autor é quem gerou o código.
      if tg_op = 'INSERT' then
        h.acao := 'conectou_aparelho'; v_uid := new.conectado_por;
      else
        h.acao := 'desconectou_aparelho';
      end if;
      h.aparelho_id := new.id;
    when 'guardioes_guildas' then
      if tg_op = 'DELETE' then
        h.guilda_id := old.guilda_id;
        h.acao := case when old.usuario_id = v_uid then 'saiu' else 'removeu_guardiao' end;
        h.usuario_id := case when old.usuario_id <> v_uid then old.usuario_id end;
      else
        h.acao := case when exists (select 1 from public.guardioes_guildas
                                     where guilda_id = new.guilda_id and usuario_id <> new.usuario_id)
                       then 'entrou' else 'criou_guilda' end;
      end if;
    when 'guildas' then
      h.acao := 'mudou_nome_da_guilda'; h.titulo := new.nome; h.guilda_id := new.id;
  end case;

  h.guilda_id := coalesce(h.guilda_id, (to_jsonb(new) ->> 'guilda_id')::uuid);
  -- Sem Guardião (jogador, rotina, seed), ou a guilda inteira sendo apagada.
  if h.acao is null or not exists (select 1 from public.guardioes where id = v_uid)
     or not exists (select 1 from public.guildas where id = h.guilda_id) then
    return null;
  end if;
  if h.acao like 'mudou\_%' and exists (
       select 1 from public.historico_guilda x
        where x.guilda_id = h.guilda_id and x.autor_id = v_uid and x.acao = h.acao
          and x.jogador_id is not distinct from h.jogador_id and x.missao_id is not distinct from h.missao_id
          and x.titulo is not distinct from h.titulo and x.criado_em > now() - interval '10 minutes') then
    return null;
  end if;
  insert into public.historico_guilda (guilda_id, autor_id, acao, titulo, jogador_id, missao_id, convite_id, aparelho_id, usuario_id)
  values (h.guilda_id, v_uid, h.acao, h.titulo, h.jogador_id, h.missao_id, h.convite_id, h.aparelho_id, h.usuario_id);
  return null;
end;
$$;

create or replace function public._texto_da_acao(p_acao text, t text, j text, x text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_acao
    when 'aprovou_missao'       then 'aprovou “' || t || '” de ' || j
    when 'devolveu_missao'      then 'pediu para ' || j || ' revisar “' || t || '”'
    when 'criou_missao'         then 'criou a missão “' || t || '”' || coalesce(' para ' || j, '')
    when 'mudou_missao'         then 'mudou a missão “' || t || '”' || coalesce(' de ' || j, '')
    when 'removeu_missao'       then 'removeu a missão “' || t || '”' || coalesce(' de ' || j, '')
    when 'criou_recompensa'     then 'criou a recompensa “' || t || '” para ' || j
    when 'mudou_recompensa'     then 'mudou a recompensa “' || t || '” de ' || j
    when 'pausou_recompensa'    then 'pausou a recompensa “' || t || '” de ' || j
    when 'retomou_recompensa'   then 'voltou a recompensa “' || t || '” para a loja de ' || j
    when 'removeu_recompensa'   then 'removeu a recompensa “' || t || '” de ' || j
    when 'entregou_pedido'      then 'entregou “' || t || '” para ' || j
    when 'recusou_pedido'       then 'recusou o pedido “' || t || '” de ' || j
    when 'aprovou_ideia'        then 'aprovou a ideia “' || t || '” de ' || j
    when 'guardou_ideia'        then 'deixou para outra vez a ideia “' || t || '” de ' || j
    when 'criou_combinado'      then 'criou o combinado “' || t || '” com ' || j
    when 'mudou_combinado'      then 'mudou o combinado “' || t || '” de ' || j
    when 'pausou_combinado'     then 'pausou o combinado “' || t || '” de ' || j
    when 'retomou_combinado'    then 'retomou o combinado “' || t || '” de ' || j
    when 'encerrou_combinado'   then 'encerrou o combinado “' || t || '” de ' || j
    when 'conversou_combinado'  then 'conversou com ' || j || ' sobre o combinado “' || t || '”'
    when 'criou_agenda'         then 'colocou “' || t || '” na agenda escolar'
    when 'mudou_agenda'         then 'mudou “' || t || '” na agenda escolar'
    when 'removeu_agenda'       then 'tirou “' || t || '” da agenda escolar'
    when 'cuidou_ajuda'         then 'cuidou do pedido de ajuda de ' || j || ' em “' || t || '”'
    when 'adicionou_jogador'    then 'adicionou ' || j || ' à guilda'
    when 'mudou_jogador'        then 'mudou os dados de ' || j
    when 'excluiu_jogador'      then 'excluiu um jogador e os dados dele'
    when 'mudou_entrada'        then 'mudou as figuras ou o PIN de ' || j
    when 'mudou_acessibilidade' then 'mudou a acessibilidade de ' || j
    when 'convidou'             then 'convidou ' || x
    when 'reenviou_convite'     then 'reenviou o convite de ' || x
    when 'cancelou_convite'     then 'cancelou o convite de ' || x
    when 'conectou_aparelho'    then 'conectou “' || x || '”'
    when 'desconectou_aparelho' then 'desconectou “' || x || '”'
    when 'criou_guilda'         then 'criou a guilda'
    when 'entrou'               then 'entrou na guilda'
    when 'saiu'                 then 'saiu da guilda'
    when 'removeu_guardiao'     then 'removeu ' || x || ' da guilda'
    when 'mudou_nome_da_guilda' then 'mudou o nome da guilda para “' || t || '”'
  end;
$$;

create trigger registra_criacao after insert or delete on public.agenda_escolar for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.agenda_escolar for each row
  when (new.atualizado_em is distinct from old.atualizado_em) execute function public._registrar_acao();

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
