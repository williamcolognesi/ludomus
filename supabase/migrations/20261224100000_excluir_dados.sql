-- US-B09 · Excluir dados e sair da guilda (telas: US-W09)
--
-- excluir_jogador(jogador)            apaga tudo do jogador na hora e avisa os outros Guardiões
-- sair_da_guilda(guilda)              o próprio Guardião sai; o último não sai
-- remover_guardiao(guilda, usuario)   um Guardião tira outro
-- excluir_guilda(guilda)              só o único Guardião da guilda
-- excluir_minha_conta(senha)          sai de todas as guildas e apaga a conta
--
-- Excluir jogador e tirar Guardião deixam de ser DELETE direto: sem a função não haveria aviso nem limpeza.
--
-- O que fica quando um Guardião sai: os jogadores, as missões, o histórico e o celular dos jogadores, mesmo o que
-- foi ele quem conectou (nada é tirado do jogador). Saem os celulares dele, os códigos de conexão por usar, os convites
-- que mandou e ninguém aceitou e, se não sobrar outra guilda, o PIN (que é da conta, não da guilda).
--
-- "Ex-Guardião": quem saiu não aparece mais em guardiao_para_o_jogador nem na leitura de guardioes, e quem excluiu a
-- conta vira nulo nas colunas *_por. Os textos já gravados nas novidades trocam o nome por "O Guardião".
--
-- Erros: sem_permissao, jogador_nao_encontrado, guardiao_nao_encontrado, ultimo_guardiao, tem_outros_guardioes.

alter table public.alertas add column autor_id uuid references auth.users (id) on delete set null;
comment on column public.alertas.autor_id is 'Guardião que fez a ação (avisos da guilda). Nulo se excluiu a conta.';

revoke delete on public.jogadores, public.guardioes_guildas from authenticated;
drop policy jogadores_delete on public.jogadores;
drop policy guardioes_guildas_delete on public.guardioes_guildas;

-- ---------------------------------------------------------------------------
-- Avisos da guilda
-- ---------------------------------------------------------------------------
-- Aviso em "Para saber" para os outros. Quem fez a ação já nasce com ele lido.
create function public._avisar_guilda(p_guilda_id uuid, p_titulo text, p_texto text, p_autor uuid, p_referencia uuid default null)
returns void
language sql
security definer
set search_path = ''
as $$
  with a as (
    insert into public.alertas (guilda_id, categoria, titulo, texto, autor_id, referencia_id)
    values (p_guilda_id, 'guilda', p_titulo, p_texto, p_autor, p_referencia)
    returning id
  )
  insert into public.alertas_lidos (alerta_id, usuario_id)
  select a.id, p_autor from a where p_autor is not null;
$$;

-- O aviso leva o nome de quem saiu. Depois que some da tela (7 dias, mais 7 em Anteriores), sai também do banco.
create function public.limpar_avisos_da_guilda()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total int;
begin
  delete from public.alertas where categoria = 'guilda' and criado_em < now() - interval '14 days';
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
select cron.schedule('limpar-avisos-da-guilda', '0 10 * * *', 'select public.limpar_avisos_da_guilda()');

-- ---------------------------------------------------------------------------
-- Excluir jogador
-- ---------------------------------------------------------------------------
create function public.excluir_jogador(p_jogador_id uuid)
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
  update public.aparelhos a set desconectado_em = now()
   where a.uso = 'jogadores' and a.desconectado_em is null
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

