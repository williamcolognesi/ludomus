import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/ideias.dart';
import '../domain/repositorios/ideias_repository.dart';
import 'ideias_de_json.dart';

/// `minhas_ideias()` e `sugerir_missao()`, com o passe do jogador.
class IdeiasRepositorySupabase implements IdeiasRepository {
  const IdeiasRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  @override
  Future<MinhasIdeias> carregar() async {
    final json = await _chamar('minhas_ideias');
    // O banco responde nulo quando a sessão do jogador acabou.
    if (json == null) throw const Falha.sessaoEncerrada();
    return ideiasDeJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> sugerir(NovaIdeia ideia) => _chamar('sugerir_missao', {
    'p_titulo': ideia.titulo,
    'p_habilidade': ideia.habilidade.name,
    'p_quando': ideia.quando.name,
  });
}
