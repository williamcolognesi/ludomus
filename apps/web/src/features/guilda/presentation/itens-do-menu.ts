export type Contador = 'validar' | 'alertas';

export interface ItemDoMenu {
  rotulo: string;
  segmento: string;
  contador?: Contador;
}

export const ITENS_DO_MENU: { grupo: 'Dia a dia' | 'Planejar' | 'Guilda'; itens: ItemDoMenu[] }[] = [
  {
    grupo: 'Dia a dia',
    itens: [
      { rotulo: 'Visão geral', segmento: '' },
      { rotulo: 'Validar', segmento: 'validar', contador: 'validar' },
      { rotulo: 'Alertas', segmento: 'alertas', contador: 'alertas' },
      { rotulo: 'Acompanhamento', segmento: 'acompanhamento' },
    ],
  },
  {
    grupo: 'Planejar',
    itens: [
      { rotulo: 'Missões', segmento: 'missoes' },
      { rotulo: 'Combinados', segmento: 'combinados' },
      { rotulo: 'Agenda escolar', segmento: 'agenda' },
      { rotulo: 'Loja', segmento: 'loja' },
    ],
  },
  {
    grupo: 'Guilda',
    itens: [
      { rotulo: 'Jogadores', segmento: 'jogadores' },
      { rotulo: 'Acessibilidade', segmento: 'acessibilidade' },
      { rotulo: 'Guardiões', segmento: 'guardioes' },
    ],
  },
];

/** Páginas fora do menu principal que também existem em /g/[guildaId]/<segmento>. */
export const OUTRAS_PAGINAS: ItemDoMenu[] = [
  { rotulo: 'Minha conta', segmento: 'minha-conta' },
  { rotulo: 'Criar ou entrar em outra guilda', segmento: 'nova-guilda' },
];
