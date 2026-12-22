/// As 9 figuras da senha, na ordem da tela. O `name` é o que vai para o banco:
/// o painel web precisa usar os mesmos nomes ao criar a senha.
enum Figura {
  estrela('Estrela'),
  coracao('Coração'),
  lua('Lua'),
  sol('Sol'),
  flor('Flor'),
  peixe('Peixe'),
  folha('Folha'),
  nuvem('Nuvem'),
  bola('Bola');

  const Figura(this.rotulo);

  final String rotulo;
}
