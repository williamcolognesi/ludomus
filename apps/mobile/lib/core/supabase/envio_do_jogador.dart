import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../erros/falha.dart';
import '../sessao/sessao_jogador.dart';
import 'com_passe.dart';

/// Envia um arquivo para um bucket privado como o jogador que está no app.
typedef EnviarComoJogador =
    Future<void> Function({
      required String bucket,
      required String caminho,
      required Uint8List bytes,
      required String tipo,
    });

final enviarComoJogadorProvider = Provider<EnviarComoJogador>(
  (ref) => ({required bucket, required caminho, required bytes, required tipo}) async {
    final passe = ref.read(sessaoJogadorProvider.notifier).passe;
    if (passe == null) throw const Falha.sessaoEncerrada();
    try {
      await comPasse(
        passe,
        (cliente) =>
            cliente.storage.from(bucket).uploadBinary(caminho, bytes, fileOptions: FileOptions(contentType: tipo)),
        limite: const Duration(seconds: 60),
      );
    } on StorageException {
      throw const Falha('envio_recusado', 'Não deu certo agora. Tente de novo.');
    } catch (_) {
      throw const Falha.semInternet();
    }
  },
);
