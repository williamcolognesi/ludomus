import { expect, test } from 'vitest';
import { guildaInicial } from './guilda-inicial';

test('sem guilda vai para /sem-guilda', () => {
  expect(guildaInicial([])).toBe('/sem-guilda');
});

test('com várias, vai para a primeira em ordem alfabética', () => {
  expect(
    guildaInicial([
      { id: 'b', nome: 'Guilda Souza' },
      { id: 'a', nome: 'Árvore dos Martins' },
      { id: 'c', nome: 'Casa da Vó' },
    ]),
  ).toBe('/g/a');
});
