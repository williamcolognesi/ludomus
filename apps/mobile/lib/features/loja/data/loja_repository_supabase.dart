import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/loja_do_jogador.dart';
import '../domain/entidades/semana_de_moedas.dart';
import '../domain/repositorios/loja_repository.dart';
import 'loja_de_json.dart';

/// As funções do banco (US-B05), com o passe do jogador. Repetir uma troca não cobra de novo.
class LojaRepositorySupabase implements LojaRepository {
  const LojaRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  /// O banco responde nulo quando a sessão do jogador acabou.
  Future<Map<String, dynamic>> _ler(String funcao, [Map<String, dynamic> parametros = const {}]) async =>
      await _chamar(funcao, parametros) as Map<String, dynamic>? ?? (throw const Falha.sessaoEncerrada());

  @override
  Future<LojaDoJogador> carregar() async => lojaDeJson(await _ler('loja'));

  @override
  Future<LojaDoJogador> trocar(String recompensaId, {required int preco}) async {
    await _chamar('trocar_recompensa', {'p_recompensa_id': recompensaId, 'p_preco': preco});
    return carregar();
  }

  @override
  Future<LojaDoJogador> cancelar(String pedidoId) async {
    await _chamar('cancelar_pedido', {'p_pedido_id': pedidoId});
    return carregar();
  }

  @override
  Future<SemanaDeMoedas> semana(int semanasAtras) async =>
      semanaDeJson(await _ler('meu_extrato', {'p_semanas_atras': semanasAtras}));
}
