import { describe, expect, test } from 'vitest';
import type { RepositorioValidar } from './repositorio';
import { ErroDoBanco, type OcorrenciaEsperando, type OcorrenciaValidada } from './tipos';
import { aprovarLote, carregarValidar, validarRecado } from './validar';

const agora = new Date('2026-12-29T15:00:00Z');

const base: OcorrenciaEsperando = {
  id: 'o1',
  titulo: 'Arrumar a cama',
  jogadorNome: 'Lia',
  faixa: '6_8',
  habilidade: { kid: 'Organização', teen: 'Ordem' },
  confirmacao: 'foto',
  xp: 15,
  moedas: 10,
  autonomia: false,
  feitaEm: new Date('2026-12-29T13:12:00Z'),
  frase: null,
  provaCaminho: 'g/o1/foto.jpg',
  provaExpirou: false,
  ajuda: null,
};

class RepoFalso implements RepositorioValidar {
  desde: Date | null = null;
  aprovados: string[] = [];
  constructor(
    private lista: OcorrenciaEsperando[] = [],
    private validadas: OcorrenciaValidada[] = [],
    private falhaEm: string | null = null,
  ) {}
  async esperando() {
    return this.lista;
  }
  async validadasDesde(_: string, desde: Date) {
    this.desde = desde;
    return this.validadas;
  }
  async linkDaProva(caminho: string) {
    return caminho === 'apagada' ? null : `https://assinado/${caminho}`;
  }
  async aprovar(id: string) {
    if (id === this.falhaEm) throw new ErroDoBanco('Essa missão já foi confirmada.');
    this.aprovados.push(id);
  }
  async devolver() {}
  async elogiar() {}
}

describe('carregarValidar · fila', () => {
  test('ordena pela hora de envio e monta o cartão com a prova', async () => {
    const theo: OcorrenciaEsperando = {
      ...base,
      id: 'o2',
      titulo: 'Ler 10 páginas',
      jogadorNome: 'Theo',
      faixa: '11_13',
      habilidade: { kid: 'Estudos', teen: 'Intelecto' },
      confirmacao: 'frase',
      frase: 'O garoto descobre o mapa.',
      provaCaminho: null,
      feitaEm: new Date('2026-12-29T12:40:00Z'),
    };
    const { fila } = await carregarValidar(new RepoFalso([base, theo]), 'g', 'ana', agora);
    expect(fila.map((c) => c.id)).toEqual(['o2', 'o1']);
    expect(fila[0]).toMatchObject({ jogador: 'Theo', kid: false, habilidade: 'Intelecto', prova: 'Frase', frase: 'O garoto descobre o mapa.', provaUrl: null, provaTipo: null });
    expect(fila[1]).toEqual({
      id: 'o1',
      titulo: 'Arrumar a cama',
      jogador: 'Lia',
      kid: true,
      habilidade: 'Organização',
      quando: 'hoje, 10:12',
      prova: 'Foto',
      pontos: '+15 XP · +10 moedas',
      frase: null,
      provaUrl: 'https://assinado/g/o1/foto.jpg',
      provaTipo: 'foto',
      provaExpirou: false,
      notaAjuda: null,
      selecionavel: true,
    });
  });

  test('prova que não gera link não quebra o cartão', async () => {
    const { fila } = await carregarValidar(new RepoFalso([{ ...base, provaCaminho: 'apagada' }]), 'g', 'ana', agora);
    expect(fila[0]).toMatchObject({ provaUrl: null, provaTipo: null, selecionavel: true });
  });

  test('prova expirada fica fora da seleção e sem link', async () => {
    const { fila } = await carregarValidar(new RepoFalso([{ ...base, provaCaminho: null, provaExpirou: true }]), 'g', 'ana', agora);
    expect(fila[0]).toMatchObject({ provaExpirou: true, provaUrl: null, selecionavel: false });
  });

  test('autonomia mostra só o XP; ajuda vira nota; áudio vira tipo audio', async () => {
    const { fila } = await carregarValidar(
      new RepoFalso([{ ...base, confirmacao: 'audio', autonomia: true, xp: 20, ajuda: { etapa: 2, motivo: 'Não sei' } }]),
      'g',
      'ana',
      agora,
    );
    expect(fila[0]).toMatchObject({
      pontos: '+20 XP',
      prova: 'Áudio',
      provaTipo: 'audio',
      notaAjuda: 'Pediu ajuda na etapa 2 (“Não sei”) e depois terminou. Não muda nada nos pontos.',
    });
  });
});

describe('carregarValidar · validadas hoje', () => {
  const v = (x: Partial<OcorrenciaValidada>): OcorrenciaValidada => ({
    id: 'v',
    titulo: 'Arrumar a cama',
    jogadorNome: 'Lia',
    faixa: '6_8',
    status: 'concluida',
    quando: new Date('2026-12-29T13:30:00Z'),
    porId: 'ana',
    porNome: 'Ana',
    recadoAprovacao: null,
    ...x,
  });

  test('quem validou, recado e elogio, da mais recente para a mais antiga', async () => {
    const repo = new RepoFalso([], [
      v({ id: 'devolvida', status: 'devolvida', quando: new Date('2026-12-29T12:15:00Z') }),
      v({ id: 'minha', quando: new Date('2026-12-29T13:30:00Z') }),
      v({ id: 'carlos', jogadorNome: 'Theo', faixa: '11_13', porId: 'carlos', porNome: 'Carlos', recadoAprovacao: 'Arrasou!', quando: new Date('2026-12-29T13:20:00Z') }),
    ]);
    const { validadas } = await carregarValidar(repo, 'g', 'ana', agora);
    expect(repo.desde?.toISOString()).toBe('2026-12-29T03:00:00.000Z');
    expect(validadas).toEqual([
      { id: 'minha', titulo: 'Arrumar a cama', jogador: 'Lia', kid: true, linha: 'Aprovada por você · 10:30', recado: null, podeElogiar: true },
      { id: 'carlos', titulo: 'Arrumar a cama', jogador: 'Theo', kid: false, linha: 'Aprovada por Carlos · 10:20', recado: 'Arrasou!', podeElogiar: false },
      { id: 'devolvida', titulo: 'Arrumar a cama', jogador: 'Lia', kid: true, linha: 'Devolvida por você · 09:15', recado: null, podeElogiar: false },
    ]);
  });
});

test('aprovarLote segue depois de uma falha e devolve a mensagem', async () => {
  const repo = new RepoFalso([], [], 'b');
  expect(await aprovarLote(repo, ['a', 'b', 'c'])).toEqual(['Essa missão já foi confirmada.']);
  expect(repo.aprovados).toEqual(['a', 'c']);
});

test('aprovarLote com erro desconhecido usa a mensagem padrão', async () => {
  const repo = new RepoFalso();
  repo.aprovar = async () => {
    throw new Error('rede');
  };
  expect(await aprovarLote(repo, ['a'])).toEqual(['Não foi possível salvar agora. Tente de novo.']);
});

test('validarRecado', () => {
  expect(validarRecado(' a ', true)).toBe('Escreva um recado de 2 a 280 letras.');
  expect(validarRecado('', true)).toBe('Escreva um recado de 2 a 280 letras.');
  expect(validarRecado('Faltou o travesseiro', true)).toBeNull();
  expect(validarRecado('x'.repeat(281), true)).toBe('Escreva um recado de 2 a 280 letras.');
  expect(validarRecado('', false)).toBeNull();
  expect(validarRecado('x'.repeat(281), false)).toBe('O recado pode ter até 280 letras.');
});
