/// O herói que o jogador escolheu. Não depende da idade: cada um troca quando quiser.
enum VisualDoHeroi {
  /// Faísca, o dragãozinho verde.
  fofo,

  /// Brasa, o dragão roxo de moletom.
  radical;

  String get nome => this == fofo ? 'Faísca' : 'Brasa';
}
