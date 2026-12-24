import 'dart:async';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/features/meu_dia/domain/repositorios/captura_de_prova.dart';

final jpegDeTeste = img.encodeJpg(img.Image(width: 8, height: 6));

class CapturaFake implements CapturaDeProva {
  Uint8List? foto = jpegDeTeste;
  Falha? falha;
  final passos = <String>[];
  Completer<void>? tocando;

  @override
  Future<Uint8List?> tirarFoto() async {
    if (falha case final f?) throw f;
    return foto;
  }

  @override
  Future<void> comecarAudio() async {
    if (falha case final f?) throw f;
    passos.add('começar');
  }

  @override
  Future<Uint8List> terminarAudio() async {
    passos.add('terminar');
    return Uint8List.fromList([1, 2]);
  }

  @override
  Future<void> cancelarAudio() async => passos.add('cancelar');

  @override
  Future<void> ouvir(Uint8List audio) => (tocando = Completer<void>()).future;

  @override
  Future<void> pararDeOuvir() async => tocando?.complete();

  @override
  Future<void> apagarSobras() async => passos.add('sobras');
}
