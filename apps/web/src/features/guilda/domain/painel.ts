import type { RepositorioGuilda } from './repositorio';
import type { GuildaResumo } from './tipos';

export interface Painel {
  guilda: GuildaResumo;
  guildas: GuildaResumo[];
  /** `null` quando o número não pôde ser lido agora: o menu aparece sem ele. */
  contadores: { validar: number | null; alertas: number | null };
}

/** Dados do layout da guilda; `null` se a guilda não é do Guardião logado. */
export async function carregarPainel(repo: RepositorioGuilda, guildaId: string): Promise<Painel | null> {
  const guildas = [...(await repo.minhasGuildas())].sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR'));
  const guilda = guildas.find((g) => g.id === guildaId);
  if (!guilda) return null;

  const [validar, alertas] = await Promise.allSettled([repo.contarValidar(guildaId), repo.alertas(guildaId)]);
  return {
    guilda,
    guildas,
    contadores: {
      validar: validar.status === 'fulfilled' ? validar.value : null,
      alertas:
        alertas.status === 'fulfilled'
          ? alertas.value.precisa.length + alertas.value.saber.filter((a) => a.novo).length
          : null,
    },
  };
}
