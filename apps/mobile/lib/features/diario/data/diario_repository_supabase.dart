import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/diario.dart';
import '../domain/repositorios/diario_repository.dart';
import 'diario_de_json.dart';

/// `meu_diario()`, com o passe do jogador.
class DiarioRepositorySupabase implements DiarioRepository {
  const DiarioRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  @override
  Future<Diario> carregar() async {
    final json = await _chamar('meu_diario');
    // O banco responde nulo quando a sessão do jogador acabou.
    if (json == null) throw const Falha.sessaoEncerrada();
    return diarioDeJson(json as Map<String, dynamic>);
  }
}
