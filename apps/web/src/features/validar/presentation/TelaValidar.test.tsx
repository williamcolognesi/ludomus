import { act, render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { afterEach, beforeEach, describe, expect, test, vi } from 'vitest';
import { PEDIDO_JA_RESOLVIDO } from '../domain/loja-sugestoes';
import { cartaoExpirado, cartaoFoto, cartaoFrase, cartaoLia2, pedidoLia, pedidoTheo, resolvidos, sugestaoLia, validadaMinha } from './fixtures';
import { type AcoesValidar, TelaValidar } from './TelaValidar';

const refresh = vi.fn();
vi.mock('next/navigation', () => ({ useRouter: () => ({ refresh }) }));

const acoesFalsas = () => ({
  aprovar: vi.fn<AcoesValidar['aprovar']>(async () => null),
  aprovarLote: vi.fn<AcoesValidar['aprovarLote']>(async () => []),
  devolver: vi.fn<AcoesValidar['devolver']>(async () => null),
  elogiar: vi.fn<AcoesValidar['elogiar']>(async () => null),
  entregar: vi.fn<AcoesValidar['entregar']>(async () => null),
  recusar: vi.fn<AcoesValidar['recusar']>(async () => null),
  aprovarSugestao: vi.fn<AcoesValidar['aprovarSugestao']>(async () => null),
  paraDepois: vi.fn<AcoesValidar['paraDepois']>(async () => null),
});

let user: ReturnType<typeof userEvent.setup>;
beforeEach(() => {
  vi.useFakeTimers({ shouldAdvanceTime: true });
  user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime });
  refresh.mockClear();
});
afterEach(() => vi.useRealTimers());

const fila = () => screen.getByRole('list', { name: 'Missões esperando' });
const avancar = (ms: number) => act(async () => void vi.advanceTimersByTime(ms));

