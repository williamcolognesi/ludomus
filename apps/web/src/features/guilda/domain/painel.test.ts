import { describe, expect, test } from 'vitest';
import { carregarPainel } from './painel';
import type { AlertasDaGuilda, RepositorioGuilda } from './repositorio';

class RepositorioFalso implements RepositorioGuilda {
  chamadas: string[] = [];
  constructor(private validar = 3, private dadosAlertas: AlertasDaGuilda = { precisa: [{}], saber: [{ novo: true }, { novo: false }] }) {}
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
    return this.validar;
  }
  async alertas(id: string) {
    this.chamadas.push(`alertas:${id}`);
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
});
