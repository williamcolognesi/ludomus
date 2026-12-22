// US-B07 · Novo passe para o jogador que já está jogando, sem pedir figuras/PIN.
//
// Entrada: { "token": "<token do aparelho>", "sessao_id": "<uuid>" }
// Saída ok: { "access_token", "expires_at", "sessao_id", "jogador_id" }
// Saídas de erro: sessao_encerrada (401: passou 1 hora, saiu ou outro jogador entrou),
//   aparelho_invalido (401). Nos dois casos o app volta para "Quem vai jogar?".
import { clienteAdmin, erro, erroDoBanco, json, lerCorpo, soPost, texto, UUID } from '../_shared/comum.ts';
import { assinarPasse } from '../_shared/passe.ts';

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const corpo = await lerCorpo(req);
  const token = texto(corpo.token);
  const sessaoId = texto(corpo.sessao_id);
  if (!token) return erro('aparelho_invalido', 'Este celular não está conectado a uma guilda.', 401);
  if (!sessaoId || !UUID.test(sessaoId)) {
    return erro('sessao_encerrada', 'Entre de novo com suas figuras ou seu PIN.', 401);
  }

  const { data, error } = await clienteAdmin().rpc('renovar_sessao_jogador', {
    p_token: token,
    p_sessao_id: sessaoId,
  });
  if (error) return erroDoBanco(error);

  try {
    const passe = await assinarPasse(sessaoId, data[0].expira_em);
    return json({ ...passe, sessao_id: sessaoId, jogador_id: data[0].jogador_id });
  } catch (e) {
    console.error(e);
    return erro('erro_interno', 'Não conseguimos abrir o jogo agora. Tente de novo.', 500);
  }
});
