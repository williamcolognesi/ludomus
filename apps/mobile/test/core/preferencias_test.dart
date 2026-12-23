import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/sessao/preferencias.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_supabase.dart';

void main() {
  test('Lê o que o banco manda e grava igual', () {
    const json = {
      'tema': 'escuro',
      'alto_contraste': true,
      'tipo_letra': 'leituraFacil',
      'tamanho_letra': 'maximo',
      'modo_simples': true,
      'menos_movimento': true,
      'sons': false,
    };
    final p = Preferencias.deJson(json);
    expect(
      p,
      const Preferencias(
        tema: LmTema.escuro,
        altoContraste: true,
        fonte: LmFonte.leituraFacil,
        tamanho: LmTamanhoLetra.maximo,
        modoSimples: true,
        menosMovimento: true,
        sons: false,
      ),
    );
    expect(p.paraJson(), json);
  });

  test('Sem preferências ou com opção desconhecida: padrão', () {
    expect(Preferencias.deJson(null), const Preferencias());
    expect(Preferencias.deJson({'tema': 'sepia', 'sons': 'talvez'}), const Preferencias());
  });

  test('Servidor que ainda não manda preferências: o jogador entra com o padrão', () {
    final lia = EntradaRepositorySupabase.jogadorDeJson({
      'id': '1',
      'nome': 'Lia',
      'versao': 'kid',
      'modo_entrada': 'figuras',
      'tem_segredo': true,
    });
    expect(lia.preferencias, const Preferencias());
  });
}
