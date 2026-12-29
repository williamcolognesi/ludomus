import { describe, expect, test } from 'vitest';
import { carregarPainel } from './painel';
import type { AlertasDaGuilda, RepositorioGuilda } from './repositorio';

class RepositorioFalso implements RepositorioGuilda {
  chamadas: string[] = [];
  constructor(
    private validar: number | Error = 3,
    private dadosAlertas: AlertasDaGuilda | Error = { precisa: [{}], saber: [{ novo: true }, { novo: false }] },
  ) {}
  async minhasGuildas() {
    return [
      { id: 'souza', nome: 'Guilda Souza' },
      { id: 'casa-vo', nome: 'Casa da Vó' },
    ];
  }
  async jogadores(id: string) {
    this.chamadas.push(`jogadores:${id}`);
    return [];
  }
  async contarValidar(id: string) {
    this.chamadas.push(`validar:${id}`);
    if (this.validar instanceof Error) throw this.validar;
    return this.validar;
  }
  async alertas(id: string) {
    this.chamadas.push(`alertas:${id}`);
    if (this.dadosAlertas instanceof Error) throw this.dadosAlertas;
    return this.dadosAlertas;
  }
}

describe('carregarPainel', () => {
  test('guilda que não é do Guardião devolve null sem buscar nada dela', async () => {
    const repo = new RepositorioFalso();
    expect(await carregarPainel(repo, 'martins')).toBeNull();
    expect(repo.chamadas).toEqual([]);
  });

  test('soma Precisa de você com os novos de Para saber', async () => {
    const painel = await carregarPainel(new RepositorioFalso(), 'souza');
    expect(painel).toEqual({
      guilda: { id: 'souza', nome: 'Guilda Souza' },
      guildas: [
        { id: 'casa-vo', nome: 'Casa da Vó' },
        { id: 'souza', nome: 'Guilda Souza' },
      ],
      contadores: { validar: 3, alertas: 2 },
    });
  });

  test('sem nada esperando, contadores zerados', async () => {
    const painel = await carregarPainel(new RepositorioFalso(0, { precisa: [], saber: [] }), 'souza');
    expect(painel?.contadores).toEqual({ validar: 0, alertas: 0 });
  });

  test('falha num contador não derruba o painel: o número fica de fora', async () => {
    const semAlertas = await carregarPainel(new RepositorioFalso(3, new Error('rede')), 'souza');
    expect(semAlertas?.contadores).toEqual({ validar: 3, alertas: null });
    const semValidar = await carregarPainel(new RepositorioFalso(new Error('rede')), 'souza');
    expect(semValidar?.contadores).toEqual({ validar: null, alertas: 2 });
  });
});
