// Passe do jogador: um JWT assinado por nós, sem conta no Auth.
// LUDOMUS_CHAVE_PASSE é uma chave privada em JWK. Em produção, a ES256 importada no painel
// (JWT Signing Keys); no local, a chave padrão do Supabase CLI (functions/.env.example).
import { importJWK, type JWK, SignJWT } from 'npm:jose@5';

/** Assina o passe com a mesma validade da sessão no banco. Sem sub: auth.uid() fica nulo. */
export async function assinarPasse(sessaoId: string, expiraEm: string) {
  const texto = Deno.env.get('LUDOMUS_CHAVE_PASSE');
  if (!texto) throw new Error('LUDOMUS_CHAVE_PASSE não configurada');
  const jwk = JSON.parse(texto) as JWK;
  if (!jwk.alg) throw new Error('LUDOMUS_CHAVE_PASSE sem alg');
  // O CLI gera key_ops [sign, verify], e o Deno recusa verify em chave privada.
  delete jwk.key_ops;

  const expira = Math.floor(new Date(expiraEm).getTime() / 1000);
  const passe = await new SignJWT({ role: 'authenticated', sessao_id: sessaoId })
    .setProtectedHeader({ alg: jwk.alg, typ: 'JWT', ...(jwk.kid ? { kid: jwk.kid } : {}) })
    .setIssuedAt()
    .setExpirationTime(expira)
    .sign(await importJWK(jwk, jwk.alg));
  return { access_token: passe, expires_at: expira };
}
