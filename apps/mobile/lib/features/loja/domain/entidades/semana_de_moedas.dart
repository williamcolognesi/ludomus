import 'loja_do_jogador.dart';

enum TipoDoLancamento { missao, troca, trocaDevolvida, saldoAnterior }

/// Uma linha de Minhas moedas.
class Lancamento {
  const Lancamento({
    required this.id,
    required this.tipo,
    required this.valor,
    required this.titulo,
    required this.dia,
    this.pedido,
    this.recado,
    this.guardiao,
  });

  final String id;
  final TipoDoLancamento tipo;

  /// Negativo só na troca.
  final int valor;

  /// Da missão ou da recompensa.
  final String? titulo;
  final DateTime dia;

  /// Como está o pedido desta troca.
  final StatusDoPedido? pedido;
  final String? recado;

  /// Quem aprovou. Nulo na missão de só marcar.
  final String? guardiao;
}

/// Uma semana de Minhas moedas, de segunda a domingo. O saldo é sempre o de agora.
class SemanaDeMoedas {
  const SemanaDeMoedas({
    required this.saldo,
    required this.de,
    required this.ate,
    required this.ganhou,
    required this.trocou,
    required this.lancamentos,
  });

  /// Quantas semanas para trás dá para ver, além desta.
  static const maisAntiga = 3;

  final int saldo;
  final DateTime de;
  final DateTime ate;
  final int ganhou;
  final int trocou;
  final List<Lancamento> lancamentos;
}
