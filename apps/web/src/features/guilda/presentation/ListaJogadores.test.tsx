import { render, screen, within } from '@testing-library/react';
import { axe } from 'jest-axe';
import { expect, test } from 'vitest';
import { ListaJogadores } from './ListaJogadores';

test('lista cada jogador com nome e faixa', async () => {
  const { container } = render(
    <ListaJogadores
      jogadores={[
        { id: '1', nome: 'Lia', faixa: '6_8' },
        { id: '2', nome: 'Theo', faixa: '11_13' },
        { id: '3', nome: 'Bia', faixa: '9_10' },
        { id: '4', nome: 'Davi', faixa: '14_18' },
      ]}
    />,
  );
  expect(screen.getByRole('heading', { name: 'Jogadores' })).toBeInTheDocument();
  const itens = within(screen.getByRole('list')).getAllByRole('listitem');
  expect(itens.map((i) => i.textContent)).toEqual(['Lia6 a 8 anos', 'Theo11 a 13 anos', 'Bia9 a 10 anos', 'Davi14 a 18 anos']);
  expect(await axe(container)).toHaveNoViolations();
});

test('sem jogadores mostra o aviso', () => {
  render(<ListaJogadores jogadores={[]} />);
  expect(screen.getByText('Nenhum jogador ainda.')).toBeInTheDocument();
  expect(screen.queryByRole('list')).not.toBeInTheDocument();
});
