import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { expect, test } from 'vitest';
import { resolvidos } from './fixtures';
import { ResolvidosDoDia } from './ResolvidosDoDia';

test('fechado, com o número; abre e mostra cada linha e a nota', async () => {
  const { container } = render(<ResolvidosDoDia titulo="Resolvidos hoje" cartoes={resolvidos} nota={<>Os dias anteriores ficam em outro lugar.</>} />);
  const resumo = screen.getByText('Resolvidos hoje (2)');
  expect(screen.getByText('Entregue por você · 10:30')).not.toBeVisible();
  await userEvent.click(resumo);
  expect(screen.getByText('Entregue por você · 10:30')).toBeVisible();
  expect(screen.getByText('Theo cancelou · 250 moedas devolvidas · 09:15')).toBeVisible();
  expect(screen.getByText('Chamar um amigo pra dormir')).toBeVisible();
  expect(screen.getByText('Os dias anteriores ficam em outro lugar.')).toBeVisible();
  expect(await axe(container)).toHaveNoViolations();
});

test('vazio não aparece', () => {
  const { container } = render(<ResolvidosDoDia titulo="Respondidas hoje" cartoes={[]} nota="x" />);
  expect(container).toBeEmptyDOMElement();
});
