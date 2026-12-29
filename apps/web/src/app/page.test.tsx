import { render, screen } from '@testing-library/react';
import { expect, test } from 'vitest';
import Home from './page';

test('a página inicial do template renderiza', () => {
  render(<Home />);
  expect(screen.getByRole('main')).toBeInTheDocument();
});
