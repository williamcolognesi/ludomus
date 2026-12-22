// US-B07 · Troca o código do QR (ou os 6 caracteres) por um token do aparelho.
// Entrada: { "codigo": "ABC234", "nome": "Celular da Lia" }
// Saída:   { "aparelho_id", "token", "guilda": { "id", "nome" } }
// O app guarda o token no armazenamento seguro do celular (flutter_secure_storage).
import { clienteAdmin, erro, erroDoBanco, json, lerCorpo, soPost, texto } from '../_shared/comum.ts';

Deno.serve(async (req) => {
  const pronta = soPost(req);
  if (pronta) return pronta;

  const corpo = await lerCorpo(req);
  const codigo = texto(corpo.codigo);
  if (!codigo) return erro('codigo_invalido', 'Digite o código que aparece no painel.');

  const { data, error } = await clienteAdmin().rpc('conectar_aparelho', {
    p_codigo: codigo,
    p_nome: texto(corpo.nome) ?? 'Celular',
  });
  if (error) return erroDoBanco(error);

  const r = data[0];
  return json({ aparelho_id: r.aparelho_id, token: r.token, guilda: { id: r.guilda_id, nome: r.guilda_nome } });
});
