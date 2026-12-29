import '../../../../core/heroi/visual_do_heroi.dart';
import '../entidades/heroi_do_jogador.dart';

/// Toda ação devolve o herói como ficou no servidor.
abstract interface class HeroiRepository {
  Future<HeroiDoJogador> carregar();
  Future<HeroiDoJogador> comprar(String codigo);
  Future<HeroiDoJogador> usar(String codigo, {required bool usar});
  Future<HeroiDoJogador> trocarVisual(VisualDoHeroi visual);
}
