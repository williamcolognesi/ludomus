-- US-B05 · Loja: recompensas, pedidos e extrato (US-D07, US-D03, US-J07)
--
-- Guardião
--   salvar_recompensa   cria ou edita. Pedido já feito guarda o nome e o preço da hora da troca.
--   pausar_recompensa   tira da loja por um tempo, ou volta
--   remover_recompensa  tira de vez. Os pedidos já feitos continuam valendo
--   moedas_por_dia      média planejada na semana, para o "são uns 3 dias de missões"
--   entregar_pedido     aguardando → entregue
--   recusar_pedido      aguardando → recusado, com recado obrigatório. As moedas voltam na hora
--                       Os dois, repetidos ou feitos por outro Guardião, não dão erro nem mudam nada: devolvem
--                       quem resolveu e como ficou.
-- Jogador
--   loja                saldo, recompensas (e o que dá para trocar) e "Seus pedidos"
--   trocar_recompensa   desconta uma vez só e vira pedido "Aguardando o Guardião"
--   cancelar_pedido     enquanto espera. As moedas voltam na hora
--   meu_extrato         uma semana (segunda a domingo) de Minhas moedas, até 3 atrás
--
-- Limite: por semana (segunda a domingo) ou por mês do calendário, no horário de Brasília. Pedido recusado ou
-- cancelado não conta. Com ou sem limite, a mesma recompensa tem um pedido esperando por vez: é o que segura o
-- toque duplo.
--
-- Erros (chave na mensagem, texto no HINT):
--   sem_permissao, nao_e_jogador, jogador_invalido, titulo_invalido, categoria_invalida, preco_invalido,
--   limite_invalido, recompensa_nao_encontrada, recompensa_indisponivel, preco_mudou, limite_atingido,
--   sem_saldo, pedido_nao_encontrado, pedido_resolvido, recado_obrigatorio, recado_invalido, semana_invalida

create type public.categoria_recompensa as enum ('diversao', 'comida', 'passeio', 'tela', 'amigos');
create type public.limite_trocas        as enum ('sem_limite', 'semana', 'mes');
create type public.status_pedido        as enum ('aguardando', 'entregue', 'recusado', 'cancelado');

create table public.recompensas (
  id             uuid primary key default gen_random_uuid(),
  guilda_id      uuid not null references public.guildas (id) on delete cascade,
  jogador_id     uuid not null,
  titulo         text not null check (char_length(trim(titulo)) between 1 and 60),
  categoria      public.categoria_recompensa not null,
  preco          int not null check (preco between 1 and 10000),
  limite         public.limite_trocas not null default 'sem_limite',
  pausada_em     timestamptz,
  removida_em    timestamptz,
  criado_por     uuid references auth.users (id) on delete set null,
  criado_em      timestamptz not null default now(),
  atualizado_por uuid references auth.users (id) on delete set null,
  atualizado_em  timestamptz,
  unique (id, jogador_id, guilda_id),
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade
);
create index recompensas_guilda_idx on public.recompensas (guilda_id) where removida_em is null;
create index recompensas_jogador_idx on public.recompensas (jogador_id) where removida_em is null;
comment on table public.recompensas is 'Loja: cada recompensa é de um jogador. Remover só marca removida_em.';

create table public.pedidos_loja (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null,
  jogador_id    uuid not null,
  recompensa_id uuid not null,
  titulo        text not null,
  categoria     public.categoria_recompensa not null,
  preco         int not null check (preco > 0),
  status        public.status_pedido not null default 'aguardando',
  pedido_em     timestamptz not null default now(),
  resolvido_em  timestamptz,
  resolvido_por uuid references auth.users (id) on delete set null,
  recado        text check (char_length(recado) between 1 and 280),
  foreign key (recompensa_id, jogador_id, guilda_id)
    references public.recompensas (id, jogador_id, guilda_id) on delete cascade,
  constraint pedidos_loja_resolvido_check check ((status = 'aguardando') = (resolvido_em is null)),
  constraint pedidos_loja_recusado_check check ((status = 'recusado') = (recado is not null))
);
create unique index pedidos_loja_um_esperando on public.pedidos_loja (recompensa_id) where status = 'aguardando';
create index pedidos_loja_recompensa_idx on public.pedidos_loja (recompensa_id, pedido_em);
create index pedidos_loja_jogador_idx on public.pedidos_loja (jogador_id, pedido_em);
create index pedidos_loja_guilda_idx on public.pedidos_loja (guilda_id) where status = 'aguardando';
comment on table public.pedidos_loja is 'Troca na loja, com o nome e o preço da hora. resolvido_por fica nulo quando o jogador cancela.';

