import 'dart:typed_data';

/// Câmera, microfone e alto-falante do celular. Nada fica gravado na galeria nem em arquivo depois do uso.
/// Os erros vêm como `Falha`, com a mensagem pronta.
abstract interface class CapturaDeProva {
  /// JPEG já sem localização. Nulo se o jogador voltou sem tirar.
  Future<Uint8List?> tirarFoto();

  /// Pede o microfone, se precisar, e começa a gravar.
  Future<void> comecarAudio();

  /// Para e devolve o áudio (M4A).
  Future<Uint8List> terminarAudio();
  Future<void> cancelarAudio();

  /// Toca até o fim ou até [pararDeOuvir].
  Future<void> ouvir(Uint8List audio);
  Future<void> pararDeOuvir();

  /// Apaga o que sobrou se o sistema fechou o app no meio de uma captura.
  Future<void> apagarSobras();
}
