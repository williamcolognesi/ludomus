import { createBrowserClient } from '@supabase/ssr';
import type { Database } from './database.types';
import { lerEnvSupabase } from './env';

/** Cliente Supabase para componentes do navegador. */
export function criarClienteNavegador() {
  const { url, anonKey } = lerEnvSupabase();
  return createBrowserClient<Database>(url, anonKey);
}
