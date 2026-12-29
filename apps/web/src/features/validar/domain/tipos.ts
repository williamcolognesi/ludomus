import type { Confirmacao } from './formatar';

export type Faixa = '6_8' | '9_10' | '11_13' | '14_18';

export interface OcorrenciaEsperando {
  id: string;
  titulo: string;
  jogadorNome: string;
  faixa: Faixa;
  habilidade: { kid: string; teen: string } | null;
  confirmacao: Confirmacao;
  xp: number;
  moedas: number;
  autonomia: boolean;
  feitaEm: Date;
  frase: string | null;
  provaCaminho: string | null;
  provaExpirou: boolean;
  ajuda: { etapa: number | null; motivo: string | null } | null;
}

export interface OcorrenciaValidada {
  id: string;
  titulo: string;
  jogadorNome: string;
  faixa: Faixa;
  status: 'concluida' | 'devolvida';
  quando: Date;
  porId: string;
  porNome: string;
  recadoAprovacao: string | null;
}

export interface CartaoFila {
  id: string;
  titulo: string;
  jogador: string;
  kid: boolean;
  habilidade: string | null;
  quando: string;
  prova: string;
  pontos: string;
  frase: string | null;
  provaUrl: string | null;
  provaTipo: 'foto' | 'audio' | null;
  provaExpirou: boolean;
  /** Foto ou áudio que deveria estar lá mas não deu para mostrar (link não gerado). */
  provaIndisponivel: 'foto' | 'audio' | null;
  notaAjuda: string | null;
  selecionavel: boolean;
}

export interface CartaoValidada {
  id: string;
  titulo: string;
  jogador: string;
  kid: boolean;
  linha: string;
  recado: string | null;
  podeElogiar: boolean;
}

/** Erro de uma função do banco, com a mensagem em pt-BR pronta para o aviso. */
export class ErroDoBanco extends Error {}
