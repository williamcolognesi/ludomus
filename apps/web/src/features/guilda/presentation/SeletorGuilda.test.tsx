import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { SeletorGuilda } from './SeletorGuilda';

const push = vi.fn();
vi.mock('next/navigation', () => ({ useRouter: () => ({ push }) }));

describe('SeletorGuilda', () => {
  test('com uma guilda mostra só o nome', () => {
    render(<SeletorGuilda guildaAtualId="souza" guildas={[{ id: 'souza', nome: 'Guilda Souza' }]} />);
    expect(screen.getByText('Guilda Souza')).toBeInTheDocument();
    expect(screen.queryByRole('combobox')).not.toBeInTheDocument();
  });

  test('com duas, só troca de guilda ao clicar em Abrir (WCAG 3.2.2)', async () => {
    push.mockClear();
    const { container } = render(
      <SeletorGuilda
        guildaAtualId="souza"
        guildas={[
          { id: 'casa-vo', nome: 'Casa da Vó' },
          { id: 'souza', nome: 'Guilda Souza' },
        ]}
      />,
    );
    const select = screen.getByRole('combobox', { name: 'Guilda' });
    expect(select).toHaveValue('souza');
    await userEvent.selectOptions(select, 'casa-vo');
    expect(push).not.toHaveBeenCalled();
    await userEvent.click(screen.getByRole('button', { name: 'Abrir' }));
    expect(push).toHaveBeenCalledWith('/g/casa-vo');
    expect(await axe(container)).toHaveNoViolations();
  });
});
