import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { FilaDesfazer } from './fila-desfazer';

beforeEach(() => vi.useFakeTimers());
afterEach(() => vi.useRealTimers());

describe('FilaDesfazer', () => {
  test('só envia depois de 5 segundos, uma vez', () => {
    const enviar = vi.fn();
    const fila = new FilaDesfazer<string>(enviar);
    fila.agendar('a');
    vi.advanceTimersByTime(4999);
    expect(enviar).not.toHaveBeenCalled();
    expect(fila.pendente).toBe('a');
    vi.advanceTimersByTime(1);
    expect(enviar).toHaveBeenCalledExactlyOnceWith('a');
    expect(fila.pendente).toBeNull();
    vi.advanceTimersByTime(10_000);
    expect(enviar).toHaveBeenCalledOnce();
  });

  test('desfazer antes dos 5 segundos não envia nada', () => {
    const enviar = vi.fn();
    const fila = new FilaDesfazer<string>(enviar);
    fila.agendar('a');
    vi.advanceTimersByTime(3000);
    expect(fila.desfazer()).toBe('a');
    vi.advanceTimersByTime(10_000);
    expect(enviar).not.toHaveBeenCalled();
    expect(fila.desfazer()).toBeNull();
  });

  test('nova ação envia a anterior na hora e espera 5 s pela nova', () => {
    const enviar = vi.fn();
    const fila = new FilaDesfazer<string>(enviar);
    fila.agendar('a');
    vi.advanceTimersByTime(2000);
    fila.agendar('b');
    expect(enviar.mock.calls).toEqual([['a']]);
    vi.advanceTimersByTime(4999);
    expect(enviar.mock.calls).toEqual([['a']]);
    vi.advanceTimersByTime(1);
    expect(enviar.mock.calls).toEqual([['a'], ['b']]);
    vi.advanceTimersByTime(10_000);
    expect(enviar).toHaveBeenCalledTimes(2);
  });

  test('enviarAgora envia a pendente uma vez e cancela o timer', () => {
    const enviar = vi.fn();
    const fila = new FilaDesfazer<string>(enviar);
    fila.enviarAgora();
    expect(enviar).not.toHaveBeenCalled();
    fila.agendar('a');
    fila.enviarAgora();
    vi.advanceTimersByTime(10_000);
    expect(enviar).toHaveBeenCalledExactlyOnceWith('a');
  });

  test('envio que falha não vira rejeição solta', async () => {
    const enviar = vi.fn(async () => {
      throw new Error('rede');
    });
    const fila = new FilaDesfazer<string>(enviar);
    fila.agendar('a');
    expect(() => fila.enviarAgora()).not.toThrow();
    await Promise.resolve();
    expect(enviar).toHaveBeenCalledOnce();
  });
});
