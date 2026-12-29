import { describe, expect, test } from 'vitest';
import { inicioDoDiaSP, notaDeAjuda, quandoEnviou, resumoDoLote, rotuloPontos, rotuloProva } from './formatar';

const agora = new Date('2026-12-29T15:00:00Z'); // 12:00 de terça, 29/12, em São Paulo

describe('quandoEnviou', () => {
  test.each([
    ['2026-12-29T13:12:00Z', 'hoje, 10:12'],
    ['2026-12-28T12:40:00Z', 'ontem, 09:40'],
    ['2026-12-29T02:30:00Z', 'ontem, 23:30'],
    ['2026-12-26T11:30:00Z', 'sáb, 08:30'],
    ['2026-12-21T11:30:00Z', 'seg passada, 08:30'],
    ['2026-12-12T11:30:00Z', '12 dez, 08:30'],
  ])('%s → %s', (quando, esperado) => {
    expect(quandoEnviou(new Date(quando), agora)).toBe(esperado);
  });
});

test('início do dia em São Paulo', () => {
  expect(inicioDoDiaSP(agora).toISOString()).toBe('2026-12-29T03:00:00.000Z');
  expect(inicioDoDiaSP(new Date('2026-12-29T02:30:00Z')).toISOString()).toBe('2026-12-28T03:00:00.000Z');
});

test('pontos: com autonomia, só o XP', () => {
  expect(rotuloPontos(15, 10, false)).toBe('+15 XP · +10 moedas');
  expect(rotuloPontos(15, 10, true)).toBe('+15 XP');
});

test('nota de ajuda', () => {
  expect(notaDeAjuda(2, 'Não sei fazer essa parte')).toBe(
    'Pediu ajuda na etapa 2 (“Não sei fazer essa parte”) e depois terminou. Não muda nada nos pontos.',
  );
  expect(notaDeAjuda(2, null)).toBe('Pediu ajuda na etapa 2 e depois terminou. Não muda nada nos pontos.');
  expect(notaDeAjuda(null, null)).toBe('Pediu ajuda e depois terminou. Não muda nada nos pontos.');
});

test('resumo do lote na ordem da primeira aparição', () => {
  expect(resumoDoLote(['Lia', 'Theo', 'Lia'])).toBe('Lia 2, Theo 1');
  expect(resumoDoLote([])).toBe('');
});

test('rótulo do tipo de prova', () => {
  expect(['guardiao', 'foto', 'audio', 'frase'].map((c) => rotuloProva(c as never))).toEqual([
    'Confirmação',
    'Foto',
    'Áudio',
    'Frase',
  ]);
});

test('hora em São Paulo', async () => {
  const { horaSP } = await import('./formatar');
  expect(horaSP(new Date('2026-12-29T13:30:00Z'))).toBe('10:30');
  expect(horaSP(new Date('2026-12-29T02:05:00Z'))).toBe('23:05');
});