describe('TelaValidar', () => {
  test('aprovar tira da fila na hora e só envia em 5 s', async () => {
    const acoes = acoesFalsas();
    const { container } = render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase]} validadas={[]} acoes={acoes} />);
    expect(await axe(container)).toHaveNoViolations();
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    expect(within(fila()).queryByRole('article', { name: 'Arrumar a cama' })).not.toBeInTheDocument();
    expect(screen.getByRole('status')).toHaveTextContent('Missão aprovada');
    await avancar(4900);
    expect(acoes.aprovar).not.toHaveBeenCalled();
    await avancar(200);
    expect(acoes.aprovar).toHaveBeenCalledExactlyOnceWith('o1', null);
    expect(refresh).toHaveBeenCalled();
  });

  test('Desfazer devolve o cartão e nada é enviado', async () => {
    const acoes = acoesFalsas();
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[]} acoes={acoes} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Devolver com recado' }));
    await user.type(within(cartao).getByLabelText('Recado para o jogador'), 'Faltou o travesseiro');
    await user.click(within(cartao).getByRole('button', { name: 'Devolver' }));
    expect(screen.getByRole('status')).toHaveTextContent('Missão devolvida');
    await user.click(screen.getByRole('button', { name: 'Desfazer' }));
    expect(within(fila()).getByRole('article', { name: 'Arrumar a cama' })).toBeInTheDocument();
    await avancar(10_000);
    expect(acoes.devolver).not.toHaveBeenCalled();
    expect(screen.queryByRole('button', { name: 'Desfazer' })).not.toBeInTheDocument();
  });

  test('lote mostra de quem são e aprova todas juntas em 5 s', async () => {
    const acoes = acoesFalsas();
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase, cartaoLia2, cartaoExpirado]} validadas={[]} acoes={acoes} />);
    expect(screen.getByRole('button', { name: /Aprovar selecionadas/ })).toBeDisabled();
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar Arrumar a cama, de Lia' }));
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar Guardar os brinquedos, de Lia' }));
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar Ler 10 páginas, de Theo' }));
    expect(screen.getByText('3 selecionada(s)')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Aprovar selecionadas (Lia 2, Theo 1)' }));
    expect(screen.getByRole('status')).toHaveTextContent('3 missões aprovadas');
    expect(within(fila()).getAllByRole('article')).toHaveLength(1);
    await avancar(5100);
    expect(acoes.aprovarLote).toHaveBeenCalledExactlyOnceWith(['o1', 'o4', 'o2']);
  });

  test('Selecionar todas deixa de fora a prova expirada', async () => {
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoExpirado]} validadas={[]} acoes={acoesFalsas()} />);
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar todas' }));
    expect(screen.getByText('1 selecionada(s)')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Aprovar selecionadas (Lia 1)' })).toBeEnabled();
  });

  test('nova ação envia a anterior na hora', async () => {
    const acoes = acoesFalsas();
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase]} validadas={[]} acoes={acoes} />);
    for (const titulo of ['Arrumar a cama', 'Ler 10 páginas']) {
      const cartao = within(fila()).getByRole('article', { name: titulo });
      await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
      await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    }
    expect(acoes.aprovar.mock.calls).toEqual([['o1', null]]);
    await avancar(5100);
    expect(acoes.aprovar.mock.calls).toEqual([['o1', null], ['o2', null]]);
  });

  test('erro do banco aparece como alerta', async () => {
    const acoes = acoesFalsas();
    acoes.aprovar.mockResolvedValue('Outro Guardião já confirmou essa missão.');
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[]} acoes={acoes} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await avancar(5100);
    expect(await screen.findByRole('alert')).toHaveTextContent('Outro Guardião já confirmou essa missão.');
    expect(refresh).toHaveBeenCalled();
  });

  test('falha de rede devolve o cartão e avisa', async () => {
    const acoes = acoesFalsas();
    acoes.aprovar.mockRejectedValue(new Error('Failed to fetch'));
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[]} acoes={acoes} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await avancar(5100);
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível salvar agora. Tente de novo.');
    expect(within(fila()).getByRole('article', { name: 'Arrumar a cama' })).toBeInTheDocument();
  });

  test('erro no lote diz qual missão falhou e devolve só ela', async () => {
    const acoes = acoesFalsas();
    acoes.aprovarLote.mockResolvedValue([{ id: 'o2', erro: 'Essa missão não está esperando confirmação.' }]);
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase]} validadas={[]} acoes={acoes} />);
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar todas' }));
    await user.click(screen.getByRole('button', { name: 'Aprovar selecionadas (Lia 1, Theo 1)' }));
    await avancar(5100);
    expect(await screen.findByRole('alert')).toHaveTextContent('Ler 10 páginas (Theo): Essa missão não está esperando confirmação.');
  });

  test('ao validar, o foco vai para a próxima missão', async () => {
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase]} validadas={[]} acoes={acoesFalsas()} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    expect(document.activeElement).toBe(within(fila()).getByRole('article', { name: 'Ler 10 páginas' }));
  });

  test('ao validar a última, o foco vai para o título da tela de validação', async () => {
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[validadaMinha]} acoes={acoesFalsas()} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    expect(document.activeElement).toHaveAccessibleName('Missões esperando');
  });

  test('sem nada mais na tela, o foco vai para o aviso de fila vazia', async () => {
    render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[]} acoes={acoesFalsas()} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    expect(document.activeElement).toBe(screen.getByRole('heading', { name: 'Nada para validar ainda' }));
  });

  test('dados novos tiram da seleção o que outro Guardião já validou', async () => {
    const acoes = acoesFalsas();
    const { rerender } = render(<TelaValidar guildaId="souza" fila={[cartaoFoto, cartaoFrase]} validadas={[]} acoes={acoes} />);
    await user.click(screen.getByRole('checkbox', { name: 'Selecionar todas' }));
    expect(screen.getByText('2 selecionada(s)')).toBeInTheDocument();
    rerender(<TelaValidar guildaId="souza" fila={[cartaoFrase]} validadas={[]} acoes={acoes} />);
    expect(screen.getByText('1 selecionada(s)')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Aprovar selecionadas (Theo 1)' })).toBeInTheDocument();
  });

  test('sair da tela envia o que estava pendente', async () => {
    const acoes = acoesFalsas();
    const { unmount } = render(<TelaValidar guildaId="souza" fila={[cartaoFoto]} validadas={[]} acoes={acoes} />);
    const cartao = within(fila()).getByRole('article', { name: 'Arrumar a cama' });
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    await user.click(within(cartao).getByRole('button', { name: 'Aprovar' }));
    unmount();
    expect(acoes.aprovar).toHaveBeenCalledExactlyOnceWith('o1', null);
  });

  test('vazio: nada para validar e link para Missões', async () => {
    const { container } = render(<TelaValidar guildaId="souza" fila={[]} validadas={[]} acoes={acoesFalsas()} />);
    expect(screen.getByRole('heading', { name: 'Nada para validar ainda' })).toBeInTheDocument();
    expect(screen.getByText(/Missões “conta na hora” não passam por aqui\./)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Criar a primeira missão ›' })).toHaveAttribute('href', '/g/souza/missoes');
    expect(await axe(container)).toHaveNoViolations();
  });

  test('fila vazia mas com validadas hoje mostra as validadas', () => {
    render(<TelaValidar guildaId="souza" fila={[]} validadas={[validadaMinha]} acoes={acoesFalsas()} />);
    expect(screen.queryByText('Nada para validar ainda')).not.toBeInTheDocument();
    expect(screen.getByText('Validadas hoje (1)')).toBeInTheDocument();
  });
});

