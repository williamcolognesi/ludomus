import '../entidades/chefe_visto.dart';

/// Guarda no celular o último chefe que cada jogador viu.
abstract interface class MemoriaDoChefe {
  Future<ChefeVisto?> ler(String jogadorId);
  Future<void> gravar(String jogadorId, ChefeVisto visto);
}
