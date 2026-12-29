import '../../../../core/heroi/visual_do_heroi.dart';

/// Quem decide é o servidor; o app só mostra.
enum EstadoDoItem { usando, guardado, disponivel, semEstrelas, bloqueado }

class ItemDoHeroi {
  const ItemDoHeroi({
    required this.codigo,
    required this.nome,
    required this.nivel,
    required this.preco,
    required this.estado,
    this.raro = false,
  });

  final String codigo;

  /// O nome no visual de agora: o mesmo item raro muda de nome no Radical.
  final String nome;
  final int nivel;

  /// Em estrelas.
  final int preco;
  final EstadoDoItem estado;
  final bool raro;

  bool get temNoHeroi => estado == EstadoDoItem.usando;
}

/// Tudo da tela Herói.
class HeroiDoJogador {
  const HeroiDoJogador({
    required this.visual,
    required this.estrelas,
    required this.nivel,
    required this.titulo,
    required this.xp,
    required this.xpDoProximo,
    required this.itens,
    this.libera,
    this.novo = false,
  });

  final VisualDoHeroi visual;
  final int estrelas;

  /// Ainda não ganhou nenhuma estrela.
  final bool novo;
  final int nivel;

  /// "Aventureiro". Segue a idade, não o visual.
  final String titulo;
  final int xp;
  final int xpDoProximo;

  /// "a coroa": o que o próximo nível libera. Nulo quando não há item novo.
  final String? libera;

  /// Só os do visual de agora, por nível.
  final List<ItemDoHeroi> itens;

  List<String> get usando => [
    for (final i in itens)
      if (i.temNoHeroi) i.codigo,
  ];

  ItemDoHeroi? item(String codigo) => itens.where((i) => i.codigo == codigo).firstOrNull;
}