describe('abas de pedidos e sugestões', () => {
  const tudo = (acoes: ReturnType<typeof acoesFalsas>, aba: 'missoes' | 'loja' | 'sugestoes' = 'loja') => (
    <TelaValidar
      guildaId="souza"
      aba={aba}
      fila={[cartaoFoto, cartaoFrase]}
      validadas={[]}
      pedidos={[pedidoLia, pedidoTheo]}
      resolvidos={resolvidos}
      sugestoes={[sugestaoLia]}
      respondidas={[]}
      acoes={acoes}
    />
  );
  const aba = (nome: RegExp) => screen.getByRole('tab', { name: nome });

  test('três abas com os números e só o painel da aba atual', async () => {
    const { container } = render(tudo(acoesFalsas()));
    expect(screen.getAllByRole('tab').map((t) => t.textContent)).toEqual(['Missões2', 'Pedidos da loja2', 'Sugestões1']);
    expect(aba(/Pedidos da loja/)).toHaveAttribute('aria-selected', 'true');
    expect(screen.getByRole('tabpanel')).toHaveAccessibleName(/Pedidos da loja/);
    expect(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).toBeInTheDocument();
    expect(screen.queryByRole('article', { name: 'Arrumar a cama' })).not.toBeInTheDocument();
    expect(screen.getByText('Resolvidos hoje (2)')).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
  });

  test('aba sem nada esperando não mostra número', () => {
    render(<TelaValidar guildaId="souza" aba="loja" fila={[]} validadas={[]} pedidos={[]} resolvidos={[]} sugestoes={[]} respondidas={[]} acoes={acoesFalsas()} />);
    expect(screen.getAllByRole('tab').map((t) => t.textContent)).toEqual(['Missões', 'Pedidos da loja', 'Sugestões']);
    expect(screen.getByText('Nenhum pedido esperando.')).toBeInTheDocument();
  });

  test('trocar de aba muda o painel e o endereço', async () => {
    const replace = vi.spyOn(window.history, 'replaceState');
    render(tudo(acoesFalsas()));
    await user.click(aba(/Sugestões/));
    expect(aba(/Sugestões/)).toHaveAttribute('aria-selected', 'true');
    expect(screen.getByRole('article', { name: 'Regar as plantas' })).toBeInTheDocument();
    expect(replace).toHaveBeenLastCalledWith(null, '', '?aba=sugestoes');
  });

  test('setas movem entre as abas', async () => {
    render(tudo(acoesFalsas()));
    aba(/Pedidos da loja/).focus();
    await user.keyboard('{ArrowRight}');
    expect(aba(/Sugestões/)).toHaveFocus();
    await user.keyboard('{ArrowRight}');
    expect(aba(/Missões/)).toHaveFocus();
    await user.keyboard('{ArrowLeft}');
    expect(aba(/Sugestões/)).toHaveFocus();
  });

  test('entregar tira o cartão, mostra o aviso e só envia em 5 s; Desfazer cancela', async () => {
    const acoes = acoesFalsas();
    render(tudo(acoes));
    const cartao = screen.getByRole('article', { name: 'Sorvete no fim de semana' });
    await user.click(within(cartao).getByRole('button', { name: 'Marcar como entregue' }));
    expect(screen.queryByRole('article', { name: 'Sorvete no fim de semana' })).not.toBeInTheDocument();
    expect(screen.getByRole('status')).toHaveTextContent('Pedido entregue');
    expect(aba(/Pedidos da loja/).textContent).toBe('Pedidos da loja1');
    await user.click(screen.getByRole('button', { name: 'Desfazer' }));
    expect(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).toBeInTheDocument();
    await avancar(6000);
    expect(acoes.entregar).not.toHaveBeenCalled();
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    await avancar(5100);
    expect(acoes.entregar).toHaveBeenCalledExactlyOnceWith('p1');
  });

  test('recusar envia o recado depois de 5 s', async () => {
    const acoes = acoesFalsas();
    render(tudo(acoes));
    const cartao = screen.getByRole('article', { name: 'Sorvete no fim de semana' });
    await user.click(within(cartao).getByRole('button', { name: 'Recusar com recado' }));
    await user.type(within(cartao).getByLabelText('Recado para Lia (obrigatório)'), 'Hoje não');
    await user.click(within(cartao).getByRole('button', { name: 'Recusar e devolver as moedas' }));
    expect(screen.getByRole('status')).toHaveTextContent('Pedido recusado');
    await avancar(5100);
    expect(acoes.recusar).toHaveBeenCalledExactlyOnceWith('p1', 'Hoje não');
  });

  test('aprovar sugestão e fica para outra vez', async () => {
    const acoes = acoesFalsas();
    const { rerender } = render(tudo(acoes, 'sugestoes'));
    await user.click(within(screen.getByRole('article', { name: 'Regar as plantas' })).getByRole('button', { name: 'Aprovar missão' }));
    expect(screen.getByRole('status')).toHaveTextContent('Sugestão aprovada');
    await avancar(5100);
    expect(acoes.aprovarSugestao).toHaveBeenCalledExactlyOnceWith('s1', { dificuldade: 'media', moedas: 10, data: '2026-12-29', periodo: 'tarde', recado: null });
    rerender(
      <TelaValidar guildaId="souza" aba="sugestoes" fila={[]} validadas={[]} pedidos={[]} resolvidos={[]} sugestoes={[{ ...sugestaoLia, id: 's2' }]} respondidas={[]} acoes={acoes} />,
    );
    await user.click(screen.getByRole('button', { name: 'Fica para outra vez' }));
    expect(screen.getByRole('status')).toHaveTextContent('Sugestão para outra vez');
    await avancar(5100);
    expect(acoes.paraDepois).toHaveBeenCalledExactlyOnceWith('s2', null);
  });

  test('pedido já resolvido aparece no alerta', async () => {
    const acoes = acoesFalsas();
    acoes.entregar.mockResolvedValue(PEDIDO_JA_RESOLVIDO);
    render(tudo(acoes));
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    await avancar(5100);
    expect(await screen.findByRole('alert')).toHaveTextContent(PEDIDO_JA_RESOLVIDO);
  });

  test('trocar de aba com um Desfazer pendente envia na hora, uma vez só', async () => {
    const acoes = acoesFalsas();
    render(tudo(acoes));
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    await user.click(aba(/Missões/));
    expect(acoes.entregar).toHaveBeenCalledExactlyOnceWith('p1');
    expect(screen.queryByRole('button', { name: 'Desfazer' })).not.toBeInTheDocument();
    await avancar(6000);
    expect(acoes.entregar).toHaveBeenCalledOnce();
  });

  test('falha de rede devolve o cartão do pedido e avisa', async () => {
    const acoes = acoesFalsas();
    acoes.entregar.mockRejectedValue(new Error('Failed to fetch'));
    render(tudo(acoes));
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    await avancar(5100);
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível salvar agora. Tente de novo.');
    expect(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).toBeInTheDocument();
  });

  test('depois de entregar, o foco vai para o próximo pedido', async () => {
    render(tudo(acoesFalsas()));
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    expect(document.activeElement).toBe(screen.getByRole('article', { name: 'Chamar um amigo pra dormir' }));
  });

  test('entregar o único pedido leva o foco ao aviso de lista vazia', async () => {
    render(<TelaValidar guildaId="souza" aba="loja" fila={[]} validadas={[]} pedidos={[pedidoLia]} resolvidos={[]} sugestoes={[]} respondidas={[]} acoes={acoesFalsas()} />);
    await user.click(within(screen.getByRole('article', { name: 'Sorvete no fim de semana' })).getByRole('button', { name: 'Marcar como entregue' }));
    expect(document.activeElement).toBe(screen.getByText('Nenhum pedido esperando.'));
  });

  test('responder a única sugestão leva o foco ao aviso de lista vazia', async () => {
    render(<TelaValidar guildaId="souza" aba="sugestoes" fila={[]} validadas={[]} pedidos={[]} resolvidos={[]} sugestoes={[sugestaoLia]} respondidas={[]} acoes={acoesFalsas()} />);
    await user.click(screen.getByRole('button', { name: 'Fica para outra vez' }));
    expect(document.activeElement).toBe(screen.getByText('Nenhuma sugestão esperando.'));
  });

  test('Desfazer devolve a sugestão com as escolhas feitas', async () => {
    const acoes = acoesFalsas();
    render(tudo(acoes, 'sugestoes'));
    const cartao = () => screen.getByRole('article', { name: 'Regar as plantas' });
    await user.click(within(cartao()).getByRole('button', { name: 'Difícil · 20 XP' }));
    const moedas = within(cartao()).getByLabelText('Moedas');
    await user.clear(moedas);
    await user.type(moedas, '15');
    await user.click(within(cartao()).getByRole('button', { name: 'Sábado' }));
    await user.click(within(cartao()).getByRole('button', { name: 'Noite' }));
    await user.type(within(cartao()).getByLabelText(/Recado para Lia/), 'Adorei');
    await user.click(within(cartao()).getByRole('button', { name: 'Aprovar missão' }));
    await user.click(screen.getByRole('button', { name: 'Desfazer' }));
    expect(within(cartao()).getByRole('button', { name: 'Difícil · 20 XP' })).toHaveAttribute('aria-pressed', 'true');
    expect(within(cartao()).getByLabelText('Moedas')).toHaveValue(15);
    expect(within(cartao()).getByRole('button', { name: 'Sábado' })).toHaveAttribute('aria-pressed', 'true');
    expect(within(cartao()).getByRole('button', { name: 'Noite' })).toHaveAttribute('aria-pressed', 'true');
    expect(within(cartao()).getByLabelText(/Recado para Lia/)).toHaveValue('Adorei');
    await avancar(6000);
    expect(acoes.aprovarSugestao).not.toHaveBeenCalled();
  });

  test('Desfazer a recusa devolve o pedido com o recado aberto', async () => {
    render(tudo(acoesFalsas()));
    const cartao = () => screen.getByRole('article', { name: 'Sorvete no fim de semana' });
    await user.click(within(cartao()).getByRole('button', { name: 'Recusar com recado' }));
    await user.type(within(cartao()).getByLabelText('Recado para Lia (obrigatório)'), 'Hoje não');
    await user.click(within(cartao()).getByRole('button', { name: 'Recusar e devolver as moedas' }));
    await user.click(screen.getByRole('button', { name: 'Desfazer' }));
    expect(within(cartao()).getByLabelText('Recado para Lia (obrigatório)')).toHaveValue('Hoje não');
  });
});
