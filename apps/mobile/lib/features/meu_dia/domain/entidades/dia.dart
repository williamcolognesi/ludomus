import '../../../../core/sessao/faixa.dart';
import 'missao.dart';

/// Progresso da estrela do dia, como o servidor calculou.
class EstrelaDoDia {
  const EstrelaDoDia({required this.feitas, required this.meta, required this.ganhou});

  final int feitas;
  final int meta;
  final bool ganhou;

  int get faltam => ganhou ? 0 : (meta - feitas).clamp(0, meta);
}

/// Chefe da semana do jogador.
class Chefe {
  const Chefe({
    required this.nome,
    required this.habilidade,
    required this.vida,
    required this.vidaTotal,
  });

  final String nome;
  final String habilidade;
  final int vida;
  final int vidaTotal;

  bool get derrotado => vida <= 0;
}

/// Pedido de ajuda aberto numa missão. Pedir ajuda não muda pontos.
class PedidoDeAjuda {
  const PedidoDeAjuda({required this.missaoId, required this.etapa});

  final String missaoId;
  final int etapa;
}

/// Estados da tela Meu dia. Uma tela só, que muda conforme o estado.
enum EstadoDoDia { normal, esperandoAjuda, diaLivre }

/// Tudo o que a tela Meu dia precisa, numa leitura só.
class Dia {
  const Dia({
    required this.jogadorId,
    required this.jogadorNome,
    required this.faixa,
    required this.data,
    required this.estrelas,
    required this.moedas,
    required this.novidades,
    required this.estrela,
    required this.missoes,
    this.chefe,
    this.ajuda,
  });

  final String jogadorId;
  final String jogadorNome;
  final Faixa faixa;
  final DateTime data;

  /// Saldo total de estrelas (personalizam o herói).
  final int estrelas;

  /// Saldo total de moedas (trocadas na loja).
  final int moedas;

  /// Quantas novidades não lidas no sino.
  final int novidades;
  final EstrelaDoDia estrela;
  final List<Missao> missoes;

  /// `null` = semana de descanso, sem chefe.
  final Chefe? chefe;
  final PedidoDeAjuda? ajuda;

  EstadoDoDia get estado {
    if (ajuda != null) return EstadoDoDia.esperandoAjuda;
    if (missoes.isEmpty) return EstadoDoDia.diaLivre;
    return EstadoDoDia.normal;
  }

  List<Missao> doPeriodo(Periodo p) => missoes.where((m) => m.periodo == p).toList();

  Dia copyWith({
    int? estrelas,
    int? moedas,
    EstrelaDoDia? estrela,
    List<Missao>? missoes,
    Chefe? chefe,
    PedidoDeAjuda? ajuda,
    bool limparAjuda = false,
  }) =>
      Dia(
        jogadorId: jogadorId,
        jogadorNome: jogadorNome,
        faixa: faixa,
        data: data,
        estrelas: estrelas ?? this.estrelas,
        moedas: moedas ?? this.moedas,
        novidades: novidades,
        estrela: estrela ?? this.estrela,
        missoes: missoes ?? this.missoes,
        chefe: chefe ?? this.chefe,
        ajuda: limparAjuda ? null : (ajuda ?? this.ajuda),
      );
}
