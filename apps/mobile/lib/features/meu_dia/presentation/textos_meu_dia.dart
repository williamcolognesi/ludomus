import '../../../core/sessao/faixa.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';

/// Textos da tela. A versão 11+ fala de um jeito mais solto; a lógica é a mesma.
class TextosMeuDia {
  const TextosMeuDia(this.faixa);
  final Faixa faixa;

  bool get _teen => faixa == Faixa.teen;

  String saudacao(String nome) => _teen ? 'E aí, $nome' : 'Olá, $nome!';

  String balao(EstrelaDoDia e) {
    if (e.ganhou) return _teen ? 'Estrela do dia garantida. Mandou bem.' : 'Uhuul! Você ganhou a estrela do dia!';
    final n = e.faltam;
    if (n == 1) return _teen ? 'Falta 1. Tá quase.' : 'Só mais 1 missão e a estrela é sua!';
    return _teen ? 'De boa. $n missões e a estrela é sua.' : 'Faltam $n missões para a estrela do dia.';
  }

  String get balaoDiaLivre => _teen ? 'Hoje é dia livre. De boa.' : 'Hoje é dia livre! Bora brincar?';

  String etiquetaDoChefe(Chefe c) =>
      _teen && !c.derrotado ? 'Chefe · só missões de ${c.habilidade} tiram vida' : 'Chefe da semana';

  String nomeDoChefe(Chefe c) => c.derrotado ? '${c.nome} derrotado${_teen ? '.' : '!'}' : c.nome;

  String get descanso => _teen
      ? 'Poucas missões de cada habilidade esta semana. Moedas, XP e estrela do dia continuam valendo.'
      : 'Nenhuma habilidade tem missões suficientes esta semana. Suas missões continuam dando moedas e a estrela do dia.';

  String tudoFeito(Periodo p) => _teen
      ? '${periodo(p)} concluída. Mandou bem.'
      : switch (p) {
          Periodo.manha => 'Tudo feito de manhã! Que orgulho.',
          Periodo.tarde => 'Tudo feito à tarde! Que orgulho.',
          Periodo.noite => 'Tudo feito à noite! Que orgulho.',
        };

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
      if (m.etapas > 0) '${m.etapas} ${m.etapas == 1 ? 'etapa' : 'etapas'}',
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

  String get diaLivreTitulo => _teen ? 'Dia livre' : 'Hoje é dia livre!';
  String get diaLivreTexto => _teen
      ? 'Nenhuma missão para hoje. Aproveita, descansa e volta amanhã. Se tiver uma ideia, manda pro seu Guardião.'
      : 'Seu Guardião não colocou missões para hoje. Aproveite para brincar e descansar. Teve uma ideia? Sugira uma missão.';

  /// Botão único das missões sem etapas.
  String terminar(Prova p) => switch (p) {
    Prova.nenhuma => 'Terminei',
    Prova.foto => 'Terminei e mandar foto',
    Prova.audio => 'Terminei e mandar áudio',
    Prova.frase => 'Terminei e mandar frase',
  };
  String get enquantoEspera => _teen
      ? 'O Guardião já foi avisado. Dá pra seguir com outra missão enquanto isso.'
      : 'Seu Guardião já sabe. Enquanto isso, você pode fazer outra missão.';
  String get continuar => 'Continuar quando quiser';
}
