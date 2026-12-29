export interface RepositorioAutenticacao {
  entrarComSenha(email: string, senha: string): Promise<'ok' | 'credenciais_invalidas'>;
  /** Chama registrar_entrada; devolve o token do aparelho (o mesmo, se o banco o conhece, ou um novo). */
  registrarEntrada(token: string | null, nomeAparelho: string): Promise<string>;
  sair(): Promise<void>;
}
