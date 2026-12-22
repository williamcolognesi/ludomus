// Utilidades das Edge Functions do Ludomus.
import { createClient, type SupabaseClient } from 'jsr:@supabase/supabase-js@2';

/** Cliente com a chave de serviço. Só existe aqui no servidor, nunca no app. */
export function clienteAdmin(): SupabaseClient {
  return createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
}

export const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

export function json(corpo: unknown, status = 200): Response {
  return new Response(JSON.stringify(corpo), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
}

/** Erro devolvido ao app: `erro` é a chave estável, `mensagem` é o texto para a pessoa. */
export function erro(chave: string, mensagem: string, status = 400, extra: Record<string, unknown> = {}): Response {
  return json({ erro: chave, mensagem, ...extra }, status);
}

/** Erros que mandam o app de volta para a entrada (HTTP 401). */
const PRECISA_ENTRAR = new Set(['aparelho_invalido', 'sessao_encerrada']);

/** Erros das funções do banco: P0001 traz a chave na mensagem e o texto no hint. */
export function erroDoBanco(e: { message: string; hint?: string | null; code?: string }): Response {
  if (e.code === 'P0001') return erro(e.message, e.hint ?? 'Não deu certo.', PRECISA_ENTRAR.has(e.message) ? 401 : 400);
  console.error(e);
  return erro('erro_interno', 'Algo deu errado. Tente de novo daqui a pouco.', 500);
}

export async function lerCorpo(req: Request): Promise<Record<string, unknown>> {
  try {
    const corpo = await req.json();
    return corpo && typeof corpo === 'object' ? corpo as Record<string, unknown> : {};
  } catch {
    return {};
  }
}

/** Trata OPTIONS e só aceita POST. Devolve uma resposta pronta, ou null para seguir. */
export function soPost(req: Request): Response | null {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return erro('metodo_invalido', 'Use POST.', 405);
  return null;
}

export const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

export const texto = (v: unknown): string | null => (typeof v === 'string' && v.trim() !== '' ? v : null);
