export interface GuildaResumo {
  id: string;
  nome: string;
}

export type Faixa = '6_8' | '9_10' | '11_13' | '14_18';

export interface Jogador {
  id: string;
  nome: string;
  faixa: Faixa;
}
