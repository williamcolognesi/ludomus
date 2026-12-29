import type { OcorrenciaEsperando, OcorrenciaValidada } from './tipos';

export interface RepositorioValidar {
  esperando(guildaId: string): Promise<OcorrenciaEsperando[]>;
  validadasDesde(guildaId: string, desde: Date): Promise<OcorrenciaValidada[]>;
  /** Link assinado curto da prova; `null` se não deu para gerar (arquivo já apagado, por exemplo). */
  linkDaProva(caminho: string): Promise<string | null>;
  /** `jaEstavaAprovada`: outro Guardião aprovou antes; o banco não lança pontos de novo nem grava o recado. */
  aprovar(id: string, recado: string | null): Promise<{ jaEstavaAprovada: boolean }>;
  devolver(id: string, recado: string): Promise<void>;
  elogiar(id: string, recado: string): Promise<void>;
}
