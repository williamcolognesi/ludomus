import { render, screen, within } from '@testing-library/react';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { MenuLateral } from './MenuLateral';

let caminho = '/g/souza/validar';
vi.mock('next/navigation', () => ({ useRouter: () => ({ push: vi.fn() }), usePathname: () => caminho }));

const props = {
  guildaId: 'souza',
  guildaNome: 'Guilda Souza',
  guildas: [{ id: 'souza', nome: 'Guilda Souza' }],
  contadores: { validar: 3, alertas: 0 },
  sairAction: async () => {},
};

describe('MenuLateral', () => {
  test('mostra os grupos e os itens do protótipo com os links da guilda', () => {
    render(<MenuLateral {...props} />);
    const nav = screen.getByRole('navigation', { name: 'Menu principal' });
    for (const grupo of ['Dia a dia', 'Planejar', 'Guilda']) expect(within(nav).getByText(grupo)).toBeInTheDocument();
    const esperados: [string, string][] = [
      ['Visão geral', '/g/souza'],
      ['Validar', '/g/souza/validar'],
      ['Alertas', '/g/souza/alertas'],
      ['Acompanhamento', '/g/souza/acompanhamento'],
      ['Missões', '/g/souza/missoes'],
      ['Combinados', '/g/souza/combinados'],
      ['Agenda escolar', '/g/souza/agenda'],
      ['Loja', '/g/souza/loja'],
      ['Jogadores', '/g/souza/jogadores'],
      ['Acessibilidade', '/g/souza/acessibilidade'],
      ['Guardiões', '/g/souza/guardioes'],
    ];
    const links = within(nav).getAllByRole('link');
    expect(links.map((l) => [l.textContent?.replace(/\d+$/, '').trim(), l.getAttribute('href')])).toEqual(esperados);
  });

  test('marca só a página atual', () => {
    caminho = '/g/souza/validar';
    render(<MenuLateral {...props} />);
    const atuais = screen.getAllByRole('link').filter((l) => l.getAttribute('aria-current') === 'page');
    expect(atuais).toHaveLength(1);
    expect(atuais[0]).toHaveAttribute('href', '/g/souza/validar');
  });

  test('Visão geral fica marcada na raiz da guilda', () => {
    caminho = '/g/souza';
    render(<MenuLateral {...props} />);
    expect(screen.getByRole('link', { name: 'Visão geral' })).toHaveAttribute('aria-current', 'page');
  });

  test('contador aparece com rótulo acessível e some quando é zero', () => {
    render(<MenuLateral {...props} />);
    expect(screen.getByRole('link', { name: 'Validar, 3 esperando' })).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Alertas' })).toBeInTheDocument();
  });

  test('tem Minha conta, Criar ou entrar em outra guilda e Sair', async () => {
    const { container } = render(<MenuLateral {...props} />);
    expect(screen.getByRole('link', { name: 'Minha conta' })).toHaveAttribute('href', '/g/souza/minha-conta');
    expect(screen.getByRole('link', { name: 'Criar ou entrar em outra guilda' })).toHaveAttribute('href', '/g/souza/nova-guilda');
    expect(screen.getByRole('button', { name: 'Sair' })).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
  });
});