-- ---------------------------------------------------------------------------
-- Sair e remover
-- ---------------------------------------------------------------------------
-- Tira o vínculo e o que era da pessoa naquela guilda. Trava a guilda: dois saindo juntos não a deixam sem ninguém.
create function public._tirar_guardiao(p_guilda_id uuid, p_usuario_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nome text;
begin
  perform 1 from public.guildas where id = p_guilda_id for update;
  if not exists (select 1 from public.guardioes_guildas where guilda_id = p_guilda_id and usuario_id = p_usuario_id) then
    perform public._erro('guardiao_nao_encontrado', 'Essa pessoa não está mais na guilda.');
  end if;
  if not exists (select 1 from public.guardioes_guildas where guilda_id = p_guilda_id and usuario_id <> p_usuario_id) then
    perform public._erro('ultimo_guardiao', 'A guilda não pode ficar sem Guardião: convide alguém ou exclua a guilda.');
  end if;

  v_nome := public.guardiao_para_o_jogador(p_guilda_id, p_usuario_id);
  update public.novidades set texto = 'O Guardião' || substr(texto, length(v_nome) + 1)
   where guilda_id = p_guilda_id and starts_with(texto, v_nome || ' ');

  delete from public.guardioes_guildas where guilda_id = p_guilda_id and usuario_id = p_usuario_id;
  delete from public.aparelhos
   where guilda_id = p_guilda_id and conectado_por = p_usuario_id and uso <> 'jogadores';
  delete from public.codigos_conexao where guilda_id = p_guilda_id and criado_por = p_usuario_id and usado_em is null;
  delete from public.convites where guilda_id = p_guilda_id and convidado_por = p_usuario_id and status <> 'aceito';
  delete from public.alertas_lidos l using public.alertas a
   where a.id = l.alerta_id and a.guilda_id = p_guilda_id and l.usuario_id = p_usuario_id;
  if not exists (select 1 from public.guardioes_guildas where usuario_id = p_usuario_id) then
    delete from public.pins_guardiao where usuario_id = p_usuario_id;
    perform public._limpar_erros('guardiao:' || p_usuario_id);
  end if;
end;
$$;

create function public.sair_da_guilda(p_guilda_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  perform public._tirar_guardiao(p_guilda_id, v_uid);
  perform public._avisar_guilda(p_guilda_id, g.nome || ' saiu da guilda', null, null, v_uid)
     from public.guardioes g where g.id = v_uid;
end;
$$;

create function public.remover_guardiao(p_guilda_id uuid, p_usuario_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := public._exigir_guardiao_logado();
begin
  -- Trava antes de conferir: dois Guardiões não se removem ao mesmo tempo.
  perform 1 from public.guildas where id = p_guilda_id for update;
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if p_usuario_id = v_uid then
    perform public.sair_da_guilda(p_guilda_id);
    return;
  end if;
  perform public._tirar_guardiao(p_guilda_id, p_usuario_id);
  perform public._avisar_guilda(p_guilda_id, g.nome || ' não está mais na guilda', null, v_uid, p_usuario_id)
     from public.guardioes g where g.id = p_usuario_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Excluir a guilda
-- ---------------------------------------------------------------------------
create function public.excluir_guilda(p_guilda_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public._exigir_guardiao_logado();
  perform 1 from public.guildas where id = p_guilda_id for update;
  if p_guilda_id is null or not public.eh_guardiao(p_guilda_id) then
    perform public._erro('sem_permissao', 'Você não é Guardião desta guilda.');
  end if;
  if (select count(*) from public.guardioes_guildas where guilda_id = p_guilda_id) > 1 then
    perform public._erro('tem_outros_guardioes', 'Outros Guardiões cuidam desta guilda. Você pode sair dela.');
  end if;
  delete from public.tentativas_acesso t using public.jogadores j
   where j.guilda_id = p_guilda_id and t.chave = 'jogador:' || j.id;
  delete from public.guildas where id = p_guilda_id;
  perform public.pedir_limpeza_das_provas();
end;
$$;

-- ---------------------------------------------------------------------------
-- Excluir a conta
-- ---------------------------------------------------------------------------
-- status: ok | senha_errada | bloqueado | entrar_de_novo
-- 5 senhas erradas seguidas bloqueiam por 1 minuto. Conta só do Google não tem senha: vale ter entrado há 10 minutos.
-- Quem é o único Guardião de alguma guilda recebe o erro ultimo_guardiao, com o nome dela, e nada é apagado.
create function public.excluir_minha_conta(p_senha text default null)
returns table (status text, bloqueado_ate timestamptz, tentativas_restantes int)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid    uuid := public._exigir_guardiao_logado();
  v_chave  text := 'excluir:' || v_uid;
  v_bloq   timestamptz := public._bloqueado_ate(v_chave);
  v_hash   text;
  v_email  text;
  v_guilda uuid;
  v_unico  text;
  e        record;
begin
  if v_bloq is not null then
    return query select 'bloqueado', v_bloq, 0;
    return;
  end if;
  select nullif(u.encrypted_password, ''), lower(u.email) into v_hash, v_email from auth.users u where u.id = v_uid;

  if v_hash is null then
    if not exists (select 1 from auth.sessions s
                    where s.id::text = auth.jwt() ->> 'session_id' and s.user_id = v_uid
                      and s.created_at > now() - interval '10 minutes') then
      return query select 'entrar_de_novo', null::timestamptz, null::int;
      return;
    end if;
  elsif v_hash is distinct from extensions.crypt(coalesce(p_senha, ''), v_hash) then
    select * into e from public._registrar_erro(v_chave, 5);
    return query select case when e.bloqueado_ate is null then 'senha_errada' else 'bloqueado' end,
                        e.bloqueado_ate, e.restantes;
    return;
  end if;

  -- Sempre na mesma ordem, para duas exclusões ao mesmo tempo não travarem uma à outra.
  perform 1 from public.guildas g
   where g.id in (select gg.guilda_id from public.guardioes_guildas gg where gg.usuario_id = v_uid)
   order by g.id for update;
  select string_agg(g.nome, ', ' order by g.nome) into v_unico
    from public.guildas g join public.guardioes_guildas gg on gg.guilda_id = g.id
   where gg.usuario_id = v_uid
     and not exists (select 1 from public.guardioes_guildas o where o.guilda_id = g.id and o.usuario_id <> v_uid);
  if v_unico is not null then
    perform public._erro('ultimo_guardiao',
      'Você é o único Guardião de: ' || v_unico || '. Convide alguém ou exclua a guilda antes.');
  end if;

  for v_guilda in select gg.guilda_id from public.guardioes_guildas gg where gg.usuario_id = v_uid order by 1 loop
    perform public._tirar_guardiao(v_guilda, v_uid);
    -- Sem o nome: ele está sendo apagado.
    perform public._avisar_guilda(v_guilda, 'Um Guardião excluiu a conta', null, null);
  end loop;

  -- O nome e o e-mail que sobram fora da conta: avisos de saída, celulares antigos e convites.
  delete from public.alertas where categoria = 'guilda' and referencia_id = v_uid;
  delete from public.aparelhos where conectado_por = v_uid and uso <> 'jogadores';
  delete from public.codigos_conexao where criado_por = v_uid and usado_em is null;
  delete from public.convites c where c.email = v_email or (c.convidado_por = v_uid and c.status <> 'aceito');
  delete from public.tentativas_acesso where chave in (v_chave, 'guardiao:' || v_uid);
  -- Leva junto o perfil, o PIN, as sessões e os alertas lidos.
  delete from auth.users where id = v_uid;

  return query select 'ok', null::timestamptz, null::int;
end;
$$;

revoke execute on function public._avisar_guilda(uuid, text, text, uuid, uuid), public.limpar_avisos_da_guilda(),
  public._tirar_guardiao(uuid, uuid) from public, anon, authenticated;
grant execute on function public.limpar_avisos_da_guilda() to service_role;
revoke execute on function public.excluir_jogador(uuid), public.sair_da_guilda(uuid), public.remover_guardiao(uuid, uuid),
  public.excluir_guilda(uuid), public.excluir_minha_conta(text) from public, anon;
grant execute on function public.excluir_jogador(uuid), public.sair_da_guilda(uuid), public.remover_guardiao(uuid, uuid),
  public.excluir_guilda(uuid), public.excluir_minha_conta(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Alertas: igual à anterior, mais "autor" nos avisos da guilda
-- ---------------------------------------------------------------------------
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
               'titulo', case when x.categoria <> 'missao' then x.titulo
                              when e.total = 1 then '1 missão esperando você'
                              else e.total || ' missões esperando você' end,
               'texto', case when x.categoria = 'missao' then e.por_jogador else x.texto end,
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
       where x.grupo is not null
    )
    select jsonb_build_object(
      'precisa',    coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'precisa'), '[]'::jsonb),
      'saber',      coalesce(jsonb_agg(j order by criado_em desc, id) filter (where grupo = 'saber'), '[]'::jsonb),
      'anteriores', coalesce(jsonb_agg(j order by quando desc, id) filter (where grupo = 'anteriores'), '[]'::jsonb))
    from y);
end;
$$;
