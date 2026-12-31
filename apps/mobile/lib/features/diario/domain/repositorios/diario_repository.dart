import '../entidades/diario.dart';

abstract interface class DiarioRepository {
  /// O mês atual, no horário de Brasília.
  Future<Diario> carregar();
}
