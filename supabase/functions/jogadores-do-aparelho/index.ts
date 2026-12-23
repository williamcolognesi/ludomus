// US-B07 / US-E02 · "Quem vai jogar?": jogadores da guilda do aparelho.
// Entrada: { "token": "..." }
// Saída:   { "jogadores": [{ "id", "nome", "versao", "estilo_heroi", "modo_entrada", "tem_segredo", "preferencias" }] }
import { clienteAdmin, erro, erroDoBanco, json, lerCorpo, soPost, texto } from '../_shared/comum.ts';

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const token = texto((await lerCorpo(req)).token);
  if (!token) return erro('aparelho_invalido', 'Este celular não está conectado a uma guilda.', 401);

  const { data, error } = await clienteAdmin().rpc('jogadores_do_aparelho', { p_token: token });
  if (error) return erroDoBanco(error);
  return json({ jogadores: data });
});