-- ---------------------------------------------------------------------------
-- Extrato: a troca é o único lançamento negativo, e devolve uma vez só
-- ---------------------------------------------------------------------------
alter table public.lancamentos_moedas
  add column pedido_id uuid references public.pedidos_loja (id) on delete cascade,
  drop constraint lancamentos_moedas_missao_check,
  add constraint lancamentos_moedas_tipo_check check (
    case tipo
      when 'missao'          then valor > 0 and ocorrencia_id is not null and pedido_id is null
      when 'troca'           then valor < 0 and pedido_id is not null and ocorrencia_id is null
      when 'troca_devolvida' then valor > 0 and pedido_id is not null and ocorrencia_id is null
      else false
    end);
create unique index lancamentos_moedas_um_por_pedido
  on public.lancamentos_moedas (pedido_id, tipo) where pedido_id is not null;

-- ---------------------------------------------------------------------------
-- Permissões e RLS: só leitura. Gravar é pelas funções abaixo.
-- ---------------------------------------------------------------------------
alter table public.recompensas  enable row level security;
alter table public.pedidos_loja enable row level security;
revoke all on public.recompensas, public.pedidos_loja from anon, authenticated;
grant select on public.recompensas, public.pedidos_loja to authenticated;
grant select, insert, update, delete on public.recompensas, public.pedidos_loja to service_role;

create policy recompensas_select_guardiao on public.recompensas
  for select to authenticated using (public.eh_guardiao(guilda_id));
create policy recompensas_select_jogador on public.recompensas
  for select to authenticated using (jogador_id = (select public.meu_jogador_id()));
create policy pedidos_loja_select_guardiao on public.pedidos_loja
  for select to authenticated using (public.eh_guardiao(guilda_id));
create policy pedidos_loja_select_jogador on public.pedidos_loja
  for select to authenticated using (jogador_id = (select public.meu_jogador_id()));

-- ---------------------------------------------------------------------------
-- Apoio
-- ---------------------------------------------------------------------------

-- Texto livre: sem quebras nem caracteres de controle, sem espaço sobrando. Vazio vira nulo.
create function public._limpar_texto(p_texto text)
returns text
language sql
immutable
set search_path = ''
as $$
  select nullif(trim(regexp_replace(p_texto, '[[:cntrl:][:space:]]+', ' ', 'g')), '');
$$;

create function public._limite_atingido(r public.recompensas)
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select r.limite <> 'sem_limite' and exists (
    select 1 from public.pedidos_loja p
     where p.recompensa_id = r.id and p.status in ('aguardando', 'entregue')
       and (p.pedido_em at time zone 'America/Sao_Paulo')::date >=
           case r.limite when 'semana' then public.inicio_semana(public.hoje_sp())
                         else date_trunc('month', public.hoje_sp()::timestamp)::date end);
$$;

create function public._devolver_moedas(p public.pedidos_loja, p_autor uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id, criado_por)
  values (p.guilda_id, p.jogador_id, p.preco, 'troca_devolvida', p.id, p_autor);
$$;

