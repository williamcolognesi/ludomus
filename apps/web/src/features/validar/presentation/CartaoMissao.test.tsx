import { fireEvent, render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { axe } from 'jest-axe';
import { describe, expect, test, vi } from 'vitest';
import { CartaoMissao } from './CartaoMissao';
import { cartaoExpirado, cartaoFoto, cartaoFrase } from './fixtures';

const props = { selecionado: false, onSelecionar: vi.fn(), onAprovar: vi.fn(), onDevolver: vi.fn() };

describe('CartaoMissao', () => {
  test('mostra jogador, envio, pontos e a foto com o aviso', async () => {
    const { container } = render(<CartaoMissao cartao={cartaoFoto} {...props} />);
    expect(screen.getByText('Lia')).toBeInTheDocument();
    expect(screen.getByText('Foto · hoje, 10:12')).toBeInTheDocument();
    expect(screen.getByRole('heading', { name: 'Arrumar a cama' })).toBeInTheDocument();
    expect(screen.getByText('Organização · +15 XP · +10 moedas')).toBeInTheDocument();
    expect(screen.getByRole('img', { name: 'Foto enviada por Lia: Arrumar a cama' })).toHaveAttribute('src', 'https://assinado/foto.jpg');
    expect(screen.getByText('A foto é apagada depois que você aprovar ou devolver.')).toBeInTheDocument();
    expect(screen.getByRole('checkbox', { name: 'Selecionar Arrumar a cama, de Lia' })).not.toBeChecked();
    expect(await axe(container)).toHaveNoViolations();
  });

  test('áudio tem player e aviso próprio', () => {
    render(<CartaoMissao cartao={{ ...cartaoFoto, prova: 'Áudio', provaTipo: 'audio', provaUrl: 'https://assinado/a.m4a' }} {...props} />);
    expect(screen.getByLabelText('Áudio enviado por Lia: Arrumar a cama')).toHaveAttribute('src', 'https://assinado/a.m4a');
    expect(screen.getByText('Ouça antes de confirmar: o áudio é apagado depois que você aprovar ou devolver.')).toBeInTheDocument();
  });

  test('frase aparece entre aspas', () => {
    render(<CartaoMissao cartao={cartaoFrase} {...props} />);
    expect(screen.getByText('“O garoto descobre que o mapa era do avô dele.”')).toBeInTheDocument();
  });

  test('prova expirada mostra o aviso e não pode ser selecionada', () => {
    render(<CartaoMissao cartao={cartaoExpirado} {...props} />);
    expect(
      screen.getByText('A prova expirou. Para proteger a privacidade do jogador, fotos e áudios são apagados depois de 7 dias sem resposta. Ainda dá para aprovar ou devolver.'),
    ).toBeInTheDocument();
    expect(screen.queryByRole('checkbox')).not.toBeInTheDocument();
  });

  test('nota de ajuda', () => {
    render(<CartaoMissao cartao={{ ...cartaoFoto, notaAjuda: 'Pediu ajuda e depois terminou. Não muda nada nos pontos.' }} {...props} />);
    expect(screen.getByText('Pediu ajuda e depois terminou. Não muda nada nos pontos.')).toBeInTheDocument();
  });

  test('devolver exige recado', async () => {
    const onDevolver = vi.fn();
    render(<CartaoMissao cartao={cartaoFoto} {...props} onDevolver={onDevolver} />);
    await userEvent.click(screen.getByRole('button', { name: 'Devolver com recado' }));
    await userEvent.click(screen.getByRole('button', { name: 'Devolver' }));
    expect(screen.getByRole('alert')).toHaveTextContent('Escreva um recado de 2 a 280 letras.');
    expect(onDevolver).not.toHaveBeenCalled();
    await userEvent.type(screen.getByLabelText('Recado para o jogador'), 'Faltou o travesseiro');
    await userEvent.click(screen.getByRole('button', { name: 'Devolver' }));
    expect(onDevolver).toHaveBeenCalledWith('Faltou o travesseiro');
  });

  test('aprovar com recado opcional', async () => {
    const onAprovar = vi.fn();
    const { container } = render(<CartaoMissao cartao={cartaoFoto} {...props} onAprovar={onAprovar} />);
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar' }));
    expect(screen.getByLabelText('Recado de parabéns (opcional)')).toBeInTheDocument();
    expect(await axe(container)).toHaveNoViolations();
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar' }));
    expect(onAprovar).toHaveBeenCalledWith(null);
  });

  test('aprovar com recado escrito', async () => {
    const onAprovar = vi.fn();
    render(<CartaoMissao cartao={cartaoFoto} {...props} onAprovar={onAprovar} />);
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar' }));
    await userEvent.type(screen.getByLabelText('Recado de parabéns (opcional)'), ' Capricho! ');
    await userEvent.click(screen.getByRole('button', { name: 'Aprovar' }));
    expect(onAprovar).toHaveBeenCalledWith('Capricho!');
  });

  test('Cancelar fecha o recado', async () => {
    render(<CartaoMissao cartao={cartaoFoto} {...props} />);
    await userEvent.click(screen.getByRole('button', { name: 'Devolver com recado' }));
    await userEvent.click(screen.getByRole('button', { name: 'Cancelar' }));
    expect(screen.queryByLabelText('Recado para o jogador')).not.toBeInTheDocument();
  });

  test('foto que não carrega vira aviso, sem imagem quebrada', () => {
    render(<CartaoMissao cartao={cartaoFoto} {...props} />);
    fireEvent.error(screen.getByRole('img', { name: 'Foto enviada por Lia: Arrumar a cama' }));
    expect(screen.queryByRole('img')).not.toBeInTheDocument();
    expect(screen.getByText('Não foi possível mostrar a foto agora.')).toBeInTheDocument();
  });

  test('foto ou áudio sem link explica o motivo', () => {
    const { rerender } = render(<CartaoMissao cartao={{ ...cartaoFoto, provaUrl: null, provaTipo: null, provaIndisponivel: 'foto' }} {...props} />);
    expect(screen.getByText('Não foi possível mostrar a foto agora.')).toBeInTheDocument();
    rerender(<CartaoMissao cartao={{ ...cartaoFoto, prova: 'Áudio', provaUrl: null, provaTipo: null, provaIndisponivel: 'audio' }} {...props} />);
    expect(screen.getByText('Não foi possível tocar o áudio agora.')).toBeInTheDocument();
  });

  test('áudio que não carrega vira aviso', () => {
    render(<CartaoMissao cartao={{ ...cartaoFoto, prova: 'Áudio', provaTipo: 'audio', provaUrl: 'https://assinado/a.m4a' }} {...props} />);
    fireEvent.error(screen.getByLabelText('Áudio enviado por Lia: Arrumar a cama'));
    expect(screen.getByText('Não foi possível tocar o áudio agora.')).toBeInTheDocument();
  });
});
