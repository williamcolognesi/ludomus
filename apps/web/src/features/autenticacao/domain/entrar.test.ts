import { describe, expect, test } from 'vitest';
import { entrar } from './entrar';
import type { RepositorioAutenticacao } from './repositorio';

const UA_CHROME_WIN = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

class RepositorioFalso implements RepositorioAutenticacao {
  chamadas: string[] = [];
  registros: { token: string | null; nome: string }[] = [];
  constructor(
    private resultadoLogin: 'ok' | 'credenciais_invalidas' | Error = 'ok',
    private registrar: (token: string | null) => Promise<string> = async () => 'token-novo',
  ) {}
  async entrarComSenha(email: string, senha: string) {
    this.chamadas.push(`entrar:${email}:${senha}`);
    if (this.resultadoLogin instanceof Error) throw this.resultadoLogin;
    return this.resultadoLogin;
  }
  async registrarEntrada(token: string | null, nome: string) {
    this.registros.push({ token, nome });
    return this.registrar(token);
  }
  async sair() {
    this.chamadas.push('sair');
  }
}

const dados = { email: 'ana@souza.example', senha: 'ludomus-dev', tokenAparelho: null, userAgent: UA_CHROME_WIN };

describe('entrar', () => {
  test('e-mail vazio não chama o banco', async () => {
    const repo = new RepositorioFalso();
    expect(await entrar(repo, { ...dados, email: '   ' })).toEqual({ ok: false, erro: 'Preencha o e-mail.', campo: 'email' });
    expect(repo.chamadas).toEqual([]);
  });

  test('senha vazia não chama o banco', async () => {
    const repo = new RepositorioFalso();
    expect(await entrar(repo, { ...dados, senha: '' })).toEqual({ ok: false, erro: 'Preencha a senha.', campo: 'senha' });
    expect(repo.chamadas).toEqual([]);
  });

  test('credenciais inválidas mostram o erro e não registram o aparelho', async () => {
    const repo = new RepositorioFalso('credenciais_invalidas');
    expect(await entrar(repo, dados)).toEqual({ ok: false, erro: 'E-mail ou senha incorretos.' });
    expect(repo.registros).toEqual([]);
  });

  test('sucesso registra a entrada com o nome do aparelho e devolve o token', async () => {
    const repo = new RepositorioFalso();
    expect(await entrar(repo, { ...dados, email: '  ana@souza.example ' })).toEqual({ ok: true, tokenAparelho: 'token-novo' });
    expect(repo.chamadas).toEqual(['entrar:ana@souza.example:ludomus-dev']);
    expect(repo.registros).toEqual([{ token: null, nome: 'Chrome no Windows' }]);
  });

  test('token antigo é trocado pelo que o banco devolve', async () => {
    const repo = new RepositorioFalso('ok', async () => 'token-trocado');
    expect(await entrar(repo, { ...dados, tokenAparelho: 'token-velho' })).toEqual({ ok: true, tokenAparelho: 'token-trocado' });
    expect(repo.registros[0].token).toBe('token-velho');
  });

  test('falha ao registrar o aparelho não impede a entrada', async () => {
    const repo = new RepositorioFalso('ok', async () => {
      throw new Error('sessao_encerrada');
    });
    expect(await entrar(repo, { ...dados, tokenAparelho: 'token-velho' })).toEqual({ ok: true, tokenAparelho: 'token-velho' });
  });

  test('erro inesperado no login vira mensagem no formulário', async () => {
    const repo = new RepositorioFalso(new Error('over_request_rate_limit'));
    expect(await entrar(repo, dados)).toEqual({ ok: false, erro: 'Não foi possível entrar agora. Tente de novo.' });
    expect(repo.registros).toEqual([]);
  });
});
