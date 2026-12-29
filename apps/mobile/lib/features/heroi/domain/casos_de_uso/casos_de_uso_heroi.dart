import '../../../../core/erros/falha.dart';
import '../../../../core/heroi/visual_do_heroi.dart';
import '../entidades/heroi_do_jogador.dart';
import '../repositorios/heroi_repository.dart';

class CarregarHeroi {
  const CarregarHeroi(this._repo);
  final HeroiRepository _repo;

  Future<HeroiDoJogador> call() => _repo.carregar();
}

/// Tocar no botão do item: troca estrelas por ele, coloca ou tira.
class TocarNoItem {
  const TocarNoItem(this._repo);
  final HeroiRepository _repo;

  Future<HeroiDoJogador> call(HeroiDoJogador heroi, ItemDoHeroi item) async {
    final faltam = item.preco - heroi.estrelas;
    return switch (item.estado) {
      EstadoDoItem.usando => _repo.usar(item.codigo, usar: false),
      EstadoDoItem.guardado => _repo.usar(item.codigo, usar: true),
      EstadoDoItem.disponivel => _repo.comprar(item.codigo),
      EstadoDoItem.semEstrelas => throw Falha(
        'sem_estrelas',
        faltam == 1 ? 'Falta 1 estrela para esse item.' : 'Faltam $faltam estrelas para esse item.',
      ),
      EstadoDoItem.bloqueado => throw Falha('item_bloqueado', 'Esse item libera no nível ${item.nivel}.'),
    };
  }
}

class TrocarVisual {
  const TrocarVisual(this._repo);
  final HeroiRepository _repo;

  Future<HeroiDoJogador> call(HeroiDoJogador heroi, VisualDoHeroi visual) async =>
      heroi.visual == visual ? heroi : _repo.trocarVisual(visual);
}
