/// Faixa do jogador. Decide o tema (cores, herói) e o jeito de falar.
/// O banco guarda a faixa de idade (6_8, 9_10, 11_13, 14_18); o app só precisa
/// saber se é "até 10 anos" (kid) ou "11 anos ou mais" (teen).
enum Faixa {
  kid,
  teen;

  /// Converte a faixa de idade do banco.
  static Faixa daFaixaDeIdade(String faixaDeIdade) =>
      faixaDeIdade == '6_8' || faixaDeIdade == '9_10' ? Faixa.kid : Faixa.teen;
}
