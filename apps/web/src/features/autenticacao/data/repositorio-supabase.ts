import type { SupabaseClient } from '@supabase/supabase-js';
import type { Database } from '@/core/supabase/database.types';
import type { RepositorioAutenticacao } from '../domain/repositorio';

export class RepositorioAutenticacaoSupabase implements RepositorioAutenticacao {
  constructor(private readonly supabase: SupabaseClient<Database>) {}

  async entrarComSenha(email: string, senha: string) {
    const { error } = await this.supabase.auth.signInWithPassword({ email, password: senha });
    if (!error) return 'ok' as const;
    if (error.code === 'invalid_credentials') return 'credenciais_invalidas' as const;
    throw error;
  }

  async registrarEntrada(token: string | null, nomeAparelho: string) {
    const { data, error } = await this.supabase.rpc('registrar_entrada', {
      p_token: token ?? undefined,
      p_nome: nomeAparelho,
    });
    if (error) throw error;
    const linha = data?.[0];
    if (!linha) throw new Error('registrar_entrada não devolveu token');
    return linha.token;
  }

  async sair() {
    // 'local': sai só deste navegador. "Sair de todos os aparelhos" é outra ação, em Minha conta.
    await this.supabase.auth.signOut({ scope: 'local' });
  }
}
