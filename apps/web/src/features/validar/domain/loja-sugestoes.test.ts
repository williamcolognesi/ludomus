import { describe, expect, test } from 'vitest';
import {
  abaDoParametro,
  aprovarSugestao,
  carregarLoja,
  carregarSugestoes,
  entregar,
  PEDIDO_JA_RESOLVIDO,
  paraDepois,
  recusar,
  validarMoedas,
} from './loja-sugestoes';
import type { ParametrosSugestao, RepositorioLoja, RepositorioSugestoes } from './repositorio';
import { ErroDoBanco, type PedidoEsperando, type PedidoResolvido, type SugestaoEsperando, type SugestaoRespondida } from './tipos';
import { MENSAGEM_PADRAO } from './validar';

const agora = new Date('2026-12-29T15:00:00Z'); // terça, 12:00 em São Paulo
const ANA = 'ana';

const pedido: PedidoEsperando = {
  id: 'p1',
  titulo: 'Sorvete no fim de semana',
  jogadorNome: 'Lia',
  faixa: '6_8',
  preco: 120,
  pedidoEm: new Date('2026-12-29T14:05:00Z'),
};

const resolvido = (r: Partial<PedidoResolvido>): PedidoResolvido => ({
  id: 'r',
  titulo: 'Item',
  jogadorNome: 'Lia',
  faixa: '6_8',
  preco: 120,
  status: 'entregue',
  quando: new Date('2026-12-29T13:30:00Z'),
  porId: ANA,
  porNome: 'Ana',
  recado: null,
  ...r,
});

const sugestao: SugestaoEsperando = {
  id: 's1',
  titulo: 'Regar as plantas',
  jogadorNome: 'Lia',
  faixa: '6_8',
  habilidade: { kid: 'Cuidado', teen: 'Vigor' },
  quando: 'hoje',
  criadaEm: new Date('2026-12-28T13:00:00Z'),
};

type Falha = { erro?: unknown; resolvido?: boolean };

class RepoFalso implements RepositorioLoja, RepositorioSugestoes {
  chamadas: unknown[][] = [];
  desde: Date | null = null;
  constructor(
    private dados: {
      pedidos?: PedidoEsperando[];
      resolvidos?: PedidoResolvido[];
      sugestoes?: SugestaoEsperando[];
      respondidas?: SugestaoRespondida[];
    } = {},
    private falha: Falha = {},
  ) {}
  private agir(...args: unknown[]) {
    this.chamadas.push(args);
    if (this.falha.erro) throw this.falha.erro;
  }
  async pedidosEsperando() {
    return this.dados.pedidos ?? [];
  }
  async pedidosResolvidosDesde(_: string, desde: Date) {
    this.desde = desde;
    return this.dados.resolvidos ?? [];
  }
  async sugestoesEsperando() {
    return this.dados.sugestoes ?? [];
  }
  async sugestoesRespondidasDesde(_: string, desde: Date) {
    this.desde = desde;
    return this.dados.respondidas ?? [];
  }
  async entregar(id: string) {
    this.agir('entregar', id);
    return { jaEstavaResolvido: !!this.falha.resolvido };
  }
  async recusar(id: string, recado: string) {
    this.agir('recusar', id, recado);
    return { jaEstavaResolvido: !!this.falha.resolvido };
  }
  async aprovarSugestao(id: string, p: ParametrosSugestao) {
    this.agir('aprovarSugestao', id, p);
  }
  async paraDepois(id: string, recado: string | null) {
    this.agir('paraDepois', id, recado);
  }
}

describe('carregarLoja', () => {
  test('cartão do pedido com o texto da troca', async () => {
    const { pedidos } = await carregarLoja(new RepoFalso({ pedidos: [pedido] }), 'g', ANA, agora);
    expect(pedidos).toEqual([
      {
        id: 'p1',
        titulo: 'Sorvete no fim de semana',
        jogador: 'Lia',
        kid: true,
        preco: 120,
        texto: 'Trocou 120 moedas hoje, 11:05. As moedas já foram descontadas. Enquanto espera, Lia pode cancelar pelo app.',
      },
    ]);
  });

  test('pedido de 1 moeda no singular', async () => {
    const { pedidos } = await carregarLoja(new RepoFalso({ pedidos: [{ ...pedido, preco: 1 }] }), 'g', ANA, agora);
    expect(pedidos[0].texto).toMatch(/^Trocou 1 moeda hoje/);
  });

  test('mais antigo primeiro', async () => {
    const antigo = { ...pedido, id: 'p0', pedidoEm: new Date('2026-12-27T10:00:00Z') };
    const { pedidos } = await carregarLoja(new RepoFalso({ pedidos: [pedido, antigo] }), 'g', ANA, agora);
    expect(pedidos.map((p) => p.id)).toEqual(['p0', 'p1']);
  });

  test('resolvidos de hoje, mais recentes primeiro, com quem resolveu', async () => {
    const repo = new RepoFalso({
      resolvidos: [
        resolvido({ id: 'a', status: 'entregue', quando: new Date('2026-12-29T13:30:00Z') }),
        resolvido({
          id: 'b',
          status: 'recusado',
          porId: 'carlos',
          porNome: 'Carlos',
          recado: 'Vamos combinar esse juntos primeiro.',
          quando: new Date('2026-12-29T14:00:00Z'),
        }),
        resolvido({ id: 'c', status: 'cancelado', jogadorNome: 'Theo', faixa: '11_13', preco: 250, porId: null, porNome: null, quando: new Date('2026-12-29T12:15:00Z') }),
        resolvido({ id: 'd', status: 'entregue', porId: 'x', porNome: null, quando: new Date('2026-12-29T11:00:00Z') }),
      ],
    });
    const { resolvidos } = await carregarLoja(repo, 'g', ANA, agora);
    expect(repo.desde?.toISOString()).toBe('2026-12-29T03:00:00.000Z');
    expect(resolvidos.map((r) => [r.id, r.linha])).toEqual([
      ['b', 'Recusado por Carlos · 120 moedas devolvidas · “Vamos combinar esse juntos primeiro.”'],
      ['a', 'Entregue por você · 10:30'],
      ['c', 'Theo cancelou · 250 moedas devolvidas · 09:15'],
      ['d', 'Entregue por um Guardião · 08:00'],
    ]);
    expect(resolvidos[2].kid).toBe(false);
  });
});

