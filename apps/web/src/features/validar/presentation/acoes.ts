'use server';

import { revalidatePath } from 'next/cache';
import { repositorioValidar } from '../data/repositorio-servidor';
import * as loja from '../domain/loja-sugestoes';
import type { ParametrosSugestao } from '../domain/repositorio';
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

async function comAtualizacao(acao: Promise<string | null>): Promise<string | null> {
  const erro = await acao;
  atualizarPainel();
  return erro;
}

export async function entregarAction(id: string): Promise<string | null> {
  return comAtualizacao(loja.entregar(await repositorioValidar(), id));
}

export async function recusarAction(id: string, recado: string): Promise<string | null> {
  return comAtualizacao(loja.recusar(await repositorioValidar(), id, recado));
}

export async function aprovarSugestaoAction(id: string, p: ParametrosSugestao): Promise<string | null> {
  return comAtualizacao(loja.aprovarSugestao(await repositorioValidar(), id, p));
}

export async function paraDepoisAction(id: string, recado: string | null): Promise<string | null> {
  return comAtualizacao(loja.paraDepois(await repositorioValidar(), id, recado));
}
