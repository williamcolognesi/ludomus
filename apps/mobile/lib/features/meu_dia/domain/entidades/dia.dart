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

/// Nível do herói, como o servidor calculou. XP nunca diminui.
class NivelDoHeroi {
  const NivelDoHeroi({required this.numero, required this.titulo, required this.xp, required this.xpDoProximo});

  final int numero;

  /// "Aventureiro", "Veterano"...
  final String titulo;
  final int xp;
  final int xpDoProximo;
}

/// Cara do chefe, conforme a vida que resta.
enum HumorDoChefe { convencido, preocupado, assustado, derrotado }

/// Chefe da semana do jogador.
class Chefe {
  const Chefe({
    required this.nome,
    required this.habilidade,
    required this.vida,
    required this.vidaTotal,
    this.id = '',
    this.missoes = 0,
    this.missoesNovas = 0,
  });

  final String id;
  final String nome;
  final String habilidade;
  final int vida;
  final int vidaTotal;

  /// Missões da habilidade dele nesta semana.
  final int missoes;

  /// Missões que entraram desde a última vez que o jogador viu o chefe: ele ficou mais forte.
  final int missoesNovas;

  bool get derrotado => vida <= 0;

  Chefe comMissoesNovas(int novas) => Chefe(
    id: id,
    nome: nome,
    habilidade: habilidade,
    vida: vida,
    vidaTotal: vidaTotal,
    missoes: missoes,
    missoesNovas: novas,
  );

  HumorDoChefe get humor {
    if (derrotado) return HumorDoChefe.derrotado;
    if (vida * 4 <= vidaTotal) return HumorDoChefe.assustado;
    if (vida * 2 <= vidaTotal) return HumorDoChefe.preocupado;
    return HumorDoChefe.convencido;
  }
}

/// Pedido de ajuda aberto numa missão. Pedir ajuda não muda pontos.
class PedidoDeAjuda {
  const PedidoDeAjuda({required this.missaoId, required this.etapa});

  final String missaoId;
  final int etapa;
}

/// Estados da tela Meu dia. Uma tela só, que muda conforme o estado.
enum EstadoDoDia { normal, esperandoAjuda, diaLivre, semPressa }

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
    this.nivel,
    this.chefe,
    this.ajuda,
    this.podeOrdenar = const {},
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
  final NivelDoHeroi? nivel;

  /// `null` = semana de descanso, sem chefe.
  final Chefe? chefe;
  final PedidoDeAjuda? ajuda;

  /// Períodos em que o Guardião deixa o jogador escolher a ordem e que ainda não começaram.
  final Set<Periodo> podeOrdenar;

  EstadoDoDia get estado {
    if (ajuda != null) return EstadoDoDia.esperandoAjuda;
    if (missoes.isEmpty) return EstadoDoDia.diaLivre;
    if (soFicouDeAntes) return EstadoDoDia.semPressa;
    return EstadoDoDia.normal;
  }

  /// Nada foi marcado para hoje: só há missão de uma vez só que ficou de antes.
  /// Não é dia livre, e feita ela dá a estrela do dia.
  bool get soFicouDeAntes => missoes.isNotEmpty && missoes.every((m) => m.ficouDeAntes);

  /// O primeiro período com missão para fazer (US-J01). Nulo quando está tudo feito.
  /// As de hoje vêm antes das que ficaram de antes, que são sem pressa.
  Periodo? get periodoPendente {
    final pendentes = missoes.where((m) => m.pendente);
    final deHoje = pendentes.where((m) => !m.ficouDeAntes);
    final quais = deHoje.isEmpty ? pendentes : deHoje;
    return Periodo.values.where((p) => quais.any((m) => m.periodo == p)).firstOrNull;
  }

  /// As missões do período: primeiro as de hoje, depois as que ficaram de antes.
  List<Missao> doPeriodo(Periodo p) {
    final doPeriodo = missoes.where((m) => m.periodo == p);
    return [...doPeriodo.where((m) => !m.ficouDeAntes), ...doPeriodo.where((m) => m.ficouDeAntes)];
  }

  /// As que o jogador pode pôr em ordem. As que ficaram de antes são sem pressa e continuam por último.
  List<Missao> paraOrdenar(Periodo p) => [
    for (final m in missoes)
      if (m.periodo == p && m.pendente && !m.ficouDeAntes) m,
  ];

  /// "Mudar a ordem" só faz sentido com 2 missões ou mais por fazer.
  bool podeMudarOrdem(Periodo p) => podeOrdenar.contains(p) && paraOrdenar(p).length > 1;

  Dia copyWith({
    int? estrelas,
    int? moedas,
    EstrelaDoDia? estrela,
    List<Missao>? missoes,
    Chefe? chefe,
    PedidoDeAjuda? ajuda,
    bool limparAjuda = false,
    Set<Periodo>? podeOrdenar,
  }) => Dia(
    jogadorId: jogadorId,
    jogadorNome: jogadorNome,
    faixa: faixa,
    data: data,
    estrelas: estrelas ?? this.estrelas,
    moedas: moedas ?? this.moedas,
    novidades: novidades,
    estrela: estrela ?? this.estrela,
    missoes: missoes ?? this.missoes,
    nivel: nivel,
    chefe: chefe ?? this.chefe,
    ajuda: limparAjuda ? null : (ajuda ?? this.ajuda),
    podeOrdenar: podeOrdenar ?? this.podeOrdenar,
  );
}
