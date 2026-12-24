-- US-B08 · Pedido de ajuda (US-J09 no app do jogador; US-D04 e US-E06 para o Guardião)
--
-- pedir_ajuda       o jogador escolhe o motivo e pode mandar um recado de voz. Não muda a missão nem os pontos
-- responder_ajuda   a primeira resposta vale para todos os Guardiões e chega ao jogador em Novidades
-- resolver_ajuda    "Já resolvemos": fecha o pedido sem resposta. Vale para todos os Guardiões
-- alertas_da_guilda a central de alertas, com o pedido de ajuda dentro
--
-- Um pedido esperando por missão: pedir de novo atualiza o mesmo. Depois da resposta, pode pedir outra vez.
--
-- Recado de voz: bucket 'provas', em <guilda>/ajuda/<ocorrência>/<32 letras e números>.m4a. Mesmas regras da prova:
-- só os Guardiões ouvem, some ao responder ou depois de 7 dias sem resposta.
--
-- Erros: nao_e_jogador, ocorrencia_nao_encontrada, missao_removida, missao_futura, missao_nao_pendente,
--        missao_encerrada, motivo_invalido, recado_nao_encontrado, ajuda_nao_encontrada, ajuda_respondida,
--        resposta_invalida

create type public.motivo_ajuda as enum (
  'nao_sei_fazer', 'nao_acho', 'muito_dificil',         -- até 10
  'nao_entendi', 'travei', 'falta_material',            -- 11 ou mais
  'outra');

create table public.pedidos_ajuda (
  id                uuid primary key default gen_random_uuid(),
  guilda_id         uuid not null,
  jogador_id        uuid not null,
  ocorrencia_id     uuid not null references public.missoes_dia (id) on delete cascade,
  etapa             int check (etapa between 1 and 6),
  motivo            public.motivo_ajuda not null,
  recado_caminho    text,
  recado_enviado_em timestamptz,
  criado_em         timestamptz not null default now(),
  resposta          text check (char_length(trim(resposta)) between 1 and 280),
  respondido_em     timestamptz,
  respondido_por    uuid references auth.users (id) on delete set null,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint pedidos_ajuda_respondido_check check (resposta is null or respondido_em is not null),
  constraint pedidos_ajuda_recado_data_check check ((recado_caminho is null) or (recado_enviado_em is not null))
);
create unique index pedidos_ajuda_um_aberto_idx on public.pedidos_ajuda (ocorrencia_id) where respondido_em is null;
create index pedidos_ajuda_ocorrencia_idx on public.pedidos_ajuda (ocorrencia_id, criado_em desc);
create index pedidos_ajuda_jogador_idx on public.pedidos_ajuda (jogador_id);
create index pedidos_ajuda_guilda_idx on public.pedidos_ajuda (guilda_id);
create unique index pedidos_ajuda_recado_idx on public.pedidos_ajuda (recado_caminho) where recado_caminho is not null;
comment on table public.pedidos_ajuda is 'Preciso de ajuda. Não muda o estado da missão nem os pontos.';
comment on column public.pedidos_ajuda.respondido_em is 'Respondido ou, com resposta nula, marcado como resolvido.';

revoke all on public.pedidos_ajuda from anon, authenticated;
grant select on public.pedidos_ajuda to authenticated;
grant select, insert, update, delete on public.pedidos_ajuda to service_role;
alter table public.pedidos_ajuda enable row level security;
create policy pedidos_ajuda_select on public.pedidos_ajuda
  for select to authenticated
  using (public.eh_guardiao(guilda_id) or jogador_id = (select public.meu_jogador_id()));

create function public.texto_do_motivo(p_motivo public.motivo_ajuda)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p_motivo
    when 'nao_sei_fazer'  then 'Não sei fazer essa parte'
    when 'nao_acho'       then 'Não acho as coisas'
    when 'muito_dificil'  then 'Está muito difícil'
    when 'nao_entendi'    then 'Não entendi a matéria'
    when 'travei'         then 'Travei num exercício'
    when 'falta_material' then 'Falta material'
    when 'outra'          then 'Outra coisa' end;
