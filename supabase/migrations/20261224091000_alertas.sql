-- US-B08 · Alertas do Guardião em tempo real (telas: US-D04 na web e US-E06 no celular)
--
-- alertas          um aviso da guilda. "Resolvido" vale para todos os Guardiões; "lido" é de cada um
-- alertas_lidos    quem já leu o quê
--
-- alertas_da_guilda     os três grupos da tela: Precisa de você, Para saber e Anteriores
-- marcar_alertas_lidos  "Marcar como lido" e "Marcar tudo como lido"
--
-- Grupos
--   precisa     pedido de ajuda e "Quero conversar", até alguém resolver, sem prazo
--   saber       os outros avisos que este Guardião não leu, por 7 dias ou até a data do aviso passar (vale_ate)
--   anteriores  resolvidos ou lidos nos últimos 7 dias
-- O filtro é na consulta, sem rotina de limpeza, como nas novidades do jogador.
--
-- Os alertas nascem nas próprias tabelas (gatilhos), na mesma transação: não existe pedido sem aviso.
--   combinados.conversa_em preenchido  cria; esvaziado (manter, mudar ou encerrar) resolve
--   pedidos_loja cancelado             cria um "para saber"
--   pedido de ajuda                    na migration seguinte
--
-- Missões, pedidos da loja e ideias esperando não viram alerta: ficam no Validar. A exceção é o lembrete de sexta e
-- domingo (20261224093000_lembretes.sql).

create type public.categoria_alerta as enum ('ajuda', 'escola', 'loja', 'combinado', 'missao', 'guilda');

create table public.alertas (
  id            uuid primary key default gen_random_uuid(),
  guilda_id     uuid not null references public.guildas (id) on delete cascade,
  jogador_id    uuid,
  categoria     public.categoria_alerta not null,
  precisa       boolean not null default false,
  titulo        text not null check (char_length(trim(titulo)) between 1 and 200),
  texto         text check (char_length(texto) <= 500),
  referencia_id uuid,
  vale_ate      date,
  criado_em     timestamptz not null default now(),
  resolvido_em  timestamptz,
  resolvido_por uuid references auth.users (id) on delete set null,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint alertas_resolvido_check check (precisa or resolvido_em is null)
);
create index alertas_guilda_idx on public.alertas (guilda_id, criado_em desc);
create index alertas_jogador_idx on public.alertas (jogador_id);
-- Tocar duas vezes não cria dois alertas da mesma coisa.
create unique index alertas_um_aberto_idx on public.alertas (categoria, referencia_id)
  where precisa and resolvido_em is null;
comment on table public.alertas is 'Avisos para os Guardiões. Separada das novidades do jogador (US-B13).';
comment on column public.alertas.precisa is 'Precisa de você: fica até alguém resolver. Falso: Para saber.';
comment on column public.alertas.referencia_id is 'Pedido de ajuda, combinado ou pedido da loja, conforme a categoria. Sem chave estrangeira.';
comment on column public.alertas.vale_ate is 'Último dia em que o aviso faz sentido (agenda escolar). Nulo: só os 7 dias.';

create table public.alertas_lidos (
  alerta_id  uuid not null references public.alertas (id) on delete cascade,
  usuario_id uuid not null references auth.users (id) on delete cascade,
  lido_em    timestamptz not null default now(),
  primary key (alerta_id, usuario_id)
);
create index alertas_lidos_usuario_idx on public.alertas_lidos (usuario_id);

revoke all on public.alertas, public.alertas_lidos from anon, authenticated;
grant select on public.alertas, public.alertas_lidos to authenticated;
grant select, insert, update, delete on public.alertas, public.alertas_lidos to service_role;
alter table public.alertas enable row level security;
alter table public.alertas_lidos enable row level security;

create policy alertas_select on public.alertas
  for select to authenticated using (public.eh_guardiao(guilda_id));
create policy alertas_lidos_select on public.alertas_lidos
  for select to authenticated using (usuario_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Criar e resolver: só as funções do banco
-- ---------------------------------------------------------------------------
create function public._resolver_alerta(p_categoria public.categoria_alerta, p_referencia_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.alertas set resolvido_em = now(), resolvido_por = auth.uid()
   where categoria = p_categoria and referencia_id = p_referencia_id and precisa and resolvido_em is null;
$$;

create function public._alerta_do_combinado()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.conversa_em is null then
    perform public._resolver_alerta('combinado', new.id);
    return null;
  end if;
  insert into public.alertas (guilda_id, jogador_id, categoria, precisa, titulo, texto, referencia_id, criado_em)
  select j.guilda_id, j.id, 'combinado', true, j.nome || ' quer conversar sobre um combinado',
         '“' || case when new.muda_em > public.hoje_sp() then new.titulo_antes else new.titulo end || '”',
         new.id, new.conversa_em
    from public.jogadores j where j.id = new.jogador_id
  on conflict (categoria, referencia_id) where precisa and resolvido_em is null do nothing;
  return null;
end;
$$;
create trigger combinados_pede_conversa
  after insert on public.combinados
  for each row when (new.conversa_em is not null)
  execute function public._alerta_do_combinado();
create trigger combinados_muda_conversa
  after update of conversa_em on public.combinados
  for each row when ((old.conversa_em is null) <> (new.conversa_em is null))
  execute function public._alerta_do_combinado();

create function public._alerta_do_pedido_cancelado()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.alertas (guilda_id, jogador_id, categoria, titulo, texto, referencia_id)
  select j.guilda_id, j.id, 'loja', j.nome || ' cancelou um pedido',
         new.titulo || case new.preco when 1 then '. A moeda voltou' else '. As ' || new.preco || ' moedas voltaram' end
           || '; não precisa fazer nada.', new.id
    from public.jogadores j where j.id = new.jogador_id;
  return null;
end;
$$;
create trigger pedidos_loja_cancelado
  after update of status on public.pedidos_loja
  for each row when (new.status = 'cancelado' and old.status <> 'cancelado')
  execute function public._alerta_do_pedido_cancelado();

revoke execute on function public._resolver_alerta(public.categoria_alerta, uuid), public._alerta_do_combinado(),
  public._alerta_do_pedido_cancelado() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Ler
-- ---------------------------------------------------------------------------
create function public.marcar_alertas_lidos(p_ids uuid[])
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid   uuid := public._exigir_guardiao_logado();
  v_total int;
begin
  insert into public.alertas_lidos (alerta_id, usuario_id)
  select a.id, v_uid from public.alertas a
   where a.id = any (p_ids) and public.eh_guardiao(a.guilda_id)
  on conflict do nothing;
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
revoke execute on function public.marcar_alertas_lidos(uuid[]) from public, anon;
grant execute on function public.marcar_alertas_lidos(uuid[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Tempo real: a tabela de alertas, o que muda a fila do Validar (o que um Guardião responde some para os
-- outros) e o sino do jogador. O Realtime usa a mesma RLS da leitura.
-- ---------------------------------------------------------------------------
do $$
declare
  t text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  foreach t in array array['alertas', 'missoes_dia', 'pedidos_loja', 'sugestoes', 'novidades'] loop
    if not exists (select 1 from pg_publication_tables
                    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end;
$$;

-- "Quero conversar" pedido antes desta migration.
insert into public.alertas (guilda_id, jogador_id, categoria, precisa, titulo, texto, referencia_id, criado_em)
select c.guilda_id, c.jogador_id, 'combinado', true, j.nome || ' quer conversar sobre um combinado',
       '“' || c.titulo || '”', c.id, c.conversa_em
  from public.combinados c join public.jogadores j on j.id = c.jogador_id
 where c.conversa_em is not null;
