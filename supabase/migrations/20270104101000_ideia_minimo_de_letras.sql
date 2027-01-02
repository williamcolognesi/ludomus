-- US-J08 · Sugerir missão: o título tem de 3 a 60 letras.
-- Igual à anterior, mais o mínimo. O que já foi enviado continua como está.
create or replace function public.sugerir_missao(p_titulo text, p_habilidade text, p_quando public.quando_sugestao)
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
  if v_titulo is null or char_length(v_titulo) not between 3 and 60 then
    perform public._erro('titulo_invalido', 'Conte a sua ideia com 3 a 60 letras.');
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
