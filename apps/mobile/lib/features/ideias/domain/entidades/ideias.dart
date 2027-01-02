/// Na ordem da tela.
enum HabilidadeDaIdeia { estudos, cuidado, organizacao }

enum QuandoFazer { hoje, amanha, semana }

enum PeriodoDaMissao { manha, tarde, noite }

enum StatusDaIdeia { esperando, virouMissao, paraDepois }

/// Onde está a missão que a ideia virou. `saiu`: acabou o prazo sem fazer.
enum SituacaoDaMissao { vaiAparecer, noMeuDia, feita, saiu }

class MissaoDaIdeia {
  const MissaoDaIdeia({
    required this.situacao,
    required this.periodo,
    required this.xp,
    required this.moedas,
    this.data,
    this.feitaEm,
  });

  final SituacaoDaMissao situacao;
  final PeriodoDaMissao periodo;
  final int xp;
  final int moedas;

  /// Nulo se o Guardião fez a missão se repetir.
  final DateTime? data;
  final DateTime? feitaEm;
}

class Ideia {
  const Ideia({
    required this.id,
    required this.titulo,
    required this.habilidade,
    required this.status,
    required this.enviadaEm,
    this.recado,
    this.de,
    this.missao,
  });

  final String id;
  final String titulo;
  final HabilidadeDaIdeia habilidade;
  final StatusDaIdeia status;
  final DateTime enviadaEm;
  final String? recado;

  /// "Mãe Ana". Nulo enquanto espera, ou se já saiu da guilda.
  final String? de;

  /// Nula se a missão saiu do app.
  final MissaoDaIdeia? missao;
}

class MinhasIdeias {
  const MinhasIdeias({required this.ideias, required this.esperando, required this.limite, required this.podeSugerir});

  /// Da mais nova para a mais antiga.
  final List<Ideia> ideias;
  final int esperando;
  final int limite;
  final bool podeSugerir;
}

/// O que o jogador preenche.
class NovaIdeia {
  const NovaIdeia({required this.titulo, required this.habilidade, required this.quando});

  final String titulo;
  final HabilidadeDaIdeia habilidade;
  final QuandoFazer quando;
}
