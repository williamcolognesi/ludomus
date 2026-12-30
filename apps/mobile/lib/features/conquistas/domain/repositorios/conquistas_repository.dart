import '../entidades/conquistas.dart';

abstract interface class ConquistasRepository {
  Future<Conquistas> carregar();
}
