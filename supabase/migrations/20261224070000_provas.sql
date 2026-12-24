-- US-B06 · Fotos e áudios de prova
--
-- Caminho no bucket privado 'provas':  <guilda>/<ocorrência>/<32 letras e números>.jpg ou .m4a
--
-- 1. O app envia o arquivo com o passe do jogador. A política só aceita a prova de uma missão dele, ainda por fazer.
-- 2. concluir_missao(..., p_prova) confere o arquivo e guarda o caminho na ocorrência.
-- 3. Só os Guardiões da guilda abrem, por link assinado de poucos minutos, enquanto a missão espera resposta.
-- 4. Aprovar, devolver ou excluir o jogador tira o caminho e chama a Edge Function limpar-provas na hora.
--    Ela apaga pela API do Storage o que provas_para_apagar() devolve. Todo dia às 7h de Brasília roda de novo:
--    vencidas (7 dias), o que falhou e envios abandonados. Rodar de novo não duplica nada.
--
-- Nenhum registro diz "apagar": o que não está em uso sai. Assim nada fica esquecido no Storage.
--
-- Configuração, uma vez por projeto: o segredo 'ludomus_url_funcoes' no Vault, com o endereço do projeto.
-- Sem ele nada quebra, só não há limpeza. A chave da rotina nasce aqui, aleatória, e nunca sai do banco.
--
-- Erros novos em concluir_missao: prova_obrigatoria, prova_nao_encontrada.

create extension if not exists pg_net with schema extensions;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('provas', 'provas', false, 5242880, '{image/jpeg,audio/mp4}')
on conflict (id) do update
  set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

alter table public.missoes_dia
  add column prova_caminho    text,
  add column prova_enviada_em timestamptz;
create unique index missoes_dia_prova_idx on public.missoes_dia (prova_caminho) where prova_caminho is not null;
comment on column public.missoes_dia.prova_caminho is 'Arquivo no bucket provas. Nulo depois de aprovar ou devolver.';
comment on column public.missoes_dia.prova_enviada_em is 'Quando a foto ou o áudio chegou. Vale 7 dias.';

-- ---------------------------------------------------------------------------
-- Quem envia e quem vê
-- ---------------------------------------------------------------------------
create function public._prova_em_uso(o public.missoes_dia)
returns boolean
language sql
stable
set search_path = ''
as $$
  select o.status = 'aguardando' and o.prova_caminho is not null and o.prova_enviada_em > now() - interval '7 days';
$$;

-- Para o Validar: "A prova expirou". A missão continua esperando e ainda pode ser aprovada ou devolvida.
create function public.prova_expirou(o public.missoes_dia)
returns boolean
language sql
stable
set search_path = ''
as $$
  select o.status = 'aguardando' and o.confirmacao in ('foto', 'audio') and not public._prova_em_uso(o);
$$;

create function public._pode_enviar_prova(p_caminho text)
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
             where f.bucket_id = 'provas' and f.name like o.guilda_id || '/' || o.id || '/%') < 10);
$$;

create function public._pode_ver_prova(p_caminho text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.missoes_dia o
     where o.prova_caminho = p_caminho and public._prova_em_uso(o) and public.eh_guardiao(o.guilda_id));
$$;

revoke execute on function public._prova_em_uso(public.missoes_dia), public.prova_expirou(public.missoes_dia),
  public._pode_enviar_prova(text), public._pode_ver_prova(text) from public, anon;
grant execute on function public._prova_em_uso(public.missoes_dia), public.prova_expirou(public.missoes_dia),
  public._pode_enviar_prova(text), public._pode_ver_prova(text) to authenticated, service_role;

-- Sem política de update nem delete: ninguém troca nem apaga pela API; a limpeza usa a chave de serviço.
create policy provas_jogador_envia on storage.objects
  for insert to authenticated
  with check (bucket_id = 'provas' and public._pode_enviar_prova(name));

