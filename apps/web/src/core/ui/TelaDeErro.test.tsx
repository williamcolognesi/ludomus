import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { expect, test, vi } from 'vitest';
import { TelaDeErro } from './TelaDeErro';

test('explica em português e deixa tentar de novo', async () => {
  const tentarDeNovo = vi.fn();
  const { container } = render(<TelaDeErro tentarDeNovo={tentarDeNovo} />);
  expect(screen.getByRole('heading', { name: 'Algo deu errado' })).toBeInTheDocument();
  expect(screen.getByText('Não foi possível carregar esta parte do painel agora.')).toBeInTheDocument();
  await userEvent.click(screen.getByRole('button', { name: 'Tentar de novo' }));
  expect(tentarDeNovo).toHaveBeenCalledOnce();
  expect(await axe(container)).toHaveNoViolations();
});
