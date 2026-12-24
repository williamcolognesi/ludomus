import 'dart:math';
import 'dart:typed_data';

import '../../../core/supabase/envio_do_jogador.dart';
import '../domain/entidades/missao.dart';

/// Envia a foto ou o áudio e devolve o caminho para a função `concluir_missao`.
typedef EnviarProva = Future<String> Function(Prova prova, String missaoId, Uint8List arquivo);

/// O caminho diz a guilda e a missão; o banco confere os dois (US-B06).
EnviarProva enviarProvaDaGuilda(String guildaId, EnviarComoJogador enviar) => (prova, missaoId, arquivo) async {
  final sorteio = Random.secure();
  final nome = [for (var i = 0; i < 16; i++) sorteio.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  final foto = prova == Prova.foto;
  final caminho = '$guildaId/$missaoId/$nome.${foto ? 'jpg' : 'm4a'}';
  await enviar(bucket: 'provas', caminho: caminho, bytes: arquivo, tipo: foto ? 'image/jpeg' : 'audio/mp4');
  return caminho;
};