create policy provas_guardiao_ve on storage.objects
  for select to authenticated
  using (bucket_id = 'provas' and public._pode_ver_prova(name));

-- ---------------------------------------------------------------------------
-- Limpeza
-- ---------------------------------------------------------------------------
create function public.provas_para_apagar(p_limite int default 100)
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
     -- Acabou de chegar e a missão ainda vai ser concluída com ele.
     and not (f.created_at > now() - interval '1 hour' and exists (
       select 1 from public.missoes_dia o
        where o.id::text = split_part(f.name, '/', 2) and o.status in ('pendente', 'devolvida')
          and (o.devolvido_em is null or f.created_at > o.devolvido_em)))
   order by f.created_at, f.name
   limit least(greatest(p_limite, 1), 1000);
$$;

select vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'ludomus_chave_rotinas',
                           'Prova para a Edge Function que o chamado veio do banco. Gerada na migration.')
 where not exists (select 1 from vault.secrets where name = 'ludomus_chave_rotinas');

create function public.conferir_chave_rotina(p_chave text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select extensions.digest(s.decrypted_secret, 'sha256') = extensions.digest(p_chave, 'sha256')
                     from vault.decrypted_secrets s where s.name = 'ludomus_chave_rotinas'), false);
$$;

-- Chama a Edge Function depois do commit, uma vez por transação. Nunca atrapalha quem aprovou.
create function public.pedir_limpeza_das_provas()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_transacao text := pg_current_xact_id()::text;
  v_url       text;
  v_chave     text;
begin
  if current_setting('ludomus.limpeza_pedida', true) = v_transacao then
    return;
  end if;
  perform set_config('ludomus.limpeza_pedida', v_transacao, true);

  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'ludomus_url_funcoes';
  select decrypted_secret into v_chave from vault.decrypted_secrets where name = 'ludomus_chave_rotinas';
  if v_url is null or v_chave is null then
    return;
  end if;
  perform net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/limpar-provas',
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-ludomus-rotina', v_chave),
    timeout_milliseconds := 30000);
exception when others then
  -- A rotina das 7h tenta de novo.
  raise warning 'limpeza das provas não foi pedida: %', sqlerrm;
end;
$$;

create function public._soltar_prova()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    new.prova_caminho := null;
    perform public.pedir_limpeza_das_provas();
    return new;
  end if;
  perform public.pedir_limpeza_das_provas();
  return old;
end;
$$;

create trigger missoes_dia_solta_prova
  before update on public.missoes_dia
  for each row when (old.prova_caminho is not null and new.status <> 'aguardando')
  execute function public._soltar_prova();

create trigger missoes_dia_apaga_prova
  after delete on public.missoes_dia
  for each row when (old.prova_caminho is not null)
  execute function public._soltar_prova();

revoke execute on function public.provas_para_apagar(int), public.conferir_chave_rotina(text),
  public.pedir_limpeza_das_provas(), public._soltar_prova() from public, anon, authenticated;
grant execute on function public.provas_para_apagar(int), public.conferir_chave_rotina(text),
  public.pedir_limpeza_das_provas() to service_role;

-- 10h em UTC é 7h em Brasília. Os lembretes e a agenda entram aqui com a US-B08 e a US-D05.
select cron.schedule('limpar-provas', '0 10 * * *', 'select public.pedir_limpeza_das_provas()');

-- ---------------------------------------------------------------------------
-- Concluir com a prova
-- ---------------------------------------------------------------------------
drop function public.concluir_missao(uuid, text, int);

create function public.concluir_missao(
  p_ocorrencia_id uuid,
  p_frase         text default null,
  p_ha_segundos   int default 0,
  p_prova         text default null
)
returns public.status_ocorrencia
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_jogador uuid := public.meu_jogador_id();
  o         public.missoes_dia;
  v_frase   text := nullif(trim(p_frase), '');
  v_status  public.status_ocorrencia;
  -- Até 30 dias guardada no celular.
  v_feita   timestamptz := now() - make_interval(secs => least(greatest(coalesce(p_ha_segundos, 0), 0), 2592000));
  v_dia     date;