$$;
revoke execute on function public.texto_do_motivo(public.motivo_ajuda) from public, anon;
grant execute on function public.texto_do_motivo(public.motivo_ajuda) to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Recado de voz no Storage
-- ---------------------------------------------------------------------------
create function public._recado_em_uso(a public.pedidos_ajuda)
returns boolean
language sql
stable
set search_path = ''
as $$
  select a.respondido_em is null and a.recado_caminho is not null and a.recado_enviado_em > now() - interval '7 days';
$$;
revoke execute on function public._recado_em_uso(public.pedidos_ajuda) from public, anon;
grant execute on function public._recado_em_uso(public.pedidos_ajuda) to authenticated, service_role;

create or replace function public._pode_enviar_prova(p_caminho text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.missoes_dia o
     where p_caminho ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}/[0-9a-f]{32}\.(jpg|m4a)$'
       and o.id::text = split_part(p_caminho, '/', 2)
       and o.guilda_id::text = split_part(p_caminho, '/', 1)
       and o.jogador_id = public.meu_jogador_id()
       and o.status in ('pendente', 'devolvida')
       and o.confirmacao::text = case when p_caminho like '%.jpg' then 'foto' else 'audio' end
       -- Tentativas que falharam ficam até a limpeza; não deixa encher o Storage.
       and (select count(*) from storage.objects f
             where f.bucket_id = 'provas' and f.name like o.guilda_id || '/' || o.id || '/%') < 10)
  or exists (
    select 1 from public.missoes_dia o
     where p_caminho ~ '^[0-9a-f-]{36}/ajuda/[0-9a-f-]{36}/[0-9a-f]{32}\.m4a$'
       and o.id::text = split_part(p_caminho, '/', 3)
       and o.guilda_id::text = split_part(p_caminho, '/', 1)
       and o.jogador_id = public.meu_jogador_id()
       and o.status in ('pendente', 'devolvida')
       and (select count(*) from storage.objects f
             where f.bucket_id = 'provas' and f.name like o.guilda_id || '/ajuda/' || o.id || '/%') < 10);
$$;

create or replace function public._pode_ver_prova(p_caminho text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.missoes_dia o
     where o.prova_caminho = p_caminho and public._prova_em_uso(o) and public.eh_guardiao(o.guilda_id))
  or exists (
    select 1 from public.pedidos_ajuda a
     where a.recado_caminho = p_caminho and public._recado_em_uso(a) and public.eh_guardiao(a.guilda_id));
$$;

create or replace function public.provas_para_apagar(p_limite int default 100)
returns setof text
language sql
stable
security definer
set search_path = ''
as $$
  select f.name
    from storage.objects f
   where f.bucket_id = 'provas'
     and not exists (select 1 from public.missoes_dia o where o.prova_caminho = f.name and public._prova_em_uso(o))
     and not exists (select 1 from public.pedidos_ajuda a where a.recado_caminho = f.name and public._recado_em_uso(a))
     -- Acabou de chegar e a missão ainda vai ser concluída com ele.
     and not (f.created_at > now() - interval '1 hour' and exists (
       select 1 from public.missoes_dia o
        where o.id::text = split_part(f.name, '/', 2) and o.status in ('pendente', 'devolvida')
          and (o.devolvido_em is null or f.created_at > o.devolvido_em)))
     -- Recado que acabou de chegar e ainda vai entrar num pedido (os de pedidos já respondidos são mais antigos).
     and not (split_part(f.name, '/', 2) = 'ajuda' and f.created_at > now() - interval '1 hour' and exists (
       select 1 from public.missoes_dia o
        where o.id::text = split_part(f.name, '/', 3) and o.status in ('pendente', 'devolvida')
          and not exists (select 1 from public.pedidos_ajuda a
                           where a.ocorrencia_id = o.id and a.respondido_em >= f.created_at)))
   order by f.created_at, f.name
   limit least(greatest(p_limite, 1), 1000);
$$;

create function public._soltar_recado()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.pedir_limpeza_das_provas();
  if tg_op = 'UPDATE' then
    new.recado_caminho := null;
    return new;
  end if;
  return old;
