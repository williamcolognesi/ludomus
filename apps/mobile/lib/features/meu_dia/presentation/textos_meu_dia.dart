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

  /// Quando só há missões que ficaram de antes ([quantas], quase sempre uma).
  String balaoSemPressa(int quantas) {
    if (quantas > 1) return 'Hoje só tem missões sem pressa. ${_teen ? 'De boa.' : 'Bora?'}';
    return _teen ? 'Hoje só tem uma missão, sem pressa. De boa.' : 'Hoje tem só uma missão, sem pressa. Bora?';
  }

  String semPressa(int quantas) => quantas > 1
      ? 'Faça quando puder: uma delas já vale a estrela do dia.'
      : 'Faça quando puder: ela vale a estrela do dia.';
  String get quandoPuder => 'Quando puder';
  String get soHoje => 'Só hoje';
  String get semPressaTexto => 'Sem pressa: ela fica aqui até você fazer.';

  /// Depois de feita a missão que ficou de antes, num dia só com ela.
  String semPressaFeita(Missao m) {
    final feita = switch (m.status) {
      StatusMissao.esperandoGuardiao => _teen ? 'Enviada pro Guardião.' : 'Enviada para o Guardião.',
      _ => 'Missão feita!',
    };
    return '$feita ${_teen ? 'Estrela do dia garantida.' : 'Você ganhou a estrela do dia!'}';
  }

  String etiquetaDoChefe(Chefe c) =>
      _teen && !c.derrotado ? 'Chefe · só missões de ${c.habilidade} tiram vida' : 'Chefe da semana';

  String nomeDoChefe(Chefe c) => c.derrotado ? '${c.nome} derrotado${_teen ? '.' : '!'}' : c.nome;

  /// Uma vez, quando entram missões da habilidade e a vida sobe.
  String chefeMaisForte(Chefe c) =>
      '+${c.missoesNovas} ${c.missoesNovas == 1 ? 'missão' : 'missões'} de ${c.habilidade}: o chefe ficou mais forte!';

  String get descanso => _teen
      ? 'Com 3 missões de uma habilidade, o chefe aparece. Moedas, XP e estrela do dia continuam valendo.'
      : 'Quando uma habilidade tiver 3 missões, o chefe aparece. '
            'Suas missões continuam dando moedas e a estrela do dia.';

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

  /// "hoje às 08:00", "amanhã", "em 5 dias". A hora só ajuda quando está perto.
  static String quando(ItemDaAgenda a) {
    if (a.faltamDias > 1) return 'em ${a.faltamDias} dias';
    final dia = a.faltamDias == 1 ? 'amanhã' : 'hoje';
    return a.horario == null ? dia : '$dia às ${a.horario}';
  }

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

  /// O XP aparece no 11+ e, em qualquer idade, na missão que não dá moedas (autonomia).
  bool mostraXp(Missao m) => m.xp != null && (_teen || m.moedas == 0);

  /// Numa linha só, com a recompensa: "Com foto · 10 moedas".
  String detalhesComRecompensa(Missao m) {
    final partes = [
      if (m.etapas > 0) '${m.etapas} ${m.etapas == 1 ? 'etapa' : 'etapas'}',
      if (m.minutos != null) 'uns ${m.minutos} min',
      if (m.prova != Prova.nenhuma)
        switch (m.prova) {
          Prova.audio => 'com áudio',
          Prova.frase => 'com frase',
          _ => 'com foto',
        },
      if (mostraXp(m)) '${m.xp} XP',
      if (m.moedas > 0) '${m.moedas} ${m.moedas == 1 ? 'moeda' : 'moedas'}',
    ].join(' · ');
    if (partes.isEmpty) return '';
    return partes[0].toUpperCase() + partes.substring(1);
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
  String get qualVoceEscolhe => _teen ? 'Você escolhe: qual vai ser hoje?' : 'Eu escolho: qual você quer fazer hoje?';
  String get escolherOutra => 'Escolher outra';

  String mudarOrdem(Periodo p) => switch (p) {
    Periodo.manha => 'Mudar a ordem da manhã',
    Periodo.tarde => 'Mudar a ordem da tarde',
    Periodo.noite => 'Mudar a ordem da noite',
  };
  static const emQueOrdem = 'Em que ordem você quer fazer?';
  static const ordemFechada =
      'Agora não dá para mudar a ordem. Dá para mudar antes de começar, quando o seu Guardião deixa.';
  String get comoOrdenar =>
      'Use as setas. A primeira vira a atividade em destaque.${_teen ? ' Dá para mudar até começar.' : ''}';
  String agoraEhANumero(Missao m, int numero) => '${m.titulo} agora é a número $numero.';

  /// "Combinado! Primeiro: tomar banho."
  String ordemCombinada(Missao primeira) =>
      'Combinado! Primeiro: ${_noMeioDaFrase(primeira.titulo)}. Você pode mudar a ordem até começar.';

  /// Só a primeira letra muda, para não estragar nomes; siglas ("TV") ficam como estão.
  static String _noMeioDaFrase(String s) =>
      s.length > 1 && s[1] == s[1].toLowerCase() ? s[0].toLowerCase() + s.substring(1) : s;

  /// "Agora · Tarde · você escolheu · conta para o chefe".
  String agora(Missao m, Periodo p) => [
    'Agora',
    periodo(p),
    if (m.escolha != null) 'você escolheu',
    if (m.contaParaChefe) 'conta para o chefe',
  ].join(' · ');
  String get paraRevisar => 'Para revisar';
  String get nadaFoiTirado => _teen ? 'Nada foi tirado. Refaz quando der.' : 'Nada foi tirado. Refaça quando puder.';
  String deQuemEhADica(Recado d) => d.de == null ? 'Dica do Guardião' : 'Dica · ${d.de}';
  String deQuemEhORecado(Recado r) => r.de == null ? 'Recado do Guardião' : 'Recado · ${r.de}';

  String tipoDaProva(Prova p) => switch (p) {
    Prova.foto => 'Mande uma foto',
    Prova.audio => 'Grave um áudio',
    _ => 'Escreva uma frase',
  };

  /// Quando o Guardião não escreveu um pedido.
  String pedidoPadrao(Prova p) => switch (p) {
    Prova.foto => _teen ? 'Manda uma foto de como ficou.' : 'Tire uma foto de como ficou.',
    Prova.audio => _teen ? 'Grava um áudio contando como foi.' : 'Grava contando como foi.',
    _ => _teen ? 'Conta em uma frase como foi.' : 'Conta pra gente como foi.',
  };
  String privacidadeDaProva(Prova p) => p == Prova.foto
      ? 'Fotografe a tarefa, não você. Só o seu Guardião vê, e a foto é apagada depois da validação.'
      : 'Só o seu Guardião escuta, e o áudio é apagado depois da validação.';
  String get exemploDaFrase => _teen ? 'Ex.: descobri que...' : 'Escreva aqui';

  String get enquantoEspera => _teen
      ? 'O Guardião já foi avisado. Dá pra seguir com outra missão enquanto isso.'
      : 'Seu Guardião já sabe. Enquanto isso, você pode fazer outra missão.';
  String get continuar => 'Continuar quando quiser';
}
