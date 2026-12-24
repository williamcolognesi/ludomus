-- US-B05 · Combinados da guilda (US-D06, US-J10)
--
-- Guardião
--   salvar_combinado     novo, ativar um rascunho ou editar. Sempre com os 4 critérios
--   salvar_rascunho      "Levar para a reunião de família": sem critérios, sem valer, o jogador não vê
--   descartar_rascunho   apaga o rascunho
--   pausar_combinado     pausa ou retoma na hora, e avisa
--   encerrar_combinado   sai do app e fica no histórico
--   manter_combinado     "Manter como está" / "Já conversamos": responde ao "Quero conversar"
-- Jogador
--   meus_combinados      os que valem e os pausados
--   quero_conversar      marca o pedido. O combinado continua valendo como está. O alerta ao Guardião é da US-B08
--
-- Quando vale: o novo vale amanhã se "Mostrar para o jogador antes" estiver ligado, ou hoje se não. Rascunho
-- ativado e edição valem sempre no dia seguinte. Até lá o jogador vê "Mudou hoje", com o antes e o depois, e o
-- texto que ainda vale fica em titulo_antes e consequencia_antes. Sem rotina: quem lê compara muda_em com hoje.
--
-- Erros: sem_permissao, nao_e_jogador, jogador_invalido, combinado_nao_encontrado, combinado_invalido,
--        consequencia_invalida, faltam_criterios, combinado_pausado

create type public.status_combinado as enum ('rascunho', 'valendo', 'pausado', 'encerrado');

create table public.combinados (
  id                 uuid primary key default gen_random_uuid(),
  guilda_id          uuid not null,
  jogador_id         uuid not null,
  titulo             text not null check (char_length(trim(titulo)) between 1 and 80),
  consequencia       text check (char_length(consequencia) between 1 and 280),
  status             public.status_combinado not null,
  criterios_em       timestamptz,
  vale_desde         date,
  titulo_antes       text,
  consequencia_antes text,
  muda_em            date,
  rascunho_de        uuid references public.combinados (id) on delete set null,
  conversa_em        timestamptz,
  criado_por         uuid references auth.users (id) on delete set null,
  criado_em          timestamptz not null default now(),
  alterado_por       uuid references auth.users (id) on delete set null,
  alterado_em        timestamptz,
  pausado_por        uuid references auth.users (id) on delete set null,
  pausado_em         timestamptz,
  encerrado_por      uuid references auth.users (id) on delete set null,
  encerrado_em       timestamptz,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint combinados_criterios_check check (
    status = 'rascunho' or (criterios_em is not null and consequencia is not null and vale_desde is not null)),
  constraint combinados_mudanca_check check (
    (muda_em is null) = (titulo_antes is null) and (muda_em is null) = (consequencia_antes is null)),
  constraint combinados_pausado_check check ((status = 'pausado') = (pausado_em is not null)),
  constraint combinados_encerrado_check check ((status = 'encerrado') = (encerrado_em is not null)),
  constraint combinados_rascunho_check check (rascunho_de is null or status = 'rascunho')
);
create index combinados_guilda_idx on public.combinados (guilda_id, status);
create index combinados_jogador_idx on public.combinados (jogador_id, status);
create index combinados_rascunho_idx on public.combinados (rascunho_de) where rascunho_de is not null;
comment on table public.combinados is 'Acordo com consequência justa. Só vale depois dos 4 critérios da Disciplina Positiva.';
comment on column public.combinados.muda_em is 'Dia em que titulo e consequencia passam a valer; antes dele valem titulo_antes e consequencia_antes.';
comment on column public.combinados.rascunho_de is 'Rascunho de mudança num combinado que continua valendo. Ativar edita o original.';
comment on column public.combinados.conversa_em is 'Quando o jogador tocou em "Quero conversar". Nulo depois de respondido.';

alter table public.combinados enable row level security;
revoke all on public.combinados from anon, authenticated;
grant select on public.combinados to authenticated;
grant select, insert, update, delete on public.combinados to service_role;
create policy combinados_select_guardiao on public.combinados
  for select to authenticated using (public.eh_guardiao(guilda_id));
