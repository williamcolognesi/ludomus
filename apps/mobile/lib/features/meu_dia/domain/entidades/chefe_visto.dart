import 'dia.dart';

/// O chefe como este celular mostrou da última vez, para avisar uma vez que ele ficou mais forte.
class ChefeVisto {
  const ChefeVisto({required this.id, required this.nome, required this.missoes, required this.vidaTotal});

  ChefeVisto.de(Chefe c) : this(id: c.id, nome: c.nome, missoes: c.missoes, vidaTotal: c.vidaTotal);

  final String id;
  final String nome;
  final int missoes;
  final int vidaTotal;

  /// Quantas missões entraram desde a última vez. Zero se é outro chefe ou se a vida não subiu.
  int missoesNovas(Chefe agora) {
    final mesmo = agora.id == id && agora.nome == nome && !agora.derrotado;
    return mesmo && agora.vidaTotal > vidaTotal && agora.missoes > missoes ? agora.missoes - missoes : 0;
  }
}
