import '../entidades/ideias.dart';

abstract interface class IdeiasRepository {
  Future<MinhasIdeias> carregar();

  Future<void> sugerir(NovaIdeia ideia);
}
