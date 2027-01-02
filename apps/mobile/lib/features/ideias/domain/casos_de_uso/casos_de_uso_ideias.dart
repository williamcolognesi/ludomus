import '../../../../core/erros/falha.dart';
import '../entidades/ideias.dart';
import '../repositorios/ideias_repository.dart';

class CarregarIdeias {
  const CarregarIdeias(this._repo);
  final IdeiasRepository _repo;

  Future<MinhasIdeias> call() => _repo.carregar();
}

/// O limite de ideias esperando é do banco: aqui só se confere o texto.
class SugerirMissao {
  const SugerirMissao(this._repo);
  final IdeiasRepository _repo;

  static const minimoDoTitulo = 3;
  static const limiteDoTitulo = 60;

  static bool curto(String titulo) => titulo.trim().runes.length < minimoDoTitulo;

  Future<void> call(NovaIdeia ideia) async {
    final titulo = ideia.titulo.trim();
    if (curto(titulo) || titulo.runes.length > limiteDoTitulo) {
      throw const Falha('titulo_invalido', 'Conte a sua ideia com $minimoDoTitulo a $limiteDoTitulo letras.');
    }
    await _repo.sugerir(NovaIdeia(titulo: titulo, habilidade: ideia.habilidade, quando: ideia.quando));
  }
}
