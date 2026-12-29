import '../../../../core/erros/falha.dart';
import '../entidades/loja_do_jogador.dart';
import '../entidades/semana_de_moedas.dart';
import '../repositorios/loja_repository.dart';

class CarregarLoja {
  const CarregarLoja(this._repo);
  final LojaRepository _repo;

  Future<LojaDoJogador> call() => _repo.carregar();
}

/// Troca moedas pela recompensa: vira um pedido para o Guardião.
class TrocarRecompensa {
  const TrocarRecompensa(this._repo);
  final LojaRepository _repo;

  Future<LojaDoJogador> call(Recompensa r) async => r.situacao == SituacaoDaRecompensa.disponivel
      ? _repo.trocar(r.id, preco: r.preco)
      : throw const Falha('recompensa_indisponivel', 'Essa recompensa não dá para trocar agora.');
}

/// Só enquanto o Guardião não respondeu. As moedas voltam na hora.
class CancelarPedido {
  const CancelarPedido(this._repo);
  final LojaRepository _repo;

  Future<LojaDoJogador> call(PedidoDaLoja p) async => p.status == StatusDoPedido.aguardando
      ? _repo.cancelar(p.id)
      : throw const Falha('pedido_resolvido', 'Seu Guardião já respondeu esse pedido.');
}

class CarregarSemanaDeMoedas {
  const CarregarSemanaDeMoedas(this._repo);
  final LojaRepository _repo;

  Future<SemanaDeMoedas> call(int semanasAtras) => _repo.semana(semanasAtras.clamp(0, SemanaDeMoedas.maisAntiga));
}
