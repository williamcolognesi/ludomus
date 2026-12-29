'use server';

import { revalidatePath } from 'next/cache';
import { repositorioValidar } from '../data/repositorio-servidor';
import { aprovar, aprovarLote, mensagemDoErro } from '../domain/validar';

// Revalida o painel inteiro da guilda: a fila e o contador "Validar" do menu.
const atualizarPainel = () => revalidatePath('/g/[guildaId]', 'layout');

async function tentar(acao: () => Promise<void>): Promise<string | null> {
  try {
    await acao();
    return null;
  } catch (e) {
    return mensagemDoErro(e);
  } finally {
    atualizarPainel();
  }
}

export async function aprovarAction(id: string, recado: string | null): Promise<string | null> {
  const erro = await aprovar(await repositorioValidar(), id, recado);
  atualizarPainel();
  return erro;
}

export async function aprovarLoteAction(ids: string[]): Promise<{ id: string; erro: string }[]> {
  const erros = await aprovarLote(await repositorioValidar(), ids);
  atualizarPainel();
  return erros;
}

export async function devolverAction(id: string, recado: string): Promise<string | null> {
  const repo = await repositorioValidar();
  return tentar(() => repo.devolver(id, recado));
}

export async function elogiarAction(id: string, recado: string): Promise<string | null> {
  const repo = await repositorioValidar();
  return tentar(() => repo.elogiar(id, recado));
}
