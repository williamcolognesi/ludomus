import type { GuildaResumo, Jogador } from './tipos';

export interface AlertasDaGuilda {
  precisa: unknown[];
  saber: { novo: boolean }[];
}

export interface RepositorioGuilda {
  minhasGuildas(): Promise<GuildaResumo[]>;
  jogadores(guildaId: string): Promise<Jogador[]>;
  /** Missões, pedidos da loja e ideias esperando o Guardião. */
  contarValidar(guildaId: string): Promise<number>;
  alertas(guildaId: string): Promise<AlertasDaGuilda>;
}