describe('carregarSugestoes', () => {
  test('linha com quando sugeriu, habilidade da faixa e o pedido do jogador', async () => {
    const { sugestoes } = await carregarSugestoes(new RepoFalso({ sugestoes: [sugestao] }), 'g', ANA, agora);
    expect(sugestoes[0]).toMatchObject({
      id: 's1',
      titulo: 'Regar as plantas',
      jogador: 'Lia',
      kid: true,
      linha: 'Sugerida ontem · Cuidado · para hoje',
      diaPadrao: '2026-12-29',
    });
    expect(sugestoes[0].dias.map((d) => d.rotulo)).toEqual(['Hoje', 'Amanhã', 'Sábado']);
  });

  test('teen, para esta semana, sem habilidade', async () => {
    const { sugestoes } = await carregarSugestoes(
      new RepoFalso({
        sugestoes: [
          { ...sugestao, id: 'a', faixa: '11_13', quando: 'amanha' },
          { ...sugestao, id: 'b', quando: 'semana', habilidade: null, criadaEm: new Date('2026-12-29T13:00:00Z') },
        ],
      }),
      'g',
      ANA,
      agora,
    );
    expect(sugestoes.map((s) => [s.linha, s.diaPadrao])).toEqual([
      ['Sugerida ontem · Vigor · para amanhã', '2026-12-30'],
      ['Sugerida hoje · para esta semana', '2027-01-02'],
    ]);
  });

  test('respondidas de hoje', async () => {
    const repo = new RepoFalso({
      respondidas: [
        { id: 'a', titulo: 'Regar', jogadorNome: 'Lia', faixa: '6_8', status: 'virou_missao', quando: new Date('2026-12-29T13:00:00Z'), porId: ANA, porNome: 'Ana' },
        { id: 'b', titulo: 'Violão', jogadorNome: 'Theo', faixa: '11_13', status: 'para_depois', quando: new Date('2026-12-29T14:00:00Z'), porId: 'c', porNome: 'Carlos' },
      ],
    });
    const { respondidas } = await carregarSugestoes(repo, 'g', ANA, agora);
    expect(repo.desde?.toISOString()).toBe('2026-12-29T03:00:00.000Z');
    expect(respondidas.map((r) => [r.id, r.linha])).toEqual([
      ['b', 'Ficou para outra vez · por Carlos'],
      ['a', 'Virou missão · por você'],
    ]);
  });
});

describe('ações', () => {
  const p: ParametrosSugestao = { dificuldade: 'media', moedas: 10, data: '2026-12-29', periodo: 'tarde', recado: null };

  test('entregar e recusar: ok, já resolvido, erro do banco e erro qualquer', async () => {
    expect(await entregar(new RepoFalso(), 'p1')).toBeNull();
    expect(await entregar(new RepoFalso({}, { resolvido: true }), 'p1')).toBe(PEDIDO_JA_RESOLVIDO);
    expect(await recusar(new RepoFalso({}, { resolvido: true }), 'p1', 'Hoje não')).toBe(PEDIDO_JA_RESOLVIDO);
    expect(await recusar(new RepoFalso({}, { erro: new ErroDoBanco('Escreva um recado.') }), 'p1', 'x')).toBe('Escreva um recado.');
    expect(await entregar(new RepoFalso({}, { erro: new Error('rede') }), 'p1')).toBe(MENSAGEM_PADRAO);
  });

  test('recusar manda o recado', async () => {
    const repo = new RepoFalso();
    await recusar(repo, 'p1', 'Hoje não');
    expect(repo.chamadas).toEqual([['recusar', 'p1', 'Hoje não']]);
  });

  test('aprovar sugestão e fica para outra vez', async () => {
    const repo = new RepoFalso();
    expect(await aprovarSugestao(repo, 's1', p)).toBeNull();
    expect(await paraDepois(repo, 's1', null)).toBeNull();
    expect(repo.chamadas).toEqual([
      ['aprovarSugestao', 's1', p],
      ['paraDepois', 's1', null],
    ]);
    expect(await aprovarSugestao(new RepoFalso({}, { erro: new ErroDoBanco('As moedas vão de 0 a 1000.') }), 's1', p)).toBe(
      'As moedas vão de 0 a 1000.',
    );
    expect(await paraDepois(new RepoFalso({}, { erro: new Error('rede') }), 's1', null)).toBe(MENSAGEM_PADRAO);
  });
});

test.each(['', ' ', '-1', '2.5', '1001', 'abc'])('moedas inválidas: %j', (v) => {
  expect(validarMoedas(v)).toBe('As moedas vão de 0 a 1000.');
});

test.each(['0', '10', '1000'])('moedas válidas: %s', (v) => {
  expect(validarMoedas(v)).toBeNull();
});

test.each([
  [undefined, 'missoes'],
  ['x', 'missoes'],
  ['loja', 'loja'],
  ['sugestoes', 'sugestoes'],
  [['loja'], 'loja'],
] as const)('abaDoParametro(%j) → %s', (v, esperado) => {
  expect(abaDoParametro(v as string | string[] | undefined)).toBe(esperado);
});