-- ---------------------------------------------------------------------------
-- Guardião: catálogo
-- ---------------------------------------------------------------------------
create function public.salvar_recompensa(
  p_guilda_id     uuid,
  p_jogador_id    uuid,
  p_titulo        text,
  p_categoria     public.categoria_recompensa,
  p_preco         int,
  p_limite        public.limite_trocas default 'sem_limite',
  p_recompensa_id uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_titulo text := public._limpar_texto(p_titulo);
  v_id     uuid;
  v_dono   uuid;
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if p_recompensa_id is not null then
    select jogador_id into v_dono from public.recompensas
     where id = p_recompensa_id and guilda_id = p_guilda_id and removida_em is null
       for update;
    if not found then
      perform public._erro('recompensa_nao_encontrada', 'Essa recompensa não está mais na loja.');
    end if;
  end if;
  if not exists (select 1 from public.jogadores where id = p_jogador_id and guilda_id = p_guilda_id) then
    perform public._erro('jogador_invalido', 'Escolha um jogador desta guilda.');
  end if;
  -- Os pedidos dela são de quem trocou.
  if v_dono <> p_jogador_id then
    perform public._erro('jogador_invalido', 'Para outro jogador, crie uma recompensa nova.');
  end if;
  if v_titulo is null or char_length(v_titulo) > 60 then
    perform public._erro('titulo_invalido', 'Dê um nome de até 60 letras para a recompensa.');
  end if;
  if p_categoria is null then
    perform public._erro('categoria_invalida', 'Escolha uma categoria.');
  end if;
  if p_preco is null or p_preco not between 1 and 10000 then
    perform public._erro('preco_invalido', 'O preço vai de 1 a 10000 moedas.');
  end if;
  if p_limite is null then
    perform public._erro('limite_invalido', 'Escolha quantas vezes pode trocar.');
  end if;

  if p_recompensa_id is null then
    insert into public.recompensas (guilda_id, jogador_id, titulo, categoria, preco, limite, criado_por)
    values (p_guilda_id, p_jogador_id, v_titulo, p_categoria, p_preco, p_limite, v_uid)
    returning id into v_id;
  else
    update public.recompensas
       set titulo = v_titulo, categoria = p_categoria, preco = p_preco, limite = p_limite,
           atualizado_por = v_uid, atualizado_em = now()
     where id = p_recompensa_id
    returning id into v_id;
  end if;
  return v_id;
end;
$$;

create function public._recompensa_do_guardiao(p_recompensa_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_guilda uuid;
begin
  perform public._exigir_guardiao_logado();
  select guilda_id into v_guilda from public.recompensas
   where id = p_recompensa_id and removida_em is null for update;
  if not found or not public.eh_guardiao(v_guilda) then
    perform public._erro('recompensa_nao_encontrada', 'Essa recompensa não está mais na loja.');
  end if;
end;
$$;

create function public.pausar_recompensa(p_recompensa_id uuid, p_pausar boolean default true)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._recompensa_do_guardiao(p_recompensa_id);
  update public.recompensas
     set pausada_em = case when coalesce(p_pausar, true) then coalesce(pausada_em, now()) end,
         atualizado_por = auth.uid(), atualizado_em = now()
   where id = p_recompensa_id;
end;
$$;

create function public.remover_recompensa(p_recompensa_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._recompensa_do_guardiao(p_recompensa_id);
  update public.recompensas
     set removida_em = now(), atualizado_por = auth.uid(), atualizado_em = now()
   where id = p_recompensa_id;
end;
$$;

-- O que as missões desta semana rendem, em média, por dia. Zero para quem não é da guilda (RLS).
create function public.moedas_por_dia(p_jogador_id uuid)
returns int
language sql
stable
security invoker
set search_path = ''
as $$
  select round(coalesce(sum(o.moedas), 0) / 7.0)::int
    from public.missoes_dia o
    join public.missoes m on m.id = o.missao_id
   where o.jogador_id = p_jogador_id
     and o.data between public.inicio_semana(public.hoje_sp()) and public.inicio_semana(public.hoje_sp()) + 6
     and (m.removida_em is null or o.status in ('aguardando', 'concluida'));
$$;

-- ---------------------------------------------------------------------------
-- Guardião: pedidos
-- ---------------------------------------------------------------------------
create function public._resolver_pedido(p_pedido_id uuid, p_status public.status_pedido, p_recado text)
returns table (status public.status_pedido, resolvido_por uuid, resolvido_em timestamptz, ja_estava_resolvido boolean)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_uid uuid := public._exigir_guardiao_logado();
  p     public.pedidos_loja;
begin
  select * into p from public.pedidos_loja pl where pl.id = p_pedido_id for update;
  if not found or not public.eh_guardiao(p.guilda_id) then
    perform public._erro('pedido_nao_encontrado', 'Esse pedido não está na sua guilda.');
  end if;
  if p.status <> 'aguardando' then
    return query select p.status, p.resolvido_por, p.resolvido_em, true;
    return;
  end if;

  update public.pedidos_loja pl
     set status = p_status, resolvido_em = now(), resolvido_por = v_uid, recado = p_recado
   where pl.id = p.id
  returning * into p;

  if p_status = 'recusado' then
    perform public._devolver_moedas(p, v_uid);
    perform public._criar_novidade(p.jogador_id, 'pedido_recusado',
      'Pedido recusado: ' || p.titulo || '. ' || p.preco
        || case p.preco when 1 then ' moeda voltou' else ' moedas voltaram' end || ' para você.', p.id);
  else
    perform public._criar_novidade(p.jogador_id, 'pedido_entregue', 'Prêmio entregue: ' || p.titulo, p.id);
  end if;
  return query select p.status, p.resolvido_por, p.resolvido_em, false;
end;
$$;

create function public.entregar_pedido(p_pedido_id uuid)
returns table (status public.status_pedido, resolvido_por uuid, resolvido_em timestamptz, ja_estava_resolvido boolean)
language sql
security definer
set search_path = ''
as $$
  select * from public._resolver_pedido(p_pedido_id, 'entregue', null);
$$;

create function public.recusar_pedido(p_pedido_id uuid, p_recado text)
returns table (status public.status_pedido, resolvido_por uuid, resolvido_em timestamptz, ja_estava_resolvido boolean)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_recado text := public._limpar_texto(p_recado);
begin
  if v_recado is null then
    perform public._erro('recado_obrigatorio', 'Escreva um recado explicando o motivo.');
  end if;
  if char_length(v_recado) > 280 then
    perform public._erro('recado_invalido', 'O recado pode ter até 280 letras.');
  end if;
  return query select * from public._resolver_pedido(p_pedido_id, 'recusado', v_recado);
end;
$$;

-- ---------------------------------------------------------------------------
-- Jogador
-- ---------------------------------------------------------------------------

-- p_preco é o que a criança viu ao confirmar: se o Guardião mudou no meio, ela confirma de novo.
create function public.trocar_recompensa(p_recompensa_id uuid, p_preco int)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_saldo   int;
  v_id      uuid;
  r         public.recompensas;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode trocar na loja.');
  end if;
  -- Uma troca por vez para cada jogador: duas ao mesmo tempo não gastam o mesmo saldo.
  perform 1 from public.jogadores where id = v_jogador for no key update;

  select * into r from public.recompensas where id = p_recompensa_id and jogador_id = v_jogador for share;
  if not found then
    perform public._erro('recompensa_nao_encontrada', 'Essa recompensa não está na sua loja.');
  end if;

  -- Toque duplo, ou a resposta que se perdeu na internet: é o mesmo pedido.
  select id into v_id from public.pedidos_loja where recompensa_id = r.id and status = 'aguardando';
  if found then
    return v_id;
  end if;

  if r.removida_em is not null or r.pausada_em is not null then
    perform public._erro('recompensa_indisponivel', 'Essa recompensa não está na loja agora.');
  end if;
  if r.preco is distinct from p_preco then
    perform public._erro('preco_mudou', 'O preço mudou. Confira e confirme de novo.');
  end if;
  if public._limite_atingido(r) then
    perform public._erro('limite_atingido', case r.limite
      when 'semana' then 'Você já trocou esta nesta semana. Na segunda ela volta!'
      else 'Você já trocou esta neste mês. No mês que vem ela volta!' end);
  end if;
  v_saldo := public.saldo_moedas(v_jogador);
  if v_saldo < r.preco then
    perform public._erro('sem_saldo', format('Faltam %s moedas para esta recompensa.', r.preco - v_saldo));
  end if;

  insert into public.pedidos_loja (guilda_id, jogador_id, recompensa_id, titulo, categoria, preco)
  values (r.guilda_id, r.jogador_id, r.id, r.titulo, r.categoria, r.preco)
  returning id into v_id;
  insert into public.lancamentos_moedas (guilda_id, jogador_id, valor, tipo, pedido_id)
  values (r.guilda_id, r.jogador_id, -r.preco, 'troca', v_id);
  return v_id;
end;
$$;

create function public.cancelar_pedido(p_pedido_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  p         public.pedidos_loja;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode cancelar o pedido.');
  end if;
  select * into p from public.pedidos_loja where id = p_pedido_id and jogador_id = v_jogador for update;
  if not found then
    perform public._erro('pedido_nao_encontrado', 'Esse pedido não é seu.');
  end if;
  if p.status = 'cancelado' then
    return;
  end if;
  if p.status <> 'aguardando' then
    perform public._erro('pedido_resolvido', 'Seu Guardião já respondeu esse pedido.');
  end if;
  update public.pedidos_loja set status = 'cancelado', resolvido_em = now() where id = p.id;
  perform public._devolver_moedas(p, null);
end;
$$;

-- situacao: disponivel, esperando (já tem pedido), limite (volta na segunda ou no mês que vem) ou sem_saldo.
-- Nulo quando a sessão acabou.
create function public.loja()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'moedas', s.saldo,
    'recompensas', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', r.id, 'titulo', r.titulo, 'categoria', r.categoria, 'preco', r.preco, 'limite', r.limite,
               'faltam', greatest(r.preco - s.saldo, 0),
               'situacao', case
                 when exists (select 1 from public.pedidos_loja p
                               where p.recompensa_id = r.id and p.status = 'aguardando') then 'esperando'
                 when public._limite_atingido(r) then 'limite'
                 when s.saldo < r.preco then 'sem_saldo'
                 else 'disponivel' end)
             order by r.preco, r.titulo, r.id)
        from public.recompensas r
       where r.jogador_id = j.id and r.removida_em is null and r.pausada_em is null), '[]'::jsonb),
    'pedidos', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', p.id, 'titulo', p.titulo, 'categoria', p.categoria, 'preco', p.preco, 'status', p.status,
               'recado', p.recado, 'de', public.guardiao_para_o_jogador(p.guilda_id, p.resolvido_por))
             order by p.status, p.pedido_em desc, p.id)
        from public.pedidos_loja p
       where p.jogador_id = j.id
         and (p.status = 'aguardando'
              or (p.status in ('entregue', 'recusado')
                  and (p.resolvido_em at time zone 'America/Sao_Paulo')::date = public.hoje_sp()))), '[]'::jsonb))
  from public.jogadores j
  cross join lateral (select public.saldo_moedas(j.id) as saldo) s
  where j.id = (select public.meu_jogador_id());