-- Rascunho e histórico são só dos Guardiões.
create policy combinados_select_jogador on public.combinados
  for select to authenticated
  using (jogador_id = (select public.meu_jogador_id()) and status in ('valendo', 'pausado'));

create function public._combinado_do_guardiao(p_combinado_id uuid)
returns public.combinados
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.combinados;
begin
  perform public._exigir_guardiao_logado();
  select * into c from public.combinados where id = p_combinado_id for update;
  if not found or not public.eh_guardiao(c.guilda_id) or c.status = 'encerrado' then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado não está mais valendo.');
  end if;
  return c;
end;
$$;

create function public.salvar_combinado(
  p_guilda_id     uuid,
  p_jogador_id    uuid,
  p_titulo        text,
  p_consequencia  text,
  p_criterios     text[],
  p_mostrar_antes boolean default true,
  p_combinado_id  uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_titulo text := public._limpar_texto(p_titulo);
  v_conseq text := public._limpar_texto(p_consequencia);
  v_hoje   date := public.hoje_sp();
  v_id     uuid;
  c        public.combinados;
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if not exists (select 1 from public.jogadores where id = p_jogador_id and guilda_id = p_guilda_id) then
    perform public._erro('jogador_invalido', 'Escolha um jogador desta guilda.');
  end if;
  if v_titulo is null or char_length(v_titulo) > 80 then
    perform public._erro('combinado_invalido', 'Escreva o combinado em até 80 letras.');
  end if;
  if v_conseq is null or char_length(v_conseq) > 280 then
    perform public._erro('consequencia_invalida', 'Diga, em até 280 letras, o que vocês fazem se não der certo.');
  end if;
  if not coalesce(p_criterios @> array['relacionado', 'respeitoso', 'razoavel', 'util'], false) then
    perform public._erro('faltam_criterios', 'Confira os 4 critérios: relacionado, respeitoso, razoável e útil.');
  end if;

  if p_combinado_id is null then
    insert into public.combinados (guilda_id, jogador_id, titulo, consequencia, status, criterios_em, vale_desde, criado_por)
    values (p_guilda_id, p_jogador_id, v_titulo, v_conseq, 'valendo', now(),
            v_hoje + case when coalesce(p_mostrar_antes, true) then 1 else 0 end, v_uid)
    returning id into v_id;
    perform public._criar_novidade(p_jogador_id, 'combinado_novo', 'Combinado novo: ' || v_titulo, v_id);
    return v_id;
  end if;

  c := public._combinado_do_guardiao(p_combinado_id);
  if c.guilda_id <> p_guilda_id then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado não está mais valendo.');
  end if;
  -- O rascunho ainda pode mudar de jogador; o que já vale, não: é um acordo com aquela criança.
  if c.jogador_id <> p_jogador_id and (c.status <> 'rascunho' or c.rascunho_de is not null) then
    perform public._erro('jogador_invalido', 'Para outro jogador, crie um combinado novo.');
  end if;

  if c.status = 'rascunho' and c.rascunho_de is null then
    update public.combinados
       set jogador_id = p_jogador_id, titulo = v_titulo, consequencia = v_conseq, status = 'valendo',
           criterios_em = now(), vale_desde = v_hoje + 1, alterado_por = v_uid, alterado_em = now()
     where id = c.id;
    perform public._criar_novidade(p_jogador_id, 'combinado_novo', 'Combinado novo: ' || v_titulo, c.id);
    return c.id;
  end if;

  -- Rascunho de mudança: muda o original e o rascunho some.
  if c.status = 'rascunho' then
    v_id := c.rascunho_de;
    delete from public.combinados where id = c.id;
    c := public._combinado_do_guardiao(v_id);
  end if;

  update public.combinados
     set titulo = v_titulo, consequencia = v_conseq, criterios_em = now(),
         -- Segunda edição no mesmo dia: o "antes" continua sendo o que vale hoje. Se o combinado nem começou a
         -- valer, não há antes.
         titulo_antes       = case when c.vale_desde > v_hoje then null
                                   when c.muda_em > v_hoje then c.titulo_antes else c.titulo end,
         consequencia_antes = case when c.vale_desde > v_hoje then null
                                   when c.muda_em > v_hoje then c.consequencia_antes else c.consequencia end,
         muda_em            = case when c.vale_desde > v_hoje then null else v_hoje + 1 end,
         conversa_em = null, alterado_por = v_uid, alterado_em = now()
   where id = c.id;
  perform public._criar_novidade(c.jogador_id, 'combinado_mudou', 'Um combinado mudou: ' || v_titulo, c.id);
  return c.id;
end;
$$;

-- p_rascunho_de: mudança pensada para um combinado que continua valendo.
create function public.salvar_rascunho(
  p_guilda_id    uuid,
  p_jogador_id   uuid,
  p_titulo       text,
  p_consequencia text default null,
  p_rascunho_de  uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_titulo text := public._limpar_texto(p_titulo);
  v_conseq text := public._limpar_texto(p_consequencia);
  v_id     uuid;
  c        public.combinados;
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if not exists (select 1 from public.jogadores where id = p_jogador_id and guilda_id = p_guilda_id) then
    perform public._erro('jogador_invalido', 'Escolha um jogador desta guilda.');
  end if;
  if v_titulo is null or char_length(v_titulo) > 80 then
    perform public._erro('combinado_invalido', 'Escreva o combinado em até 80 letras.');
  end if;
  if char_length(v_conseq) > 280 then
    perform public._erro('consequencia_invalida', 'Use até 280 letras.');
  end if;
  if p_rascunho_de is not null then
    c := public._combinado_do_guardiao(p_rascunho_de);
    if c.guilda_id <> p_guilda_id or c.status = 'rascunho' then
      perform public._erro('combinado_nao_encontrado', 'Esse combinado não está mais valendo.');
    end if;
    if c.jogador_id <> p_jogador_id then
      perform public._erro('jogador_invalido', 'Para outro jogador, crie um combinado novo.');
    end if;
  end if;

  insert into public.combinados (guilda_id, jogador_id, titulo, consequencia, status, rascunho_de, criado_por)
  values (p_guilda_id, p_jogador_id, v_titulo, v_conseq, 'rascunho', p_rascunho_de, v_uid)
  returning id into v_id;
  return v_id;
end;
$$;

create function public.descartar_rascunho(p_combinado_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.combinados := public._combinado_do_guardiao(p_combinado_id);
begin
  if c.status <> 'rascunho' then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado já vale. Use "Encerrar".');
  end if;
  delete from public.combinados where id = c.id;
end;
$$;

create function public.pausar_combinado(p_combinado_id uuid, p_pausar boolean default true)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c        public.combinados := public._combinado_do_guardiao(p_combinado_id);
  v_pausar boolean := coalesce(p_pausar, true);
begin
  if c.status = 'rascunho' then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado ainda é um rascunho.');
  end if;
  if v_pausar = (c.status = 'pausado') then
    return;
  end if;
  update public.combinados
     set status = case when v_pausar then 'pausado' else 'valendo' end::public.status_combinado,
         pausado_em = case when v_pausar then now() end, pausado_por = case when v_pausar then auth.uid() end
   where id = c.id;
  if v_pausar then
    perform public._criar_novidade(c.jogador_id, 'combinado_pausado', 'Combinado pausado: ' || c.titulo, c.id);
  else
    perform public._criar_novidade(c.jogador_id, 'combinado_retomado', 'Combinado voltou a valer: ' || c.titulo, c.id);
  end if;
end;
$$;

create function public.encerrar_combinado(p_combinado_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.combinados := public._combinado_do_guardiao(p_combinado_id);
begin
  if c.status = 'rascunho' then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado ainda é um rascunho. Use "Descartar".');
  end if;
  -- O histórico guarda o que valeu: a mudança marcada para amanhã não chegou a valer.
  update public.combinados
     set titulo = case when c.muda_em > public.hoje_sp() then c.titulo_antes else c.titulo end,
         consequencia = case when c.muda_em > public.hoje_sp() then c.consequencia_antes else c.consequencia end,
         titulo_antes = null, consequencia_antes = null, muda_em = null, conversa_em = null,
         pausado_em = null, pausado_por = null,
         status = 'encerrado', encerrado_em = now(), encerrado_por = auth.uid()
   where id = c.id;
  -- Mudança em rascunho vira ideia de combinado novo.
  update public.combinados set rascunho_de = null where rascunho_de = c.id;
end;
$$;

create function public.manter_combinado(p_combinado_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  c public.combinados := public._combinado_do_guardiao(p_combinado_id);
begin
  -- Outro Guardião já respondeu.
  if c.conversa_em is null then
    return;
  end if;
  update public.combinados set conversa_em = null where id = c.id;
  perform public._criar_novidade(c.jogador_id, 'combinado_conversado',
                                 'Vocês conversaram e o combinado continua como estava: ' || c.titulo, c.id);
end;
$$;

create function public.quero_conversar(p_combinado_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_status  public.status_combinado;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode pedir para conversar.');
  end if;
  select status into v_status from public.combinados
   where id = p_combinado_id and jogador_id = v_jogador and status in ('valendo', 'pausado') for update;
  if not found then
    perform public._erro('combinado_nao_encontrado', 'Esse combinado não está mais valendo.');
  end if;
  if v_status = 'pausado' then
    perform public._erro('combinado_pausado', 'Esse combinado está pausado.');
  end if;
  update public.combinados set conversa_em = coalesce(conversa_em, now()) where id = p_combinado_id;
end;
$$;

-- Nulo quando a sessão acabou. "antes" só vem no dia em que mudou; "vale_desde" no futuro é "vale a partir de amanhã".
create function public.meus_combinados()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', c.id, 'titulo', c.titulo, 'consequencia', c.consequencia,
             'vale_desde', case when c.muda_em > h.hoje then c.muda_em else c.vale_desde end,
             'ja_vale', c.vale_desde <= h.hoje,
             'mudou_hoje', coalesce(c.muda_em > h.hoje, false),
             'antes', case when c.muda_em > h.hoje then jsonb_build_object(
               'titulo', c.titulo_antes, 'consequencia', c.consequencia_antes) end,
             'pausado', c.status = 'pausado',
             'pausado_por', public.guardiao_para_o_jogador(c.guilda_id, c.pausado_por),
             'conversa_pedida', c.conversa_em is not null,
             'com', public.guardiao_para_o_jogador(c.guilda_id, coalesce(c.alterado_por, c.criado_por)),
             'data', (coalesce(c.alterado_em, c.criado_em) at time zone 'America/Sao_Paulo')::date)
           order by c.status, c.criado_em, c.id)
      from public.combinados c
     where c.jogador_id = j.id and c.status in ('valendo', 'pausado')), '[]'::jsonb)
  from public.jogadores j
  cross join (select public.hoje_sp() as hoje) h
  where j.id = (select public.meu_jogador_id());
$$;

revoke execute on function
  public._combinado_do_guardiao(uuid),
  public.salvar_combinado(uuid, uuid, text, text, text[], boolean, uuid),
  public.salvar_rascunho(uuid, uuid, text, text, uuid), public.descartar_rascunho(uuid),
  public.pausar_combinado(uuid, boolean), public.encerrar_combinado(uuid), public.manter_combinado(uuid),
  public.quero_conversar(uuid), public.meus_combinados()
  from public, anon, authenticated;
grant execute on function
  public.salvar_combinado(uuid, uuid, text, text, text[], boolean, uuid),
  public.salvar_rascunho(uuid, uuid, text, text, uuid), public.descartar_rascunho(uuid),
  public.pausar_combinado(uuid, boolean), public.encerrar_combinado(uuid), public.manter_combinado(uuid),
  public.quero_conversar(uuid), public.meus_combinados()
  to authenticated;
