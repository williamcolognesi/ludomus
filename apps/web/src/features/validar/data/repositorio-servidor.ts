import 'server-only';
import { criarClienteServidor } from '@/core/supabase/server';
import { RepositorioValidarSupabase } from './repositorio-supabase';

export async function repositorioValidar() {
  return new RepositorioValidarSupabase(await criarClienteServidor());
}
