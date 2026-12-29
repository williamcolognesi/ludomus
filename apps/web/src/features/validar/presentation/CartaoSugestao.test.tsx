import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { CartaoSugestao } from './CartaoSugestao';
import { sugestaoLia } from './fixtures';

const novo = () => ({ onAprovar: vi.fn(), onParaDepois: vi.fn() });

describe('CartaoSugestao', () => {
  test('mostra a sugestão com os padrões', async () => {
    const { container } = render(<CartaoSugestao cartao={sugestaoLia} {...novo()} />);
    expect(screen.getByRole('article', { name: 'Regar as plantas' })).toBeInTheDocument();
    expect(screen.getByText('Sugerida ontem · Cuidado · para hoje')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Média · 15 XP' })).toHaveAttribute('aria-pressed', 'true');
    expect(screen.getByRole('button', { name: 'Fácil · 10 XP' })).toHaveAttribute('aria-pressed', 'false');
    expect(screen.getByLabelText('Moedas')).toHaveValue(10);
    expect(screen.getByRole('button', { name: 'Hoje' })).toHaveAttribute('aria-pressed', 'true');
    expect(screen.getByRole('button', { name: 'Tarde' })).toHaveAttribute('aria-pressed', 'true');
    expect(screen.getByText('Quando vai aparecer para Lia')).toBeInTheDocument();
    expect(screen.getByLabelText('Recado para Lia (opcional · aparece em Minhas ideias)')).toHaveAttribute('placeholder', 'Ex.: Adorei a ideia!');
    expect(await axe(container)).toHaveNoViolations();
  });

  test('aprovar manda o que o Guardião escolheu', async () => {
    const p = novo();
    render(<CartaoSugestao cartao={sugestaoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Difícil · 20 XP' }));
    const moedas = screen.getByLabelText('Moedas');
    await userEvent.clear(moedas);
    await userEvent.type(moedas, '15');
    await userEvent.click(screen.getByRole('button', { name: 'Amanhã' }));
    await userEvent.click(screen.getByRole('button', { name: 'Noite' }));
    await userEvent.type(screen.getByLabelText(/Recado para Lia/), '  Adorei a ideia! ');
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar missão' }));
    expect(p.onAprovar).toHaveBeenCalledWith({ dificuldade: 'dificil', moedas: 15, data: '2026-12-30', periodo: 'noite', recado: 'Adorei a ideia!' });
    expect(screen.getByRole('button', { name: 'Difícil · 20 XP' })).toHaveAttribute('aria-pressed', 'true');
  });

  test('sem recado vai null', async () => {
    const p = novo();
    render(<CartaoSugestao cartao={sugestaoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar missão' }));
    expect(p.onAprovar).toHaveBeenCalledWith({ dificuldade: 'media', moedas: 10, data: '2026-12-29', periodo: 'tarde', recado: null });
  });

  test('moedas inválidas não enviam', async () => {
    const p = novo();
    render(<CartaoSugestao cartao={sugestaoLia} {...p} />);
    const moedas = screen.getByLabelText('Moedas');
    await userEvent.clear(moedas);
    await userEvent.type(moedas, '1001');
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar missão' }));
    expect(screen.getByRole('alert')).toHaveTextContent('As moedas vão de 0 a 1000.');
    expect(moedas).toHaveAttribute('aria-invalid', 'true');
    expect(p.onAprovar).not.toHaveBeenCalled();
    await userEvent.clear(moedas);
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar missão' }));
    expect(p.onAprovar).not.toHaveBeenCalled();
  });

  test('recado longo demais não envia', async () => {
    const p = novo();
    render(<CartaoSugestao cartao={sugestaoLia} {...p} />);
    const campo = screen.getByLabelText(/Recado para Lia/);
    campo.removeAttribute('maxLength');
    await userEvent.click(campo);
    await userEvent.paste('a'.repeat(281));
    await userEvent.click(screen.getByRole('button', { name: 'Fica para outra vez' }));
    expect(screen.getByRole('alert')).toHaveTextContent('O recado pode ter até 280 letras.');
    expect(p.onParaDepois).not.toHaveBeenCalled();
  });

  test('fica para outra vez, com ou sem recado', async () => {
    const p = novo();
    const { rerender } = render(<CartaoSugestao cartao={sugestaoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Fica para outra vez' }));
    expect(p.onParaDepois).toHaveBeenLastCalledWith(null);
    rerender(<CartaoSugestao cartao={{ ...sugestaoLia, id: 's2' }} {...p} />);
    await userEvent.type(screen.getByLabelText(/Recado para Lia/), 'Num dia sem chuva');
    await userEvent.click(screen.getByRole('button', { name: 'Fica para outra vez' }));
    expect(p.onParaDepois).toHaveBeenLastCalledWith('Num dia sem chuva');
  });
});
