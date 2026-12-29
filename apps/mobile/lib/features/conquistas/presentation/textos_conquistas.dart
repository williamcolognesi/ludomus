import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/conquistas.dart';

/// Textos das Conquistas, do jeito de cada idade.
class TextosConquistas {
  const TextosConquistas(this.faixa);

  final Faixa faixa;

  bool get _teen => faixa == Faixa.teen;

  static String estrelas(int n) => n == 1 ? '1 estrela' : '$n estrelas';

  static String chefesVencidos(int n) => n == 1 ? '1 chefe vencido' : '$n chefes vencidos';

  String get novoTitulo => _teen ? 'Aqui fica sua história' : 'Aqui ficam suas conquistas!';

  String get novoTexto => _teen
      ? 'Medalhas, chefes vencidos e recordes aparecem conforme você joga. A primeira medalha sai na primeira missão.'
      : 'Cada medalha, chefe vencido e recorde aparece aqui conforme você joga. A primeira medalha vem na sua primeira '
            'missão.';

  static String recado(RecadoDoGuardiao r, DateTime agora) => ['Recado', ?r.de, diaRelativo(r.em, agora)].join(' · ');

  static const seiFazer = 'Missões que viraram hábito. Continuam no seu dia e dão XP, mas não precisam mais de moedas.';

  static String desde(MissaoSozinho m, DateTime agora) => 'desde ${diaDoMes(m.desde, agora)}';

  String quaseLa(QuaseLa q) =>
      'Quase lá: ${q.titulo}, ${q.vezes} de ${q.de} dias sem ajuda. '
      '${_teen ? 'Você e o Guardião decidem juntos.' : 'Quem decide é o Guardião, junto com você.'}';

  /// Embaixo das medalhas, sobre a que está escolhida.
  String medalha(Medalha m, Conquistas c, DateTime agora) {
    final ganhaEm = m.ganhaEm;
    if (ganhaEm == null) {
      final falta = switch (m.faltam) {
        null || 0 => '',
        1 => ' Falta 1.',
        final n => ' Faltam $n.',
      };
      return '${m.nome}: ainda não. ${_comoGanhar(m.codigo)}$falta';
    }
    final dia = diaDoMes(ganhaEm, agora, porExtenso: true);
    return '${m.nome}: ${switch (m.codigo) {
      CodigoDaMedalha.primeiraMissao => 'sua primeira missão foi confirmada',
      CodigoDaMedalha.seteEstrelas => 'você ganhou 7 estrelas do dia',
      CodigoDaMedalha.primeiroChefe => '${_teen ? 'derrotou' : 'venceu'} ${c.chefes.isEmpty ? 'o primeiro chefe' : _comArtigo(c.chefes.first)}',
      CodigoDaMedalha.ideiaAprovada => 'seu Guardião aprovou uma missão que você sugeriu',
      CodigoDaMedalha.semanaCheia => 'ganhou a estrela do dia em 5 dias da mesma semana',
      CodigoDaMedalha.dezEstudos => '10 missões de $_estudos confirmadas',
      CodigoDaMedalha.cinquenta => '50 missões confirmadas',
      CodigoDaMedalha.cacadorChefes => 'derrotou cada chefe do rodízio',
    }} em $dia.';
  }

  String get _estudos => _teen ? 'Intelecto' : 'Estudos';

  String _comoGanhar(CodigoDaMedalha m) => switch (m) {
    CodigoDaMedalha.primeiraMissao => 'Tenha sua primeira missão confirmada.',
    CodigoDaMedalha.seteEstrelas => 'Ganhe 7 estrelas do dia.',
    CodigoDaMedalha.primeiroChefe => 'Vença o chefe de uma semana.',
    CodigoDaMedalha.ideiaAprovada => 'Sugira uma missão e o Guardião aprove.',
    CodigoDaMedalha.semanaCheia => 'Ganhe a estrela do dia em 5 dias da mesma semana.',
    CodigoDaMedalha.dezEstudos => 'Tenha 10 missões de $_estudos confirmadas.',
    CodigoDaMedalha.cinquenta => 'Tenha 50 missões confirmadas.',
    CodigoDaMedalha.cacadorChefes => 'Derrote cada chefe do rodízio pelo menos uma vez.',
  };

  static String rotuloDaMedalha(Medalha m) => '${m.nome}, ${m.ganha ? 'conquistada' : 'ainda não conquistada'}';

  static bool _feminino(ChefeVencido c) => c.codigo == 'nuvem';

  static String _comArtigo(ChefeVencido c) => '${_feminino(c) ? 'a' : 'o'} ${c.nome}';

  static String nomeCurto(ChefeVencido c) => switch (c.codigo) {
    'cogumelo' => 'Cogumelo',
    'monstro' => 'Bagunça',
    'sofa' => 'Sofá',
    'nuvem' => 'Nuvem',
    _ => c.nome,
  };

  static String rotuloDoChefe(ChefeVencido c) =>
      '${c.nome}, ${_feminino(c) ? 'vencida' : 'vencido'}${c.vezes > 1 ? ' ${c.vezes} vezes' : ''}';

  static String melhorMes(({DateTime mes, int missoes}) m) => '${nomeDoMes(m.mes)} · ${m.missoes}';
}
