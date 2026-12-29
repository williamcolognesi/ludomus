import type { RepositorioGuilda } from './repositorio';
import type { GuildaResumo } from './tipos';

export interface Painel {
  guilda: GuildaResumo;
  guildas: GuildaResumo[];
  contadores: { validar: number; alertas: number };
}

/** Dados do layout da guilda; `null` se a guilda não é do Guardião logado. */
export async function carregarPainel(repo: RepositorioGuilda, guildaId: string): Promise<Painel | null> {
  const guildas = [...(await repo.minhasGuildas())].sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
  const guilda = guildas.find((g) => g.id === guildaId);
  if (!guilda) return null;

  const [validar, alertas] = await Promise.all([repo.contarValidar(guildaId), repo.alertas(guildaId)]);
  return {
    guilda,
    guildas,
    contadores: { validar, alertas: alertas.precisa.length + alertas.saber.filter((a) => a.novo).length },
  };
}
