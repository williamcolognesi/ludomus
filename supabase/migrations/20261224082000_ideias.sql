-- US-B05 · Ideias do jogador: sugestões de missão (US-J08, US-D03)
--
-- sugerir_missao       o jogador manda. Até 3 esperando ao mesmo tempo; a vaga volta quando o Guardião responde
-- aprovar_sugestao     vira missão de uma vez só, com dificuldade (XP), moedas, dia e período do Guardião
-- deixar_para_depois   fica para outra vez, com recado se quiser. Nada é tirado
-- minhas_ideias        as que esperam, sempre; as respondidas, por 30 dias
--
-- Responder de novo não muda nada nem dá erro: outro Guardião já respondeu.
--
-- Erros: nao_e_jogador, titulo_invalido, habilidade_invalida, quando_invalido, muitas_ideias,
--        sugestao_nao_encontrada, recado_invalido, e os de salvar_missao ao aprovar.

create type public.quando_sugestao as enum ('hoje', 'amanha', 'semana');
create type public.status_sugestao as enum ('esperando', 'virou_missao', 'para_depois');

create table public.sugestoes (
  id             uuid primary key default gen_random_uuid(),
  guilda_id      uuid not null,
  jogador_id     uuid not null,
  titulo         text not null check (char_length(trim(titulo)) between 1 and 60),
  habilidade     text not null references public.habilidades (codigo),
  quando         public.quando_sugestao not null,
  status         public.status_sugestao not null default 'esperando',
  recado         text check (char_length(recado) between 1 and 280),
  missao_id      uuid references public.missoes (id) on delete set null,
  criado_em      timestamptz not null default now(),
  respondido_em  timestamptz,
  respondido_por uuid references auth.users (id) on delete set null,
  foreign key (jogador_id, guilda_id) references public.jogadores (id, guilda_id) on delete cascade,
  constraint sugestoes_resposta_check check ((status = 'esperando') = (respondido_em is null))
);
create index sugestoes_jogador_idx on public.sugestoes (jogador_id, criado_em desc);
create index sugestoes_guilda_idx on public.sugestoes (guilda_id) where status = 'esperando';
create index sugestoes_missao_idx on public.sugestoes (missao_id);
comment on table public.sugestoes is 'Ideias de missão do jogador. Só viram missão quando o Guardião aprova.';

alter table public.sugestoes enable row level security;
revoke all on public.sugestoes from anon, authenticated;
grant select on public.sugestoes to authenticated;
grant select, insert, update, delete on public.sugestoes to service_role;
create policy sugestoes_select_guardiao on public.sugestoes
  for select to authenticated using (public.eh_guardiao(guilda_id));
create policy sugestoes_select_jogador on public.sugestoes
  for select to authenticated using (jogador_id = (select public.meu_jogador_id()));

create function public.sugerir_missao(p_titulo text, p_habilidade text, p_quando public.quando_sugestao)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  v_titulo  text := public._limpar_texto(p_titulo);
  v_guilda  uuid;
  v_id      uuid;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode sugerir uma missão.');
  end if;
  if v_titulo is null or char_length(v_titulo) > 60 then
    perform public._erro('titulo_invalido', 'Conte a sua ideia em até 60 letras.');
  end if;
  if p_habilidade is null or not exists (select 1 from public.habilidades where codigo = p_habilidade) then
    perform public._erro('habilidade_invalida', 'Escolha uma das habilidades.');
  end if;
  if p_quando is null then
    perform public._erro('quando_invalido', 'Escolha quando você quer fazer.');
  end if;

  -- Uma por vez, para o limite valer mesmo com dois envios juntos.
  select guilda_id into v_guilda from public.jogadores where id = v_jogador for no key update;
  if (select count(*) from public.sugestoes where jogador_id = v_jogador and status = 'esperando') >= 3 then
    perform public._erro('muitas_ideias', 'Você já tem 3 ideias esperando. Quando o seu Guardião responder uma, você pode mandar outra.');
  end if;

  insert into public.sugestoes (guilda_id, jogador_id, titulo, habilidade, quando)
  values (v_guilda, v_jogador, v_titulo, p_habilidade, p_quando)
  returning id into v_id;
  return v_id;
end;
$$;

create function public._sugestao_do_guardiao(p_sugestao_id uuid)
returns public.sugestoes
language plpgsql
security definer
set search_path = ''
as $$
declare
  s public.sugestoes;
begin
  perform public._exigir_guardiao_logado();
  select * into s from public.sugestoes where id = p_sugestao_id for update;
  if not found or not public.eh_guardiao(s.guilda_id) then
    perform public._erro('sugestao_nao_encontrada', 'Essa sugestão não está na sua guilda.');
  end if;
  return s;
