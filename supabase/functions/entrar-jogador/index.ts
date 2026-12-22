// US-B07 · Jogador entra com figuras (até 10) ou PIN de 4 números (11+), sem e-mail e sem conta.
//
// Entrada: { "token": "<token do aparelho>", "jogador_id": "<uuid>", "segredo": "gato,sol,bola" | "1234" }
// Saída ok: { "access_token", "expires_at", "sessao_id", "jogador_id" }
//   O app usa o access_token no accessToken do cliente Supabase do jogador e, com o app aberto,
//   chama renovar-jogador antes de expires_at (1 hora). O RLS acha o jogador por meu_jogador_id().
// Saídas de erro: segredo_errado (401, com tentativas_restantes), bloqueado (429, com
//   bloqueado_ate), sem_segredo (409), aparelho_invalido (401), jogador_nao_encontrado (400).
import { clienteAdmin, erro, erroDoBanco, json, lerCorpo, soPost, texto, UUID } from '../_shared/comum.ts';
import { assinarPasse } from '../_shared/passe.ts';

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const corpo = await lerCorpo(req);
  const token = texto(corpo.token);
  const jogadorId = texto(corpo.jogador_id);
  const segredo = typeof corpo.segredo === 'string' ? corpo.segredo : '';
  if (!token) return erro('aparelho_invalido', 'Este celular não está conectado a uma guilda.', 401);
  if (!jogadorId || !UUID.test(jogadorId)) return erro('jogador_nao_encontrado', 'Escolha quem vai jogar.');

  // O banco confere o segredo, conta tentativas e abre a sessão.
  const { data, error } = await clienteAdmin().rpc('entrar_jogador', {
    p_token: token,
    p_jogador_id: jogadorId,
    p_segredo: segredo,
  });
  if (error) return erroDoBanco(error);
  const r = data[0] as {
    status: string;
    sessao_id: string;
    expira_em: string;
    bloqueado_ate: string | null;
    tentativas_restantes: number | null;
  };

  switch (r.status) {
    case 'ok':
      break;
    case 'bloqueado':
      return erro('bloqueado', 'Muitas tentativas. Espere um minuto e tente de novo.', 429, {
        bloqueado_ate: r.bloqueado_ate,
      });
    case 'sem_segredo':
      return erro('sem_segredo', 'Peça ao Guardião para escolher suas figuras ou seu PIN.', 409);
    default:
      return erro('segredo_errado', 'Não é esse. Tente de novo.', 401, {
        tentativas_restantes: r.tentativas_restantes,
      });
  }

  try {
    const passe = await assinarPasse(r.sessao_id, r.expira_em);
    return json({ ...passe, sessao_id: r.sessao_id, jogador_id: jogadorId });
  } catch (e) {
    console.error(e);
    return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
  }
});
