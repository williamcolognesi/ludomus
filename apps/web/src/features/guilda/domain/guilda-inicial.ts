import type { GuildaResumo } from './tipos';

/** Caminho da guilda que abre ao entrar: a primeira em ordem alfabética. */
export function guildaInicial(guildas: GuildaResumo[]): string {
  if (guildas.length === 0) return '/sem-guilda';
  const [primeira] = [...guildas].sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
  return `/g/${primeira.id}`;
}
