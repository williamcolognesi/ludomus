import { type NextRequest, NextResponse } from 'next/server';
import { destinoDaRota } from '@/core/rotas/destino';
import { atualizarSessao } from '@/core/supabase/middleware';

export async function middleware(req: NextRequest) {
  req.headers.set('x-caminho', req.nextUrl.pathname);
  const { resposta, logado } = await atualizarSessao(req);
  const destino = destinoDaRota({ logado, caminho: req.nextUrl.pathname });
  if (!destino) return resposta;

  const redirecionar = NextResponse.redirect(new URL(destino, req.url));
  for (const cookie of resposta.cookies.getAll()) redirecionar.cookies.set(cookie);
  return redirecionar;
}

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon.ico|.*\\.[a-zA-Z0-9]+$).*)'],
};
