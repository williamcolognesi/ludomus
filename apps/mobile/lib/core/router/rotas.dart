abstract final class Rotas {
  static const inicio = '/';
  static const quemVaiJogar = '/jogar';
  static const areaGuardiao = '/guardiao';
  static const celularConectado = '/conectado';
  static const meuDia = '/meu-dia';
  static const heroi = '/heroi';
  static const loja = '/loja';
  static const conquistas = '/conquistas';
  static const minhasMoedas = '$loja/moedas';
  static const diario = '$meuDia/diario';
  static const sugerirMissao = '$meuDia/sugerir';
  static const ideias = '$meuDia/ideias';
  static const novaIdeia = '$ideias/sugerir';

  static String ordem(String periodo) => '$meuDia/ordem/$periodo';

  static String entrar(String jogadorId) => '/jogar/entrar/$jogadorId';
}
