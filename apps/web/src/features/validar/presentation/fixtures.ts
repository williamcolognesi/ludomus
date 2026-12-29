import type { CartaoFila, CartaoValidada } from '../domain/tipos';

export const cartaoFoto: CartaoFila = {
  id: 'o1',
  titulo: 'Arrumar a cama',
  jogador: 'Lia',
  kid: true,
  habilidade: 'Organização',
  quando: 'hoje, 10:12',
  prova: 'Foto',
  pontos: '+15 XP · +10 moedas',
  frase: null,
  provaUrl: 'https://assinado/foto.jpg',
  provaTipo: 'foto',
  provaExpirou: false,
  provaIndisponivel: null,
  notaAjuda: null,
  selecionavel: true,
};

export const cartaoFrase: CartaoFila = {
  ...cartaoFoto,
  id: 'o2',
  titulo: 'Ler 10 páginas',
  jogador: 'Theo',
  kid: false,
  habilidade: 'Intelecto',
  quando: 'hoje, 09:40',
  prova: 'Frase',
  frase: 'O garoto descobre que o mapa era do avô dele.',
  provaUrl: null,
  provaTipo: null,
};

export const cartaoExpirado: CartaoFila = {
  ...cartaoFoto,
  id: 'o3',
  titulo: 'Estudar matemática 30 min',
  jogador: 'Theo',
  kid: false,
  quando: 'seg passada, 08:30',
  provaUrl: null,
  provaTipo: null,
  provaExpirou: true,
  selecionavel: false,
};

export const cartaoLia2: CartaoFila = { ...cartaoFoto, id: 'o4', titulo: 'Guardar os brinquedos', prova: 'Confirmação', provaUrl: null, provaTipo: null };

export const validadaMinha: CartaoValidada = {
  id: 'v1',
  titulo: 'Arrumar a cama',
  jogador: 'Lia',
  kid: true,
  linha: 'Aprovada por você · 10:30',
  recado: null,
  podeElogiar: true,
};

export const validadaComRecado: CartaoValidada = {
  id: 'v2',
  titulo: 'Caminhada de 20 min',
  jogador: 'Theo',
  kid: false,
  linha: 'Aprovada por Carlos · 10:20',
  recado: 'Arrasou na caminhada!',
  podeElogiar: false,
};
