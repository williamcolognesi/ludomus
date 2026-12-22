import '../../../core/sessao/faixa.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';

/// Textos da tela. A versão 11+ fala de um jeito mais solto; a lógica é a mesma.
class TextosMeuDia {
  const TextosMeuDia(this.faixa);
  final Faixa faixa;

  bool get _teen => faixa == Faixa.teen;

  String saudacao(String nome) => _teen ? 'E aí, $nome?' : 'Olá, $nome!';

  String balao(EstrelaDoDia e) {
    if (e.ganhou) return _teen ? 'Estrela do dia garantida. Mandou bem.' : 'Você ganhou a estrela do dia!';
    final n = e.faltam;
    final missoes = n == 1 ? 'missão' : 'missões';
    return _teen ? 'Mais $n $missoes e a estrela do dia é sua.' : 'Faltam $n $missoes para a estrela do dia.';
  }

  String periodo(Periodo p) => switch (p) {
        Periodo.manha => 'Manhã',
        Periodo.tarde => 'Tarde',
        Periodo.noite => 'Noite',
      };

  String restoDoPeriodo(Periodo p) => switch (p) {
        Periodo.manha => 'Ver o resto da manhã',
        Periodo.tarde => 'Ver o resto da tarde',
        Periodo.noite => 'Ver o resto da noite',
      };

  String detalhes(Missao m) {
    final partes = <String>[
      '${m.etapas} ${m.etapas == 1 ? 'etapa' : 'etapas'}',
      if (m.minutos != null) 'uns ${m.minutos} min',
      switch (m.prova) {
        Prova.foto => 'pede foto',
        Prova.audio => 'pede áudio',
        Prova.frase => 'pede frase',
        Prova.nenhuma => '',
      },
    ]..removeWhere((p) => p.isEmpty);
    return partes.join(' · ');
  }

  String get diaLivreTitulo => 'Hoje é dia livre!';
  String get diaLivreTexto =>
      _teen ? 'Nenhuma missão hoje. Aproveita.' : 'Nenhuma missão hoje. Aproveite para brincar.';
  String get continuar => 'Continuar quando quiser';
}
