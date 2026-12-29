import type { SupabaseClient } from '@supabase/supabase-js';
import { expect, test, vi } from 'vitest';
import type { Database } from '@/core/supabase/database.types';
import { RepositorioAutenticacaoSupabase } from './repositorio-supabase';

test('Sair encerra só a sessão deste navegador, não todos os aparelhos', async () => {
  const signOut = vi.fn(async () => ({ error: null }));
  const supabase = { auth: { signOut } } as unknown as SupabaseClient<Database>;
  await new RepositorioAutenticacaoSupabase(supabase).sair();
  expect(signOut).toHaveBeenCalledWith({ scope: 'local' });
});
