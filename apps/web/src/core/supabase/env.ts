type Env = Record<string, string | undefined>;

// O Next só embute variáveis NEXT_PUBLIC_ no navegador quando são lidas por nome literal.
const envDoProcesso = (): Env => ({
  NEXT_PUBLIC_SUPABASE_URL: process.env.NEXT_PUBLIC_SUPABASE_URL,
  NEXT_PUBLIC_SUPABASE_ANON_KEY: process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
});

function papelDoJwt(chave: string): string | undefined {
  const partes = chave.split('.');
  if (partes.length !== 3) return undefined;
  try {
    const json = atob(partes[1].replace(/-/g, '+').replace(/_/g, '/'));
    return (JSON.parse(json) as { role?: string }).role;
  } catch {
    return undefined;
  }
}

export function lerEnvSupabase(env: Env = envDoProcesso()): { url: string; anonKey: string } {
  const url = env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url) throw new Error('Falta NEXT_PUBLIC_SUPABASE_URL');
  if (!anonKey) throw new Error('Falta NEXT_PUBLIC_SUPABASE_ANON_KEY');
  if (anonKey.startsWith('sb_secret_') || papelDoJwt(anonKey) === 'service_role') {
    throw new Error('Chave de serviço não pode ir para o painel');
  }
  return { url, anonKey };
}
