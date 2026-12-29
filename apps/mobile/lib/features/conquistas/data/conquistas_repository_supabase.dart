import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/conquistas.dart';
import '../domain/repositorios/conquistas_repository.dart';
import 'conquistas_de_json.dart';

/// `minhas_conquistas()`, com o passe do jogador.
class ConquistasRepositorySupabase implements ConquistasRepository {
  const ConquistasRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  @override
  Future<Conquistas> carregar() async {
    final json = await _chamar('minhas_conquistas');
    // O banco responde nulo quando a sessão do jogador acabou.
    if (json == null) throw const Falha.sessaoEncerrada();
    return conquistasDeJson(json as Map<String, dynamic>);
  }
}
