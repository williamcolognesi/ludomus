/// Erro que a tela sabe mostrar. A `chave` é estável (igual à do servidor) e a
/// `mensagem` já vem pronta para a pessoa ler.
class Falha implements Exception {
  const Falha(this.chave, this.mensagem);

  const Falha.semInternet() : this('sem_internet', 'Confira a internet e tente de novo.');

  const Falha.inesperada() : this('erro_interno', 'Algo deu errado. Tente de novo daqui a pouco.');

  const Falha.sessaoEncerrada() : this('sessao_encerrada', 'Entre de novo para continuar.');

  final String chave;
  final String mensagem;

  /// O celular foi desconectado da guilda.
  bool get aparelhoInvalido => chave == 'aparelho_invalido';

  /// A sessão do jogador acabou: ele precisa entrar de novo.
  bool get acabouASessao => chave == 'sessao_encerrada';

  @override
  String toString() => 'Falha($chave)';
}
