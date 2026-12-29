'use server';

import { cookies, headers } from 'next/headers';
import { redirect } from 'next/navigation';
import { criarClienteServidor } from '@/core/supabase/server';
import { RepositorioAutenticacaoSupabase } from '../data/repositorio-supabase';
import { entrar } from '../domain/entrar';
import type { EstadoEntrar } from './FormularioEntrar';

const COOKIE_APARELHO = 'ludomus_aparelho';
const QUATROCENTOS_DIAS = 400 * 24 * 60 * 60;

export async function entrarAction(_: EstadoEntrar, dados: FormData): Promise<EstadoEntrar> {
  const loja = await cookies();
  const repo = new RepositorioAutenticacaoSupabase(await criarClienteServidor());
  const email = String(dados.get('email') ?? '');
  const resultado = await entrar(repo, {
    email,
    senha: String(dados.get('senha') ?? ''),
    tokenAparelho: loja.get(COOKIE_APARELHO)?.value ?? null,
    userAgent: (await headers()).get('user-agent') ?? '',
  });
  if (!resultado.ok) return { erro: resultado.erro, campo: resultado.campo, email };

  if (resultado.tokenAparelho) {
    loja.set(COOKIE_APARELHO, resultado.tokenAparelho, {
      httpOnly: true,
      sameSite: 'lax',
      secure: process.env.NODE_ENV === 'production',
      path: '/',
      maxAge: QUATROCENTOS_DIAS,
    });
  }
  redirect('/');
}

export async function sairAction(): Promise<void> {
  await new RepositorioAutenticacaoSupabase(await criarClienteServidor()).sair();
  redirect('/entrar');
}