begin
  if v_jogador is null then
    perform public._erro('nao_e_jogador', 'Só o jogador pode marcar a missão como feita.');
  end if;

  select * into o from public.missoes_dia
   where id = p_ocorrencia_id and jogador_id = v_jogador
     for update;
  if not found then
    perform public._erro('ocorrencia_nao_encontrada', 'Essa missão não está no seu dia.');
  end if;

  if exists (select 1 from public.missoes where id = o.missao_id and removida_em is not null) then
    perform public._erro('missao_removida', 'Essa missão saiu do app.');
  end if;

  -- O dia que vale é o que a criança fez, não o que a internet voltou. Refazer é sempre depois da devolução.
  if o.status = 'devolvida' then
    v_feita := greatest(v_feita, o.devolvido_em);
  end if;
  v_dia := (v_feita at time zone 'America/Sao_Paulo')::date;
  if o.data > v_dia then
    perform public._erro('missao_futura', 'Essa missão é de outro dia. Ela aparece quando o dia chegar.');
  end if;
  if o.status not in ('pendente', 'devolvida') then
    perform public._erro('missao_nao_pendente', 'Você já fez essa missão.');
  end if;
  if public._encerrada(o, v_dia) then
    perform public._erro('missao_encerrada', 'O dia dessa missão já passou. Você não perdeu nada!');
  end if;

  if o.confirmacao = 'frase' then
    if v_frase is null then
      perform public._erro('frase_obrigatoria', 'Escreva uma frase contando o que você fez.');
    end if;
    if char_length(v_frase) > 280 then
      perform public._erro('frase_invalida', 'A frase pode ter até 280 letras.');
    end if;
  else
    v_frase := null;
  end if;

  if o.confirmacao in ('foto', 'audio') then
    if p_prova is null then
      perform public._erro('prova_obrigatoria', case o.confirmacao when 'foto' then 'Mande uma foto de como ficou.'
                                                                   else 'Grave um áudio contando como foi.' end);
    end if;
    -- O arquivo desta missão, do tipo certo e recém-enviado (a limpeza apaga os que passam de 1 hora sem uso).
    if not exists (
      select 1 from storage.objects f
       where f.bucket_id = 'provas' and f.name = p_prova
         and f.name like o.guilda_id || '/' || o.id || '/%'
         and f.name like case o.confirmacao when 'foto' then '%.jpg' else '%.m4a' end
         and f.created_at > now() - interval '50 minutes'
         and (o.confirmacao = 'foto' or coalesce((f.metadata ->> 'size')::bigint, 0) <= 2097152)
    ) then
      perform public._erro('prova_nao_encontrada', 'A prova não chegou. Tente enviar de novo.');
    end if;
  end if;

  v_status := case when o.confirmacao = 'na_hora' then 'concluida' else 'aguardando' end;

  update public.missoes_dia
     set status = v_status, feita_em = v_feita, frase = coalesce(v_frase, frase),
         contou_em = coalesce(contou_em, v_dia),
         prova_caminho = case when o.confirmacao in ('foto', 'audio') then p_prova end,
         prova_enviada_em = case when o.confirmacao in ('foto', 'audio') then now() end
   where id = o.id;

  if v_status = 'concluida' then
    perform public._lancar_pontos(o.id, null);
  end if;
  if o.contou_em is null then
    perform public._conferir_estrela(o.jogador_id, v_dia);
    perform public._conferir_chefe(o.jogador_id, public.inicio_semana(v_dia));
  end if;

  return v_status;
end;
$$;

revoke execute on function public.concluir_missao(uuid, text, int, text) from public, anon;
grant execute on function public.concluir_missao(uuid, text, int, text) to authenticated;
