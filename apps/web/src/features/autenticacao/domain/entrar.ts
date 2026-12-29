import { nomeDoAparelho } from './nome-do-aparelho';
import type { RepositorioAutenticacao } from './repositorio';

export type ResultadoEntrar =
  | { ok: true; tokenAparelho: string | null }
  | { ok: false; erro: string; campo?: 'email' | 'senha' };

export async function entrar(
  repo: RepositorioAutenticacao,
  dados: { email: string; senha: string; tokenAparelho: string | null; userAgent: string },
): Promise<ResultadoEntrar> {
  const email = dados.email.trim();
  if (!email) return { ok: false, erro: 'Preencha o e-mail.', campo: 'email' };
  if (!dados.senha) return { ok: false, erro: 'Preencha a senha.', campo: 'senha' };

  let login: Awaited<ReturnType<RepositorioAutenticacao['entrarComSenha']>>;
  try {
    login = await repo.entrarComSenha(email, dados.senha);
  } catch {
    return { ok: false, erro: 'Não foi possível entrar agora. Tente de novo.' };
  }
  if (login === 'credenciais_invalidas') return { ok: false, erro: 'E-mail ou senha incorretos.' };

  try {
    const token = await repo.registrarEntrada(dados.tokenAparelho, nomeDoAparelho(dados.userAgent));
    return { ok: true, tokenAparelho: token };
  } catch {
    // O aviso de aparelho novo sai mesmo assim pela rotina do Cron (entrada não conferida em 5 minutos).
    return { ok: true, tokenAparelho: dados.tokenAparelho };
  }
}
