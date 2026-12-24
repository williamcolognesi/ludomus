import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../../../core/erros/falha.dart';
import '../domain/repositorios/captura_de_prova.dart';
import 'foto_sem_localizacao.dart';

class CapturaDeProvaAparelho implements CapturaDeProva {
  final _camera = ImagePicker();
  AudioRecorder? _gravador;
  AudioPlayer? _tocador;

  static const _prefixo = 'ludomus_prova_';

  @override
  Future<Uint8List?> tirarFoto() async {
    final XFile? arquivo;
    try {
      // O tamanho menor já vem da câmera, para não pesar na memória.
      arquivo = await _camera.pickImage(
        source: ImageSource.camera,
        maxWidth: ladoMaximoDaFoto.toDouble(),
        maxHeight: ladoMaximoDaFoto.toDouble(),
        requestFullMetadata: false,
      );
    } on PlatformException {
      throw const Falha('camera_indisponivel', 'Não consegui abrir a câmera. Tente de novo.');
    }
    if (arquivo == null) return null;
    final Uint8List original;
    try {
      original = await arquivo.readAsBytes();
    } finally {
      await _apagarFoto(arquivo.path);
    }
    final foto = await compute(fotoSemLocalizacao, original);
    if (foto == null) throw const Falha('foto_invalida', 'Essa foto não abriu. Tire outra.');
    return foto;
  }

  /// A câmera deixa duas cópias no cache: a original e a reduzida ("scaled_").
  Future<void> _apagarFoto(String caminho) async {
    final arquivo = File(caminho);
    final nome = arquivo.uri.pathSegments.last;
    await _apagar(arquivo);
    if (nome.startsWith('scaled_')) await _apagar(File('${arquivo.parent.path}/${nome.substring(7)}'));
  }

  Future<void> _apagar(File arquivo) async {
    try {
      if (await arquivo.exists()) await arquivo.delete();
    } on FileSystemException {
      // O cache é do app e o sistema também limpa.
    }
  }

  @override
  Future<void> comecarAudio() async {
    await pararDeOuvir();
    final gravador = _gravador ??= AudioRecorder();
    try {
      if (!await gravador.hasPermission()) {
        throw const Falha(
          'microfone_negado',
          'Para gravar, o app precisa usar o microfone. Peça ajuda ao seu Guardião.',
        );
      }
      await gravador.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100, numChannels: 1),
        path: '${Directory.systemTemp.path}/$_prefixo${DateTime.now().microsecondsSinceEpoch}.m4a',
      );
    } on PlatformException {
      throw _semMicrofone;
    }
  }

  static const _semMicrofone = Falha('microfone_indisponivel', 'Não consegui gravar agora. Tente de novo.');

  @override
  Future<Uint8List> terminarAudio() async {
    try {
      final caminho = await _gravador?.stop();
      if (caminho == null) throw _semMicrofone;
      final arquivo = File(caminho);
      try {
        return await arquivo.readAsBytes();
      } finally {
        await _apagar(arquivo);
      }
    } on PlatformException {
      throw _semMicrofone;
    } on FileSystemException {
      throw _semMicrofone;
    }
  }

  @override
  Future<void> cancelarAudio() async {
    try {
      await _gravador?.cancel();
    } on PlatformException {
      // Já tinha parado.
    }
  }

  @override
  Future<void> ouvir(Uint8List audio) async {
    final tocador = _tocador ??= AudioPlayer();
    try {
      final terminou = tocador.onPlayerStateChanged.firstWhere(
        (e) => e == PlayerState.completed || e == PlayerState.stopped,
      );
      await tocador.play(BytesSource(audio, mimeType: 'audio/mp4'));
      await terminou;
    } catch (_) {
      throw const Falha('audio_nao_toca', 'Não consegui tocar agora, mas o áudio está guardado.');
    }
  }

  @override
  Future<void> pararDeOuvir() async => _tocador?.stop();

  @override
  Future<void> apagarSobras() async {
    try {
      if (Platform.isAndroid) {
        final perdida = await _camera.retrieveLostData();
        for (final f in perdida.files ?? const <XFile>[]) {
          await _apagarFoto(f.path);
        }
      }
      await for (final f in Directory.systemTemp.list()) {
        if (f is File && f.uri.pathSegments.last.startsWith(_prefixo)) await _apagar(f);
      }
    } catch (_) {
      // Na próxima vez que abrir, tenta de novo.
    }
  }

  Future<void> fechar() async {
    await _gravador?.dispose();
    await _tocador?.dispose();
  }
}
