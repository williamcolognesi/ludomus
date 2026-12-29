import 'server-only';
import { criarClienteServidor } from '@/core/supabase/server';
import { RepositorioGuildaSupabase } from './repositorio-supabase';

export async function repositorioGuilda() {
  return new RepositorioGuildaSupabase(await criarClienteServidor());
}
