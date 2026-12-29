import 'server-only';
import { createServerClient } from '@supabase/ssr';
import { cookies } from 'next/headers';
import type { Database } from './database.types';
import { lerEnvSupabase } from './env';

/** Cliente Supabase para Server Components, Server Actions e Route Handlers (sessão do Guardião em cookie). */
export async function criarClienteServidor() {
  const { url, anonKey } = lerEnvSupabase();
  const loja = await cookies();
  return createServerClient<Database>(url, anonKey, {
    cookies: {
      getAll: () => loja.getAll(),
      setAll: (lista) => {
        try {
          for (const { name, value, options } of lista) loja.set(name, value, options);
        } catch {
          // Server Component não grava cookie; o middleware renova a sessão.
        }
      },
    },
  });
}
