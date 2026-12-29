import { expect, test } from 'vitest';
import { destinoDaRota } from './destino';

test.each([
  [false, '/', '/entrar'],
  [false, '/g/abc/validar', '/entrar'],
  [false, '/sem-guilda', '/entrar'],
  [false, '/entrar', null],
  [true, '/entrar', '/'],
  [true, '/g/abc', null],
  [true, '/', null],
])('logado=%s em %s → %s', (logado, caminho, esperado) => {
  expect(destinoDaRota({ logado, caminho })).toBe(esperado);
});