end;
$$;

-- Devolve a missão criada; nulo se outro Guardião já deixou para outra vez.
create function public.aprovar_sugestao(
  p_sugestao_id uuid,
  p_dificuldade public.dificuldade_missao,
  p_moedas      int,
  p_data        date,
  p_periodo     public.periodo_dia,
  p_recado      text default null,
  p_confirmacao public.confirmacao_missao default 'na_hora',
  p_icone       text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  s        public.sugestoes := public._sugestao_do_guardiao(p_sugestao_id);
  v_recado text := public._limpar_texto(p_recado);
  v_missao uuid;
begin
  if s.status <> 'esperando' then
    return s.missao_id;
  end if;
  if char_length(v_recado) > 280 then
    perform public._erro('recado_invalido', 'O recado pode ter até 280 letras.');
  end if;
  if p_dificuldade is null then
    perform public._erro('dificuldade_invalida', 'Escolha a dificuldade da missão.');
  end if;

  v_missao := public.salvar_missao(
    p_guilda_id => s.guilda_id, p_titulo => s.titulo,
    p_icone => coalesce(p_icone, case s.habilidade when 'estudos' then 'book' when 'organizacao' then 'box'
                                                   else 'plant' end),
    p_jogadores => array[s.jogador_id], p_periodo => p_periodo, p_repeticao => 'uma_vez',
    p_confirmacao => coalesce(p_confirmacao, 'na_hora'), p_habilidade => s.habilidade,
    p_dificuldade => p_dificuldade, p_moedas => p_moedas, p_data_unica => p_data);

  update public.sugestoes
     set status = 'virou_missao', missao_id = v_missao, recado = v_recado,
         respondido_em = now(), respondido_por = auth.uid()
   where id = s.id;
  perform public._criar_novidade(s.jogador_id, 'ideia_aprovada', 'Sua ideia virou missão: ' || s.titulo, s.id);
  return v_missao;
end;
$$;

create function public.deixar_para_depois(p_sugestao_id uuid, p_recado text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  s        public.sugestoes := public._sugestao_do_guardiao(p_sugestao_id);
  v_recado text := public._limpar_texto(p_recado);
begin
  if s.status <> 'esperando' then
    return;
  end if;
  if char_length(v_recado) > 280 then
    perform public._erro('recado_invalido', 'O recado pode ter até 280 letras.');
  end if;
  update public.sugestoes
     set status = 'para_depois', recado = v_recado, respondido_em = now(), respondido_por = auth.uid()
   where id = s.id;
  perform public._criar_novidade(s.jogador_id, 'ideia_para_depois', 'Sua ideia fica para outra vez: ' || s.titulo, s.id);
end;
$$;

-- Nulo quando a sessão acabou. A missão mostra o que vale hoje (o Guardião pode ter editado); nula se saiu do app.
create function public.minhas_ideias()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'esperando', e.total, 'limite', 3, 'pode_sugerir', e.total < 3,
    'ideias', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', s.id, 'titulo', s.titulo, 'habilidade', s.habilidade, 'quando', s.quando, 'status', s.status,
               'enviada_em', (s.criado_em at time zone 'America/Sao_Paulo')::date,
               'recado', s.recado, 'de', public.guardiao_para_o_jogador(s.guilda_id, s.respondido_por),
               'missao', case when m.id is not null then jsonb_build_object(
                 'data', m.data_unica, 'periodo', m.periodo, 'moedas', m.moedas,
                 'xp', public.xp_da_dificuldade(m.dificuldade)) end)
             order by s.criado_em desc, s.id)
        from public.sugestoes s
        left join public.missoes m on m.id = s.missao_id and m.removida_em is null
       where s.jogador_id = j.id
         and (s.status = 'esperando' or s.respondido_em > now() - interval '30 days')), '[]'::jsonb))
  from public.jogadores j
  cross join lateral (select count(*)::int as total from public.sugestoes s
                       where s.jogador_id = j.id and s.status = 'esperando') e
  where j.id = (select public.meu_jogador_id());
$$;

revoke execute on function
  public.sugerir_missao(text, text, public.quando_sugestao), public._sugestao_do_guardiao(uuid),
  public.aprovar_sugestao(uuid, public.dificuldade_missao, int, date, public.periodo_dia, text,
                          public.confirmacao_missao, text),
  public.deixar_para_depois(uuid, text), public.minhas_ideias()
  from public, anon, authenticated;
grant execute on function
  public.sugerir_missao(text, text, public.quando_sugestao),
  public.aprovar_sugestao(uuid, public.dificuldade_missao, int, date, public.periodo_dia, text,
                          public.confirmacao_missao, text),
  public.deixar_para_depois(uuid, text), public.minhas_ideias()
  to authenticated;
