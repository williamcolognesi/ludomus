import '../../../../core/sessao/faixa.dart';
import '../../../../core/sessao/preferencias.dart';

/// Como o jogador entra: 3 figuras (até 10 anos) ou PIN de 4 números (11+).
enum ModoDeEntrada { figuras, pin }

/// De quem é este celular. O código do painel liga o celular à guilda, sem dizer o jogador:
/// com um jogador só, o celular é dele; com dois ou mais, é da família.
extension DonoDoCelular on List<JogadorDoAparelho> {
  JogadorDoAparelho? get dono => length == 1 ? single : null;
}

/// Um cartão de "Quem vai jogar?".
class JogadorDoAparelho {
  const JogadorDoAparelho({
    required this.id,
    required this.nome,
    required this.faixa,
    required this.modo,
    required this.temSegredo,
    this.preferencias = const Preferencias(),
  });

  final String id;
  final String nome;
  final Faixa faixa;
  final ModoDeEntrada modo;

  /// Falso enquanto o Guardião não escolheu as figuras ou o PIN.
  final bool temSegredo;

  /// Já vêm na lista: a senha de figuras ou o PIN abrem do jeito do jogador.
  final Preferencias preferencias;
}
