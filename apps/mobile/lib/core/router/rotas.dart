abstract final class Rotas {
  static const inicio = '/';
  static const quemVaiJogar = '/jogar';
  static const areaGuardiao = '/guardiao';
  static const celularConectado = '/conectado';
  static const meuDia = '/meu-dia';
  static const heroi = '/heroi';

  static String ordem(String periodo) => '$meuDia/ordem/$periodo';

  static String entrar(String jogadorId) => '/jogar/entrar/$jogadorId';
}
