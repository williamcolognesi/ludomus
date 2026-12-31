import '../entidades/diario.dart';
import '../repositorios/diario_repository.dart';

class CarregarDiario {
  const CarregarDiario(this._repo);
  final DiarioRepository _repo;

  Future<Diario> call([DateTime? mes]) => _repo.carregar(mes);
}
