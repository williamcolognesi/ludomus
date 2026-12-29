/// Na ordem dos filtros da Loja.
enum CategoriaDaRecompensa { tela, diversao, comida, amigos, passeio }

enum LimiteDeTrocas { semLimite, semana, mes }

enum SituacaoDaRecompensa {
  disponivel,

  /// Já tem um pedido desta recompensa com o Guardião.
  esperando,

  /// Já trocou nesta semana ou neste mês.
  limite,
  semSaldo,
}

class Recompensa {
  const Recompensa({
    required this.id,
    required this.titulo,
    required this.categoria,
    required this.preco,
    required this.limite,
    required this.faltam,
    required this.situacao,
  });

  final String id;
  final String titulo;
  final CategoriaDaRecompensa categoria;
  final int preco;
  final LimiteDeTrocas limite;

  /// Moedas que faltam; 0 quando o saldo dá.
  final int faltam;
  final SituacaoDaRecompensa situacao;
}

enum StatusDoPedido { aguardando, entregue, recusado, cancelado }

/// Pedido esperando, ou resolvido hoje.
class PedidoDaLoja {
  const PedidoDaLoja({required this.id, required this.titulo, required this.preco, required this.status, this.recado});

  final String id;
  final String titulo;
  final int preco;
  final StatusDoPedido status;

  /// Do Guardião, quando recusou.
  final String? recado;
}

class LojaDoJogador {
  const LojaDoJogador({required this.moedas, required this.recompensas, required this.pedidos});

  final int moedas;

  /// Da mais barata para a mais cara.
  final List<Recompensa> recompensas;
  final List<PedidoDaLoja> pedidos;
}
