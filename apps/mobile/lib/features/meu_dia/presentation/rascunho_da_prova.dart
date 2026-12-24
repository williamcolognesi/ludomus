import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// O que o jogador já preparou para uma missão. Vive só na memória, até enviar ou sair do Meu dia:
/// fechar o quadro ou ficar sem internet não apaga.
class RascunhoDaProva {
  final frase = TextEditingController();

  /// A foto ou o áudio.
  Uint8List? arquivo;

  /// Duração do áudio.
  int segundos = 0;

  void limpar() {
    frase.clear();
    arquivo = null;
    segundos = 0;
  }

  void dispose() {
    arquivo = null;
    frase.dispose();
  }
}
