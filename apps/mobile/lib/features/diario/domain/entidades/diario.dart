enum SituacaoNoDiario { feita, aguardando, paraRevisar, porFazer, naoFeita }

class MissaoDoDiario {
  const MissaoDoDiario({required this.titulo, required this.situacao});

  final String titulo;
  final SituacaoNoDiario situacao;

  /// Conta no dia em que foi feita, mesmo esperando o Guardião.
  bool get feita => switch (situacao) {
    SituacaoNoDiario.feita || SituacaoNoDiario.aguardando || SituacaoNoDiario.paraRevisar => true,
    SituacaoNoDiario.porFazer || SituacaoNoDiario.naoFeita => false,
  };
}

class DiaDoDiario {
  const DiaDoDiario({this.feitas = 0, this.total = 0, this.estrela = false, this.missoes = const []});

  final int feitas;
  final int total;

  /// Ganhou a estrela do dia.
  final bool estrela;
  final List<MissaoDoDiario> missoes;
}

/// Um mês do jogador.
class Diario {
  const Diario({
    required this.mes,
    required this.hoje,
    required this.primeiroMes,
    required this.estrelas,
    required this.feitas,
    required this.dias,
  });

  /// O dia 1.
  final DateTime mes;
  final DateTime hoje;

  /// O mês da primeira missão: antes dele não há o que ver.
  final DateTime primeiroMes;

  /// Do mês.
  final int estrelas;
  final int feitas;

  /// Pelo número do dia. Só os que têm missão.
  final Map<int, DiaDoDiario> dias;

  DiaDoDiario doDia(int dia) => dias[dia] ?? const DiaDoDiario();

  DateTime data(int dia) => DateTime.utc(mes.year, mes.month, dia);

  int get totalDeDias => DateTime.utc(mes.year, mes.month + 1, 0).day;

  /// Quadradinhos vazios antes do dia 1. A semana do calendário começa no domingo.
  int get vaziosNoComeco => data(1).weekday % 7;

  bool get _ehOAtual => mes.year == hoje.year && mes.month == hoje.month;

  /// O dia em que a tela abre: hoje, ou o último do mês que passou.
  int get diaInicial => _ehOAtual ? hoje.day : totalDeDias;

  /// Nulo no primeiro mês.
  DateTime? get mesAnterior =>
      data(1).isAfter(DateTime.utc(primeiroMes.year, primeiroMes.month)) ? DateTime.utc(mes.year, mes.month - 1) : null;

  /// Nulo no mês atual.
  DateTime? get mesSeguinte => _ehOAtual ? null : DateTime.utc(mes.year, mes.month + 1);

  bool ehHoje(int dia) => data(dia) == DateTime.utc(hoje.year, hoje.month, hoje.day);

  bool jaChegou(int dia) => !data(dia).isAfter(DateTime.utc(hoje.year, hoje.month, hoje.day));
}
