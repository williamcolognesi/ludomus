import '../../../../core/sessao/aparelho.dart';
import '../../../../core/sessao/passe.dart';
import '../entidades/jogador_do_aparelho.dart';

/// Todos os métodos falham com `Falha`, com a mensagem pronta para a tela.
abstract interface class EntradaRepository {
  /// Troca o código do painel (vale 10 minutos e uma vez só) pelo token deste celular.
  Future<Aparelho> conectar(String codigo);

  Future<List<JogadorDoAparelho>> listarJogadores(Aparelho aparelho);

  /// `segredo`: "estrela,sol,bola" ou "1234". Quem confere é o servidor.
  Future<Passe> entrar({required Aparelho aparelho, required String jogadorId, required String segredo});
}
