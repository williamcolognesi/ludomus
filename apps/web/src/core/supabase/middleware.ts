import { createServerClient } from '@supabase/ssr';
import { type NextRequest, NextResponse } from 'next/server';
import type { Database } from './database.types';
import { lerEnvSupabase } from './env';

/** Renova a sessão do Guardião a cada requisição e diz se há alguém logado. */
export async function atualizarSessao(req: NextRequest): Promise<{ resposta: NextResponse; logado: boolean }> {
  const { url, anonKey } = lerEnvSupabase();
  let resposta = NextResponse.next({ request: req });
  const supabase = createServerClient<Database>(url, anonKey, {
    cookies: {
      getAll: () => req.cookies.getAll(),
      setAll: (lista) => {
        for (const { name, value } of lista) req.cookies.set(name, value);
        resposta = NextResponse.next({ request: req });
        for (const { name, value, options } of lista) resposta.cookies.set(name, value, options);
      },
    },
  });
  const { data } = await supabase.auth.getUser();
  return { resposta, logado: data.user !== null };
}
