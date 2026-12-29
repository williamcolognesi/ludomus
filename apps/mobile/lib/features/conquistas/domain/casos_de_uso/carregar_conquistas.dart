import '../entidades/conquistas.dart';
import '../repositorios/conquistas_repository.dart';

class CarregarConquistas {
  const CarregarConquistas(this._repo);
  final ConquistasRepository _repo;

  Future<Conquistas> call() => _repo.carregar();
}