end;
$$;
create trigger pedidos_ajuda_solta_recado
  before update on public.pedidos_ajuda
  for each row when (old.recado_caminho is not null and new.respondido_em is not null)
  execute function public._soltar_recado();
create trigger pedidos_ajuda_apaga_recado
  after delete on public.pedidos_ajuda
  for each row when (old.recado_caminho is not null)
  execute function public._soltar_recado();

-- Missão removida: o pedido sai junto (on delete cascade) e o alerta não pode ficar esperando resposta.
create function public._tirar_alerta_da_ajuda()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.alertas where categoria = 'ajuda' and referencia_id = old.id;
  return null;
end;
$$;
create trigger pedidos_ajuda_tira_alerta
  after delete on public.pedidos_ajuda
  for each row execute function public._tirar_alerta_da_ajuda();

revoke execute on function public._soltar_recado(), public._tirar_alerta_da_ajuda() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Jogador
-- ---------------------------------------------------------------------------
-- p_etapa: a etapa em que parou, a partir de 1. Nula, ou fora das etapas da missão, o pedido vai sem etapa.
create function public.pedir_ajuda(
  p_ocorrencia_id uuid,
  p_motivo        public.motivo_ajuda,
  p_etapa         int default null,
  p_recado        text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_hoje    date := public.hoje_sp();
  j         public.jogadores;
  o         public.missoes_dia;
  m         public.missoes;
  v_etapa   int;
  v_id      uuid;
  v_titulo  text;
  v_texto   text;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode pedir ajuda na missão.');
  end if;
  -- Trava a missão: dois toques viram um pedido só.
  select * into o from public.missoes_dia where id = p_ocorrencia_id and jogador_id = v_jogador for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;
  select * into m from public.missoes where id = o.missao_id;
  if m.removida_em is not null then
    perform public._erro('missao_removida', 'Essa missão saiu do app.');
  end if;
  if o.data > v_hoje then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status not in ('pendente', 'devolvida') then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  if public._encerrada(o, v_hoje) then
    perform public._erro('missao_encerrada', 'O dia dessa missão já passou. Você não perdeu nada!');
  end if;
  select * into j from public.jogadores where id = v_jogador;
  if p_motivo is null
     or (j.versao = 'kid' and p_motivo in ('nao_entendi', 'travei', 'falta_material'))
     or (j.versao = 'teen' and p_motivo in ('nao_sei_fazer', 'nao_acho', 'muito_dificil')) then
    perform public._erro('motivo_invalido', 'Escolha um dos motivos.');
  end if;
  if p_recado is not null and not exists (
    select 1 from storage.objects f
     where f.bucket_id = 'provas' and f.name = p_recado
       and f.name like o.guilda_id || '/ajuda/' || o.id || '/%.m4a'
       and f.created_at > now() - interval '50 minutes'
       and coalesce((f.metadata ->> 'size')::bigint, 0) <= 2097152
  ) then
    perform public._erro('recado_nao_encontrado', 'O recado não chegou. Tente de novo ou peça ajuda sem ele.');
  end if;
  if p_etapa between 1 and cardinality(m.etapas) then
    v_etapa := p_etapa;
  end if;

  -- Pedir de novo sem recado não apaga o que já foi gravado.
  insert into public.pedidos_ajuda as a (guilda_id, jogador_id, ocorrencia_id, etapa, motivo, recado_caminho, recado_enviado_em)
  values (o.guilda_id, v_jogador, o.id, v_etapa, p_motivo, p_recado, case when p_recado is not null then now() end)
  on conflict (ocorrencia_id) where respondido_em is null do update
     set etapa = excluded.etapa, motivo = excluded.motivo,
         recado_caminho = coalesce(excluded.recado_caminho, a.recado_caminho),
         recado_enviado_em = coalesce(excluded.recado_enviado_em, a.recado_enviado_em)
  returning id into v_id;

  v_titulo := j.nome || ' pediu ajuda em ' || o.titulo;
  v_texto := case when v_etapa is not null then 'Etapa ' || v_etapa || ', “' || trim(m.etapas[v_etapa]) || '”: ' else '' end
             || '“' || public.texto_do_motivo(p_motivo) || '”.';
  insert into public.alertas (guilda_id, jogador_id, categoria, precisa, titulo, texto, referencia_id)
  values (o.guilda_id, v_jogador, 'ajuda', true, v_titulo, v_texto, v_id)
  on conflict (categoria, referencia_id) where precisa and resolvido_em is null
  do update set texto = excluded.texto;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Guardião
-- ---------------------------------------------------------------------------
create function public.responder_ajuda(p_pedido_id uuid, p_resposta text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid      uuid := public._exigir_guardiao_logado();
  v_resposta text := public._limpar_texto(p_resposta);
  a          public.pedidos_ajuda;
begin
  select * into a from public.pedidos_ajuda where id = p_pedido_id for update;
  if not found or not public.eh_guardiao(a.guilda_id) then
    perform public._erro('ajuda_nao_encontrada', 'Esse pedido de ajuda não está mais aqui.');
  end if;
  if a.respondido_em is not null then
    perform public._erro('ajuda_respondida',
      coalesce(public.guardiao_para_o_jogador(a.guilda_id, a.respondido_por), 'Outro Guardião') || ' já cuidou desse pedido.');
  end if;
  if v_resposta is null or char_length(v_resposta) > 280 then
    perform public._erro('resposta_invalida', 'Escreva uma resposta de até 280 letras.');
  end if;
  update public.pedidos_ajuda set resposta = v_resposta, respondido_em = now(), respondido_por = v_uid where id = a.id;
  perform public._resolver_alerta('ajuda', a.id);
  perform public._criar_novidade(a.jogador_id, 'ajuda_respondida',
    coalesce(public.guardiao_para_o_jogador(a.guilda_id, v_uid), 'O Guardião') || ' respondeu: “' || v_resposta || '”',
    a.ocorrencia_id);
end;
$$;

-- Conversaram ao vivo: o jogador só deixa de ver "Esperando ajuda". Se outro Guardião já cuidou, não muda nada.
create function public.resolver_ajuda(p_pedido_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
  a     public.pedidos_ajuda;
begin
  select * into a from public.pedidos_ajuda where id = p_pedido_id for update;
  if not found or not public.eh_guardiao(a.guilda_id) then
    perform public._erro('ajuda_nao_encontrada', 'Esse pedido de ajuda não está mais aqui.');
  end if;
  if a.respondido_em is null then
    update public.pedidos_ajuda set respondido_em = now(), respondido_por = v_uid where id = a.id;
    perform public._resolver_alerta('ajuda', a.id);
  end if;
end;
$$;

-- O lembrete (categoria missao) só aparece no dia dele e enquanto houver missão esperando; o número é o de agora.
-- "resolvido_por" é nulo quando quem resolveu saiu da guilda ("Ex-Guardião").
create function public.alertas_da_guilda(p_guilda_id uuid)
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
               'titulo', case when x.categoria <> 'missao' then x.titulo
                              when e.total = 1 then '1 missão esperando você'
                              else e.total || ' missões esperando você' end,
               'texto', case when x.categoria = 'missao' then e.por_jogador else x.texto end,
               'referencia_id', x.referencia_id, 'criado_em', x.criado_em,
               'novo', x.lido_em is null and x.resolvido_em is null,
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
       where x.grupo is not null
    )
    select jsonb_build_object(
      'precisa',    coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'precisa'), '[]'::jsonb),
      'saber',      coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'saber'), '[]'::jsonb),
      'anteriores', coalesce(jsonb_agg(j order by quando desc, id) filter (where grupo = 'anteriores'), '[]'::jsonb))
    from y);
end;
$$;

revoke execute on function public.pedir_ajuda(uuid, public.motivo_ajuda, int, text), public.responder_ajuda(uuid, text),
  public.resolver_ajuda(uuid), public.alertas_da_guilda(uuid) from public, anon;
grant execute on function public.pedir_ajuda(uuid, public.motivo_ajuda, int, text), public.responder_ajuda(uuid, text),
  public.resolver_ajuda(uuid), public.alertas_da_guilda(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Meu dia: igual à anterior, mais "ajuda" em cada missão por fazer: o último pedido, com a resposta se já veio
-- ("Esperando ajuda · parou na etapa 2" enquanto "esperando" for verdadeiro)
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
