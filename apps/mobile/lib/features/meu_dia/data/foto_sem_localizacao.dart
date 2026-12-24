import 'dart:typed_data';

import 'package:image/image.dart';

/// O maior lado da foto enviada: dá para ler um caderno e fica longe dos 5 MB.
const ladoMaximoDaFoto = 1600;

/// Refaz a foto só com os pixels: sem localização, data, aparelho nem miniatura (EXIF). Nulo se não abrir.
/// Demora: rode com `compute`.
Uint8List? fotoSemLocalizacao(Uint8List original) {
  final Image? lida;
  try {
    lida = decodeImage(original);
  } catch (_) {
    return null;
  }
  if (lida == null) return null;
  // Gira os pixels antes, porque a posição da câmera também mora no EXIF.
  var foto = bakeOrientation(lida);
  if (foto.width > ladoMaximoDaFoto || foto.height > ladoMaximoDaFoto) {
    foto = foto.width >= foto.height
        ? copyResize(foto, width: ladoMaximoDaFoto, interpolation: Interpolation.average)
        : copyResize(foto, height: ladoMaximoDaFoto, interpolation: Interpolation.average);
  }
  foto
    ..exif = ExifData()
    ..iccProfile = null
    ..textData = null;
  return encodeJpg(foto, quality: 80);
}
