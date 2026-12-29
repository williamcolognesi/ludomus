/// Na ordem da tela.
enum CodigoDaHabilidade { estudos, cuidado, organizacao }

class Habilidade {
  const Habilidade({
    required this.codigo,
    required this.nome,
    required this.nivel,
    required this.xp,
    required this.xpDoProximo,
  });

  final CodigoDaHabilidade codigo;

  /// Já com o nome da idade: Cuidado ou Vigor.
  final String nome;
  final int nivel;

  /// Dentro do nível.
  final int xp;
  final int xpDoProximo;
}

enum CodigoDaMedalha {
  primeiraMissao,
  seteEstrelas,
  primeiroChefe,
  ideiaAprovada,
  semanaCheia,
  dezEstudos,
  cinquenta,
  cacadorChefes,
}

class Medalha {
  const Medalha({required this.codigo, required this.nome, this.ganhaEm, this.faltam});

  final CodigoDaMedalha codigo;
  final String nome;

  /// Nulo enquanto não ganhou. Medalha ganha nunca sai.
  final DateTime? ganhaEm;

  /// Só nas que se contam uma a uma.
  final int? faltam;

  bool get ganha => ganhaEm != null;
}

class ChefeVencido {
  const ChefeVencido({required this.codigo, required this.nome, required this.em, required this.vezes});

  final String codigo;
  final String nome;

  /// A primeira vez.
  final DateTime em;
  final int vezes;
}

/// O recado mais recente do Guardião.
class RecadoDoGuardiao {
  const RecadoDoGuardiao({required this.texto, required this.em, this.de});

  final String texto;
  final DateTime em;

  /// "Mãe Ana". Nulo se já saiu da guilda.
  final String? de;
}

/// Missão que virou autonomia.
class MissaoSozinho {
  const MissaoSozinho({required this.titulo, required this.desde});

  final String titulo;
  final DateTime desde;
}

class QuaseLa {
  const QuaseLa({required this.titulo, required this.vezes, required this.de});

  final String titulo;
  final int vezes;
  final int de;
}

class Conquistas {
  const Conquistas({
    required this.nivel,
    required this.estrelas,
    required this.novo,
    required this.habilidades,
    required this.medalhas,
    required this.chefes,
    required this.totalDeChefes,
    this.recado,
    this.seiFazer = const [],
    this.quaseLa,
    this.melhorSemana,
    this.melhorMes,
  });

  final int nivel;
  final int estrelas;

  /// Ainda sem medalha.
  final bool novo;
  final RecadoDoGuardiao? recado;
  final List<MissaoSozinho> seiFazer;
  final QuaseLa? quaseLa;
  final List<Habilidade> habilidades;
  final List<Medalha> medalhas;

  /// Cada chefe uma vez, do primeiro vencido ao último.
  final List<ChefeVencido> chefes;
  final int totalDeChefes;

  /// Estrelas do dia.
  final int? melhorSemana;
  final ({DateTime mes, int missoes})? melhorMes;

  /// A que abre na tela: a última ganha, ou a primeira da lista.
  Medalha get medalhaEmDestaque {
    var destaque = medalhas.first;
    for (final m in medalhas) {
      final em = m.ganhaEm;
      if (em != null && (destaque.ganhaEm == null || em.isAfter(destaque.ganhaEm!))) destaque = m;
    }
    return destaque;
  }
}
