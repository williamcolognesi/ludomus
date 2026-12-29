import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { FormularioEntrar, type EstadoEntrar } from './FormularioEntrar';

describe('FormularioEntrar', () => {
  test('tem campos rotulados e envia e-mail e senha', async () => {
    const acao = vi.fn(async (_: EstadoEntrar, dados: FormData): Promise<EstadoEntrar> => {
      expect(dados.get('email')).toBe('ana@souza.example');
      expect(dados.get('senha')).toBe('ludomus-dev');
      return { erro: null };
    });
    const { container } = render(<FormularioEntrar acao={acao} />);
    await userEvent.type(screen.getByLabelText('E-mail'), 'ana@souza.example');
    await userEvent.type(screen.getByLabelText('Senha'), 'ludomus-dev');
    await userEvent.click(screen.getByRole('button', { name: 'Entrar' }));
    expect(acao).toHaveBeenCalledOnce();
    expect(screen.getByLabelText('Senha')).toHaveAttribute('type', 'password');
    expect(await axe(container)).toHaveNoViolations();
  });

  test('mostra o erro como alerta e marca o campo', async () => {
    const acao = vi.fn(async (): Promise<EstadoEntrar> => ({ erro: 'Preencha a senha.', campo: 'senha' }));
    const { container } = render(<FormularioEntrar acao={acao} />);
    await userEvent.click(screen.getByRole('button', { name: 'Entrar' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('Preencha a senha.');
    expect(screen.getByLabelText('Senha')).toHaveAttribute('aria-invalid', 'true');
    expect(screen.getByLabelText('E-mail')).not.toHaveAttribute('aria-invalid', 'true');
    expect(await axe(container)).toHaveNoViolations();
  });

  test('depois de um erro o e-mail digitado continua no campo', async () => {
    const acao = vi.fn(async (_: EstadoEntrar, dados: FormData): Promise<EstadoEntrar> => ({
      erro: 'E-mail ou senha incorretos.',
      email: String(dados.get('email')),
    }));
    render(<FormularioEntrar acao={acao} />);
    await userEvent.type(screen.getByLabelText('E-mail'), 'ana@souza.example');
    await userEvent.type(screen.getByLabelText('Senha'), 'errada');
    await userEvent.click(screen.getByRole('button', { name: 'Entrar' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('E-mail ou senha incorretos.');
    expect(screen.getByLabelText('E-mail')).toHaveValue('ana@souza.example');
  });
});
