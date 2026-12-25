-- US-W07, US-B12 · Histórico da guilda: quem fez cada ação nos últimos 30 dias (tela Guardiões)
--
-- historico_da_guilda(guilda, autor, limite)  o mais novo primeiro; "Ver mais" pede um limite maior
--
-- As linhas nascem de gatilhos nas próprias tabelas, na mesma transação da ação: nenhuma função precisa lembrar de
-- registrar. Só entra o que um Guardião fez. O que o jogador faz e o que as rotinas fazem não aparece.
--
-- A linha guarda quem, a ação e de quem se trata; nomes, e-mail e celular são lidos na hora. Assim, quando um jogador ou
-- uma conta é excluída, o nome não fica para trás. Quem saiu aparece como "Ex-Guardião".
-- Mudar a mesma coisa várias vezes em 10 minutos conta uma vez.

create table public.historico_guilda (
  id          uuid primary key default gen_random_uuid(),
  guilda_id   uuid not null references public.guildas (id) on delete cascade,
  autor_id    uuid references auth.users (id) on delete set null,
  acao        text not null,
  titulo      text,
  jogador_id  uuid references public.jogadores (id) on delete cascade,
  missao_id   uuid references public.missoes (id) on delete cascade,
  convite_id  uuid references public.convites (id) on delete cascade,
  aparelho_id uuid references public.aparelhos (id) on delete cascade,
  usuario_id  uuid references auth.users (id) on delete cascade,
  criado_em   timestamptz not null default clock_timestamp()
);
create index historico_guilda_guilda_idx on public.historico_guilda (guilda_id, criado_em desc);
create index historico_guilda_autor_idx on public.historico_guilda (autor_id);
create index historico_guilda_jogador_idx on public.historico_guilda (jogador_id);
create index historico_guilda_missao_idx on public.historico_guilda (missao_id);
create index historico_guilda_convite_idx on public.historico_guilda (convite_id);
create index historico_guilda_aparelho_idx on public.historico_guilda (aparelho_id);
create index historico_guilda_usuario_idx on public.historico_guilda (usuario_id);
comment on table public.historico_guilda is 'Ações dos Guardiões, por 30 dias. Lida só por historico_da_guilda().';
comment on column public.historico_guilda.titulo is 'Nome da missão, da recompensa ou do combinado na hora da ação.';

alter table public.historico_guilda enable row level security;
revoke all on public.historico_guilda from anon, authenticated;
grant select, insert, update, delete on public.historico_guilda to service_role;

-- ---------------------------------------------------------------------------
-- Registrar
-- ---------------------------------------------------------------------------
create function public._registrar_acao()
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
    when 'missoes' then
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

-- O "when" de cada um deixa de fora as mudanças que não são ação de ninguém (ex.: *_por esvaziado ao excluir a conta).
create trigger registra_acao after update on public.missoes_dia for each row
  when (old.status = 'aguardando' and new.status in ('concluida', 'devolvida')) execute function public._registrar_acao();
create trigger registra_criacao after insert on public.missoes for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.missoes for each row
  when (new.atualizado_em is distinct from old.atualizado_em or new.removida_em is distinct from old.removida_em) execute function public._registrar_acao();
create trigger registra_criacao after insert on public.recompensas for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.recompensas for each row
  when (new.atualizado_em is distinct from old.atualizado_em or new.removida_em is distinct from old.removida_em
        or new.pausada_em is distinct from old.pausada_em) execute function public._registrar_acao();
create trigger registra_acao after update on public.pedidos_loja for each row
  when (old.status = 'aguardando' and new.status in ('entregue', 'recusado')) execute function public._registrar_acao();
create trigger registra_acao after update on public.sugestoes for each row
  when (old.status = 'esperando' and new.status <> 'esperando') execute function public._registrar_acao();
create trigger registra_criacao after insert on public.combinados for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.combinados for each row
  when (new.status <> old.status or new.alterado_em is distinct from old.alterado_em
        or (old.conversa_em is not null and new.conversa_em is null)) execute function public._registrar_acao();
create trigger registra_acao after update on public.pedidos_ajuda for each row
  when (old.respondido_em is null and new.respondido_em is not null) execute function public._registrar_acao();
create trigger registra_criacao after insert or delete on public.jogadores for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.jogadores for each row
  when ((old.nome, old.faixa_idade, old.estilo_heroi, old.modo_entrada)
        is distinct from (new.nome, new.faixa_idade, new.estilo_heroi, new.modo_entrada)) execute function public._registrar_acao();
create trigger registra_acao after insert or update on public.credenciais_jogador for each row execute function public._registrar_acao();
create trigger registra_criacao after insert on public.preferencias_jogador for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.preferencias_jogador for each row
  when (old.* is distinct from new.*) execute function public._registrar_acao();
