import '../../../../core/erros/falha.dart';
import '../../../../core/sessao/aparelho.dart';
import '../../../../core/sessao/passe.dart';
import '../entidades/figura.dart';
import '../entidades/jogador_do_aparelho.dart';
import '../repositorios/entrada_repository.dart';

class ConectarCelular {
  const ConectarCelular(this._repo);

  static const tamanhoDoCodigo = 6;

  final EntradaRepository _repo;

  /// Aceita minúsculas, espaços e hífen, como a pessoa copiou do painel.
  static String arrumar(String codigo) => codigo.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  Future<Aparelho> call(String codigo) async {
    final arrumado = arrumar(codigo);
    if (arrumado.length != tamanhoDoCodigo) {
      throw const Falha('codigo_invalido', 'O código tem 6 letras e números. Confira no painel.');
    }
    return _repo.conectar(arrumado);
  }
}

class ListarJogadores {
  const ListarJogadores(this._repo);

  final EntradaRepository _repo;

  Future<List<JogadorDoAparelho>> call(Aparelho aparelho) => _repo.listarJogadores(aparelho);
}

class EntrarNoJogo {
  const EntrarNoJogo(this._repo);

  static const quantasFiguras = 3;
  static const tamanhoDoPin = 4;

  final EntradaRepository _repo;

  Future<Passe> comFiguras(Aparelho aparelho, JogadorDoAparelho jogador, List<Figura> figuras) {
    if (figuras.length != quantasFiguras) {
      throw const Falha('segredo_invalido', 'Escolha as suas 3 figuras.');
    }
    return _entrar(aparelho, jogador, figuras.map((f) => f.name).join(','));
  }

  Future<Passe> comPin(Aparelho aparelho, JogadorDoAparelho jogador, String pin) {
    if (!RegExp('^[0-9]{$tamanhoDoPin}\$').hasMatch(pin)) {
      throw const Falha('segredo_invalido', 'O PIN tem 4 números.');
    }
    return _entrar(aparelho, jogador, pin);
  }

  Future<Passe> _entrar(Aparelho aparelho, JogadorDoAparelho jogador, String segredo) =>
      _repo.entrar(aparelho: aparelho, jogadorId: jogador.id, segredo: segredo);
}
