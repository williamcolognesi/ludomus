import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { validadaComRecado, validadaMinha } from './fixtures';
import { ValidadasHoje } from './ValidadasHoje';

describe('ValidadasHoje', () => {
  test('lista fechada com quem validou, recado e histórico', async () => {
    const { container } = render(<ValidadasHoje cartoes={[validadaMinha, validadaComRecado]} guildaId="souza" onElogiar={vi.fn()} />);
    const resumo = screen.getByText('Validadas hoje (2)');
    expect(resumo.closest('details')).not.toHaveAttribute('open');
    await userEvent.click(resumo);
    expect(screen.getByText('Aprovada por você · 10:30')).toBeVisible();
    expect(screen.getByText('Recado enviado: “Arrasou na caminhada!” Theo vê em Conquistas.')).toBeInTheDocument();
    expect(screen.getAllByRole('button', { name: /^Elogiar/ })).toHaveLength(1);
    expect(screen.getByRole('link', { name: 'Ver histórico completo ›' })).toHaveAttribute('href', '/g/souza/acompanhamento');
    expect(screen.getByText(/Aprovar é definitivo/)).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
  });

  test('elogiar com sugestão rápida', async () => {
    const onElogiar = vi.fn(async () => null);
    const { container } = render(<ValidadasHoje cartoes={[validadaMinha]} guildaId="souza" onElogiar={onElogiar} />);
    await userEvent.click(screen.getByText('Validadas hoje (1)'));
    await userEvent.click(screen.getByRole('button', { name: 'Elogiar Arrumar a cama, de Lia' }));
    for (const s of ['Mandou muito bem!', 'Que orgulho de você!', 'Valeu pelo capricho!']) expect(screen.getByRole('button', { name: s })).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
    await userEvent.click(screen.getByRole('button', { name: 'Mandou muito bem!' }));
    expect(screen.getByLabelText('Recado de parabéns')).toHaveValue('Mandou muito bem!');
    await userEvent.click(screen.getByRole('button', { name: 'Enviar recado' }));
    expect(onElogiar).toHaveBeenCalledWith('v1', 'Mandou muito bem!');
  });

  test('elogio curto demais não envia; Agora não fecha', async () => {
    const onElogiar = vi.fn(async () => null);
    render(<ValidadasHoje cartoes={[validadaMinha]} guildaId="souza" onElogiar={onElogiar} />);
    await userEvent.click(screen.getByText('Validadas hoje (1)'));
    await userEvent.click(screen.getByRole('button', { name: 'Elogiar Arrumar a cama, de Lia' }));
    await userEvent.click(screen.getByRole('button', { name: 'Enviar recado' }));
    expect(screen.getByRole('alert')).toHaveTextContent('Escreva um recado de 2 a 280 letras.');
    expect(onElogiar).not.toHaveBeenCalled();
    await userEvent.click(screen.getByRole('button', { name: 'Agora não' }));
    expect(screen.queryByLabelText('Recado de parabéns')).not.toBeInTheDocument();
  });

  test('sem validadas hoje não mostra nada', () => {
    const { container } = render(<ValidadasHoje cartoes={[]} guildaId="souza" onElogiar={vi.fn()} />);
    expect(container).toBeEmptyDOMElement();
  });
});
