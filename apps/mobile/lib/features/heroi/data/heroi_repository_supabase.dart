import '../../../core/erros/falha.dart';
import '../../../core/heroi/visual_do_heroi.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/heroi_do_jogador.dart';
import '../domain/repositorios/heroi_repository.dart';
import 'heroi_de_json.dart';

/// As funções do banco (US-J06), com o passe do jogador. Repetir uma compra não cobra de novo.
class HeroiRepositorySupabase implements HeroiRepository {
  const HeroiRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  @override
  Future<HeroiDoJogador> carregar() async {
    final json = await _chamar('meu_heroi');
    // O banco responde nulo quando a sessão do jogador acabou.
    if (json == null) throw const Falha.sessaoEncerrada();
    return heroiDeJson(json as Map<String, dynamic>);
  }

  @override
  Future<HeroiDoJogador> comprar(String codigo) async {
    await _chamar('comprar_item', {'p_item': codigo});
    return carregar();
  }

  @override
  Future<HeroiDoJogador> usar(String codigo, {required bool usar}) async {
    await _chamar('usar_item', {'p_item': codigo, 'p_usar': usar});
    return carregar();
  }

  @override
  Future<HeroiDoJogador> trocarVisual(VisualDoHeroi visual) async {
    await _chamar('trocar_visual', {'p_estilo': visual.name});
    return carregar();
  }
}
