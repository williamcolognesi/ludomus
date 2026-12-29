import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { CartaoPedido } from './CartaoPedido';
import { pedidoLia } from './fixtures';

const novo = () => ({ onEntregar: vi.fn(), onRecusar: vi.fn() });

describe('CartaoPedido', () => {
  test('mostra jogador, item e o texto da troca', async () => {
    const { container } = render(<CartaoPedido cartao={pedidoLia} {...novo()} />);
    expect(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).toBeInTheDocument();
    expect(screen.getByText('Lia')).toBeInTheDocument();
    expect(screen.getByText(pedidoLia.texto)).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
  });

  test('marcar como entregue', async () => {
    const p = novo();
    render(<CartaoPedido cartao={pedidoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Marcar como entregue' }));
    expect(p.onEntregar).toHaveBeenCalledOnce();
  });

  test('recusar pede recado e usa as sugestões rápidas', async () => {
    const p = novo();
    const { container } = render(<CartaoPedido cartao={pedidoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Recusar com recado' }));
    expect(screen.getByText('As 120 moedas voltam para Lia na hora, e o recado aparece na loja e no extrato.')).toBeInTheDocument();
    const campo = screen.getByLabelText('Recado para Lia (obrigatório)');
    await userEvent.type(campo, 'x');
    await userEvent.click(screen.getByRole('button', { name: 'Recusar e devolver as moedas' }));
    expect(screen.getByRole('alert')).toHaveTextContent('Escreva um recado de 2 a 280 letras.');
    expect(p.onRecusar).not.toHaveBeenCalled();
    await userEvent.click(screen.getByRole('button', { name: 'Vamos combinar esse juntos primeiro.' }));
    expect(campo).toHaveValue('Vamos combinar esse juntos primeiro.');
    expect(screen.getByRole('button', { name: 'Neste fim de semana não vai dar. Escolhe outro dia?' })).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
    await userEvent.click(screen.getByRole('button', { name: 'Recusar e devolver as moedas' }));
    expect(p.onRecusar).toHaveBeenCalledWith('Vamos combinar esse juntos primeiro.');
  });

  test('voltar fecha o recado sem recusar', async () => {
    const p = novo();
    render(<CartaoPedido cartao={pedidoLia} {...p} />);
    await userEvent.click(screen.getByRole('button', { name: 'Recusar com recado' }));
    await userEvent.click(screen.getByRole('button', { name: 'Voltar' }));
    expect(screen.queryByLabelText('Recado para Lia (obrigatório)')).not.toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Marcar como entregue' })).toBeInTheDocument();
    expect(p.onRecusar).not.toHaveBeenCalled();
  });
});