$$;

-- Ganhou: só missões. Trocou: só o que não voltou.
create function public.meu_extrato(p_semanas_atras int default 0)
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_seg     date;
begin
  if v_jogador is null then
    return null;
  end if;
  if p_semanas_atras is null or p_semanas_atras not between 0 and 3 then
    perform public._erro('semana_invalida', 'Dá para ver esta semana e as 3 anteriores.');
  end if;
  v_seg := public.inicio_semana(public.hoje_sp()) - 7 * p_semanas_atras;

  return (
    with l as (
      select m.*, (m.criado_em at time zone 'America/Sao_Paulo')::date as dia,
             coalesce(o.titulo, p.titulo) as titulo, p.status as pedido, p.recado,
             public.guardiao_para_o_jogador(m.guilda_id, coalesce(o.aprovado_por, p.resolvido_por)) as de
        from public.lancamentos_moedas m
        left join public.missoes_dia o on o.id = m.ocorrencia_id
        left join public.pedidos_loja p on p.id = m.pedido_id
       where m.jogador_id = v_jogador
         and m.criado_em >= v_seg::timestamp at time zone 'America/Sao_Paulo'
         and m.criado_em < (v_seg + 7)::timestamp at time zone 'America/Sao_Paulo'
    )
    select jsonb_build_object(
      'saldo', public.saldo_moedas(v_jogador), 'de', v_seg, 'ate', v_seg + 6,
      'ganhou', coalesce(sum(valor) filter (where tipo = 'missao'), 0),
      'trocou', coalesce(-sum(valor) filter (where tipo = 'troca' and pedido in ('aguardando', 'entregue')), 0),
      'lancamentos', coalesce(jsonb_agg(jsonb_build_object(
          'id', id, 'tipo', tipo, 'valor', valor, 'titulo', titulo, 'dia', dia,
          'pedido', pedido, 'recado', recado, 'guardiao', de)
        order by criado_em desc, valor desc, id), '[]'::jsonb))
    from l);
