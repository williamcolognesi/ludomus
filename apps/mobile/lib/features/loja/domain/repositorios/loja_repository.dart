import '../entidades/loja_do_jogador.dart';
import '../entidades/semana_de_moedas.dart';

/// Trocar e cancelar devolvem a loja como ficou no servidor.
abstract interface class LojaRepository {
  Future<LojaDoJogador> carregar();

  /// [preco] é o que o jogador viu: se mudou, o servidor avisa em vez de cobrar outro valor.
  Future<LojaDoJogador> trocar(String recompensaId, {required int preco});
  Future<LojaDoJogador> cancelar(String pedidoId);
  Future<SemanaDeMoedas> semana(int semanasAtras);
}
