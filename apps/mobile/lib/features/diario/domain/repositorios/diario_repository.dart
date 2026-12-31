import '../entidades/diario.dart';

abstract interface class DiarioRepository {
  /// Sem [mes], o atual no horário de Brasília.
  Future<Diario> carregar([DateTime? mes]);
}