end;
$$;

revoke execute on function
  public._limpar_texto(text), public._limite_atingido(public.recompensas),
  public._devolver_moedas(public.pedidos_loja, uuid), public._recompensa_do_guardiao(uuid),
  public._resolver_pedido(uuid, public.status_pedido, text),
  public.salvar_recompensa(uuid, uuid, text, public.categoria_recompensa, int, public.limite_trocas, uuid),
  public.pausar_recompensa(uuid, boolean), public.remover_recompensa(uuid), public.moedas_por_dia(uuid),
  public.entregar_pedido(uuid), public.recusar_pedido(uuid, text), public.trocar_recompensa(uuid, int),
  public.cancelar_pedido(uuid), public.loja(), public.meu_extrato(int)
  from public, anon, authenticated;
grant execute on function
  public._limite_atingido(public.recompensas),
  public.salvar_recompensa(uuid, uuid, text, public.categoria_recompensa, int, public.limite_trocas, uuid),
  public.pausar_recompensa(uuid, boolean), public.remover_recompensa(uuid), public.moedas_por_dia(uuid),
  public.entregar_pedido(uuid), public.recusar_pedido(uuid, text), public.trocar_recompensa(uuid, int),
  public.cancelar_pedido(uuid), public.loja(), public.meu_extrato(int)
  to authenticated;
