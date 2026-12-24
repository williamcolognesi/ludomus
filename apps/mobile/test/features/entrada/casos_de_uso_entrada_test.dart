import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/supabase/funcoes.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/domain/casos_de_uso/casos_de_uso_entrada.dart';
import 'package:ludomus/features/entrada/domain/entidades/figura.dart';

Matcher falhaCom(String chave) => throwsA(isA<Falha>().having((f) => f.chave, 'chave', chave));

void main() {
  final repo = EntradaRepositoryFake(atraso: Duration.zero);
  final entrar = EntrarNoJogo(repo);
  late Aparelho aparelho;

  setUp(() async => aparelho = await ConectarCelular(repo).call('abc-234'));

  test('O código aceita minúsculas, espaço e hífen', () {
    expect(ConectarCelular.arrumar(' abc-2 34'), 'ABC234');
  });

  test('Código incompleto nem vai ao servidor', () {
    expect(ConectarCelular(repo).call('ABC'), falhaCom('codigo_invalido'));
  });

  test('A ordem das figuras importa', () async {
    final certa = [Figura.estrela, Figura.sol, Figura.bola];
    expect((await entrar.comFiguras(aparelho, EntradaRepositoryFake.lia, certa)).sessaoId, isNotEmpty);
    await expectLater(
      () => entrar.comFiguras(aparelho, EntradaRepositoryFake.lia, certa.reversed.toList()),
      falhaCom('segredo_errado'),
    );
  });

  test('PIN precisa de 4 números', () {
    expect(() => entrar.comPin(aparelho, EntradaRepositoryFake.theo, '12a4'), falhaCom('segredo_invalido'));
  });

  test('O nome das figuras cabe na regra do banco', () {
    for (final f in Figura.values) {
      expect(f.name, matches(RegExp(r'^[a-z_]{1,20}$')));
    }
  });

  test('O erro do servidor chega com a mensagem dele; resposta estranha vira erro geral', () {
    expect(falhaDaResposta({'erro': 'bloqueado', 'mensagem': 'Espere um minuto.'}).mensagem, 'Espere um minuto.');
    expect(falhaDaResposta('<html>').chave, 'erro_interno');
  });
}