create trigger registra_criacao after insert on public.convites for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.convites for each row
  when (old.status = 'pendente' and (new.status = 'cancelado' or (new.status = 'pendente' and new.token <> old.token)))
  execute function public._registrar_acao();
create trigger registra_criacao after insert on public.aparelhos for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.aparelhos for each row
  when (old.desconectado_em is null and new.desconectado_em is not null) execute function public._registrar_acao();
create trigger registra_acao after insert or delete on public.guardioes_guildas for each row execute function public._registrar_acao();
create trigger registra_acao after update on public.guildas for each row
  when (old.nome <> new.nome) execute function public._registrar_acao();

-- ---------------------------------------------------------------------------
-- Ler
-- ---------------------------------------------------------------------------
-- t = título, j = nome do jogador (ou dos jogadores da missão), x = e-mail, celular ou pessoa
create function public._texto_da_acao(p_acao text, t text, j text, x text)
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

-- total: quantas há no filtro, para o "Ver mais (4)". O filtro é só por quem ainda é da guilda.
create function public.historico_da_guilda(p_guilda_id uuid, p_autor_id uuid default null, p_limite int default 5)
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
    with h as (
      select x.*, gg.usuario_id as ainda_na_guilda
        from public.historico_guilda x
        left join public.guardioes_guildas gg on gg.guilda_id = x.guilda_id and gg.usuario_id = x.autor_id
       where x.guilda_id = p_guilda_id and x.criado_em > now() - interval '30 days'
         and (p_autor_id is null or gg.usuario_id = p_autor_id)
    ), p as (
      select * from h order by criado_em desc, id limit least(greatest(coalesce(p_limite, 5), 1), 500)
    )
    select jsonb_build_object(
      'total', (select count(*) from h),
      'acoes', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'id', p.id, 'autor_id', p.ainda_na_guilda, 'acao', p.acao, 'em', p.criado_em,
                 'quem', case when p.ainda_na_guilda is null then 'Ex-Guardião' else split_part(trim(g.nome), ' ', 1) end,
                 'texto', public._texto_da_acao(p.acao, p.titulo,
                   coalesce(j.nome, (select string_agg(jm.nome, ' e ' order by jm.nome) from public.missoes_jogadores mj
                                       join public.jogadores jm on jm.id = mj.jogador_id where mj.missao_id = p.missao_id)),
                   coalesce(c.email, a.nome, split_part(trim(u.nome), ' ', 1))))
               order by p.criado_em desc, p.id)
          from p
          left join public.guardioes g on g.id = p.autor_id
          left join public.jogadores j on j.id = p.jogador_id
          left join public.convites c on c.id = p.convite_id
          left join public.aparelhos a on a.id = p.aparelho_id
          left join public.guardioes u on u.id = p.usuario_id), '[]'::jsonb)));
end;
$$;

revoke execute on function public._registrar_acao(), public._texto_da_acao(text, text, text, text) from public, anon, authenticated;
revoke execute on function public.historico_da_guilda(uuid, uuid, int) from public, anon;
grant execute on function public.historico_da_guilda(uuid, uuid, int) to authenticated;

-- ---------------------------------------------------------------------------
-- Excluir jogador: igual à anterior, mas o celular dele é apagado, e não só desconectado. O nome do celular costuma levar
-- o nome da criança ("Celular de Lia").
-- ---------------------------------------------------------------------------
create or replace function public.excluir_jogador(p_jogador_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid     uuid := public._exigir_guardiao_logado();
  j         public.jogadores;
  v_missoes uuid[];
begin
  select * into j from public.jogadores where id = p_jogador_id for update;
  if not found or not public.eh_guardiao(j.guilda_id) then
    perform public._erro('jogador_nao_encontrado', 'Esse jogador não está mais na guilda.');
  end if;

  select array_agg(missao_id) into v_missoes from (
    select missao_id from public.missoes_jogadores where jogador_id = j.id
    union select missao_id from public.missoes_dia where jogador_id = j.id) m;

  -- O celular em que ele está jogando sai da guilda. O do Guardião continua; só a sessão do jogador acaba.
  delete from public.aparelhos a
   where a.uso = 'jogadores'
     and exists (select 1 from public.sessoes_jogador s where s.aparelho_id = a.id and s.jogador_id = j.id);

  delete from public.jogadores where id = j.id;
  -- As missões que eram só dele. As divididas com outro jogador ficam.
  delete from public.missoes m
   where m.id = any (v_missoes)
     and not exists (select 1 from public.missoes_jogadores x where x.missao_id = m.id)
     and not exists (select 1 from public.missoes_dia x where x.missao_id = m.id);
  perform public._limpar_erros('jogador:' || j.id);
  perform public.pedir_limpeza_das_provas();

  perform public._avisar_guilda(j.guilda_id, 'O jogador ' || j.nome || ' foi excluído',
                                'Os dados foram apagados e não dá para desfazer.', v_uid);
end;
$$;
