abstract final class Rotas {
  static const inicio = '/';
  static const quemVaiJogar = '/jogar';
  static const areaGuardiao = '/guardiao';
  static const celularConectado = '/conectado';
  static const meuDia = '/meu-dia';

  static String entrar(String jogadorId) => '/jogar/entrar/$jogadorId';
}
