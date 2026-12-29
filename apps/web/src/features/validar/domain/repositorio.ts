import type { OcorrenciaEsperando, OcorrenciaValidada, PedidoEsperando, PedidoResolvido, SugestaoEsperando, SugestaoRespondida } from './tipos';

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

export type Dificuldade = 'facil' | 'media' | 'dificil' | 'desafio';
export type Periodo = 'manha' | 'tarde' | 'noite';

export interface ParametrosSugestao {
  dificuldade: Dificuldade;
  moedas: number;
  /** AAAA-MM-DD */
  data: string;
  periodo: Periodo;
  recado: string | null;
}

export interface RepositorioLoja {
  pedidosEsperando(guildaId: string): Promise<PedidoEsperando[]>;
  pedidosResolvidosDesde(guildaId: string, desde: Date): Promise<PedidoResolvido[]>;
  /** `jaEstavaResolvido`: outro Guardião ou o jogador resolveu antes; nada muda no banco. */
  entregar(id: string): Promise<{ jaEstavaResolvido: boolean }>;
  recusar(id: string, recado: string): Promise<{ jaEstavaResolvido: boolean }>;
}

export interface RepositorioSugestoes {
  sugestoesEsperando(guildaId: string): Promise<SugestaoEsperando[]>;
  sugestoesRespondidasDesde(guildaId: string, desde: Date): Promise<SugestaoRespondida[]>;
  aprovarSugestao(id: string, p: ParametrosSugestao): Promise<void>;
  paraDepois(id: string, recado: string | null): Promise<void>;
}
