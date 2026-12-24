import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/foto_sem_localizacao.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/paginas/meu_dia_page.dart';
import 'package:ludomus/features/meu_dia/presentation/rascunho_da_prova.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/quadro_do_arquivo.dart';

import 'captura_fake.dart';

class _Repo extends MeuDiaRepositoryFake {
  _Repo() : super(atraso: Duration.zero);

  Falha? falha;
  final arquivos = <Uint8List?>[];

  @override
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
    Uint8List? arquivo,
  }) async {
    arquivos.add(arquivo);
    if (falha case final f?) throw f;
    return super.concluirMissao(jogadorId: jogadorId, missaoId: missaoId, prova: prova);
  }
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(alvo);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Finder _enviar() => find.widgetWithText(FilledButton, 'Enviar ao Guardião');
bool _podeEnviar(WidgetTester tester) => tester.widget<FilledButton>(_enviar()).onPressed != null;

void main() {
  group('foto sem localização', () {
    /// Uma foto deitada, com GPS e a câmera dizendo "gire 90 graus".
    Uint8List comGps(int largura, int altura) {
      final foto = img.Image(width: largura, height: altura);
      foto.exif.imageIfd['Make'] = 'CelularDaLia';
      foto.exif.imageIfd.orientation = 6;
      foto.exif.gpsIfd['GPSLatitudeRef'] = 'S';
      return img.encodeJpg(foto);
    }

    test('tira GPS, aparelho e todo o EXIF, e guarda a foto em pé', () {
      final original = comGps(40, 30);
      expect(latin1.decode(original), allOf(contains('Exif'), contains('CelularDaLia')));

      final limpa = fotoSemLocalizacao(original)!;
      expect(latin1.decode(limpa), isNot(anyOf(contains('Exif'), contains('CelularDaLia'))));
      final lida = img.decodeJpg(limpa)!;
      expect((lida.width, lida.height), (30, 40));
      expect(lida.exif.gpsIfd.isEmpty, isTrue);
    });

    test('foto grande fica com 1600 no maior lado; pequena não cresce', () {
      final lida = img.decodeJpg(fotoSemLocalizacao(img.encodeJpg(img.Image(width: 3200, height: 1000)))!)!;
      expect((lida.width, lida.height), (1600, 500));
      expect(img.decodeJpg(fotoSemLocalizacao(jpegDeTeste)!)!.width, 8);
    });

    test('arquivo que não é foto: nulo, sem estourar', () {
      expect(fotoSemLocalizacao(Uint8List.fromList(utf8.encode('não sou uma foto'))), isNull);
      expect(fotoSemLocalizacao(Uint8List(0)), isNull);
    });
  });

  group('quadro', () {
    late CapturaFake captura;
    late RascunhoDaProva rascunho;
    bool? resposta;

    setUp(() {
      captura = CapturaFake();
      rascunho = RascunhoDaProva();
      resposta = null;
    });

    Future<void> abrir(
      WidgetTester tester,
      Prova prova, {
      Faixa faixa = Faixa.kid,
      String? pedido,
      Preferencias prefs = const Preferencias(),
    }) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: LudomusTheme.para(faixa, prefs: prefs),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => resposta = await pedirArquivo(
                  context,
                  missao: Missao(
                    id: 'm',
                    titulo: 'Arrumar a cama',
                    icone: IconeMissao.cama,
                    periodo: Periodo.manha,
                    moedas: 10,
                    etapas: 0,
                    prova: prova,
                    pedido: pedido,
                  ),
                  faixa: faixa,
                  rascunho: rascunho,
                  captura: captura,
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await _tocar(tester, find.text('abrir'));
    }

    testWidgets('foto: tirar, ver, tirar de novo e enviar', (tester) async {
      await abrir(tester, Prova.foto, pedido: 'Tire uma foto da cama arrumada.');
      expect(find.text('Mande uma foto'), findsOneWidget);
      expect(find.text('Tire uma foto da cama arrumada.'), findsOneWidget);
      expect(find.textContaining('Fotografe a tarefa, não você.'), findsOneWidget);
      expect(_podeEnviar(tester), isFalse);

      await _tocar(tester, find.text('Tirar foto'));
      expect(find.text('Foto pronta'), findsOneWidget);
      expect(_podeEnviar(tester), isTrue);

      captura.foto = null;
      await _tocar(tester, find.text('Tirar de novo'));
      expect(rascunho.arquivo, jpegDeTeste, reason: 'voltou sem tirar: fica a que tinha');

      await _tocar(tester, _enviar());
      expect(resposta, isTrue);
    });

    testWidgets('cancelar não envia e não perde a foto', (tester) async {
      await abrir(tester, Prova.foto);
      await _tocar(tester, find.text('Tirar foto'));
      await _tocar(tester, find.text('Cancelar'));
      expect(resposta, isFalse);
      await _tocar(tester, find.text('abrir'));
      expect(find.text('Foto pronta'), findsOneWidget);
    });

    testWidgets('sem câmera ou sem microfone, explica o que houve', (tester) async {
      captura.falha = const Falha('microfone_negado', 'Para gravar, o app precisa usar o microfone.');
      await abrir(tester, Prova.audio);
      await _tocar(tester, find.bySemanticsLabel('Gravar áudio'));
      expect(find.text('Para gravar, o app precisa usar o microfone.'), findsOneWidget);
      expect(find.text('Toque para gravar'), findsOneWidget);
    });

    testWidgets('áudio: gravar, parar, ouvir e gravar de novo', (tester) async {
      await abrir(tester, Prova.audio, faixa: Faixa.teen);
      expect(find.text('Grava um áudio contando como foi.'), findsOneWidget);
      await _tocar(tester, find.bySemanticsLabel('Gravar áudio'));
      await tester.pump(const Duration(seconds: 12));
      expect(find.textContaining('Gravando 0:12'), findsOneWidget);
      expect(_podeEnviar(tester), isFalse);
      await _tocar(tester, find.bySemanticsLabel('Parar de gravar'));
      expect(rascunho.arquivo, [1, 2]);
      expect(rascunho.segundos, 12);
      expect(find.text('0:12'), findsOneWidget);

      await _tocar(tester, find.bySemanticsLabel('Ouvir gravação'));
      await _tocar(tester, find.bySemanticsLabel('Parar de ouvir'));
      expect(find.bySemanticsLabel('Ouvir gravação'), findsOneWidget);

      await _tocar(tester, find.text('Gravar de novo'));
      expect(rascunho.arquivo, isNull);
      await _tocar(tester, find.bySemanticsLabel('Parar de gravar'));
    });

    testWidgets('áudio para sozinho em 60 segundos', (tester) async {
      await abrir(tester, Prova.audio);
      await _tocar(tester, find.bySemanticsLabel('Gravar áudio'));
      await tester.pump(const Duration(seconds: 65));
      await tester.pump();
      expect(rascunho.segundos, 60);
      expect(captura.passos, ['começar', 'terminar']);
      expect(find.text('1:00'), findsOneWidget);
    });

    testWidgets('fechar gravando cancela a gravação', (tester) async {
      await abrir(tester, Prova.audio);
      await _tocar(tester, find.bySemanticsLabel('Gravar áudio'));
      await _tocar(tester, find.text('Cancelar'));
      expect(captura.passos, ['começar', 'cancelar']);
    });

    testWidgets('legível, com toques de 44 e sem estourar com letra máxima e alto contraste', (tester) async {
      final alca = tester.ensureSemantics();
      for (final prova in [Prova.foto, Prova.audio]) {
        for (final prefs in const [
          Preferencias(),
          Preferencias(tema: LmTema.escuro),
          Preferencias(tamanho: LmTamanhoLetra.maximo, altoContraste: true),
        ]) {
          for (final pronto in [false, true]) {
            rascunho
              ..arquivo = pronto ? jpegDeTeste : null
              ..segundos = 12;
            await abrir(tester, prova, prefs: prefs);
            await tester.pump(const Duration(seconds: 1));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
      alca.dispose();
    });
  });

  testWidgets('falhou o envio: nada se perde, tenta de novo ou depois', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _Repo()..falha = const Falha.semInternet();
    final captura = CapturaFake();
    final c = ProviderContainer(
      overrides: [
        cofreProvider.overrideWithValue(CofreEmMemoria()),
        meuDiaRepositoryProvider.overrideWithValue(repo),
        capturaDeProvaProvider.overrideWithValue(captura),
      ],
    );
    await c
        .read(aparelhoProvider.notifier)
        .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
    await c
        .read(sessaoJogadorProvider.notifier)
        .entrar(
          const JogadorAtivo(id: MeuDiaRepositoryFake.lia, nome: 'Lia', faixa: Faixa.kid),
          Passe(accessToken: 'x', sessaoId: 's', expiraEm: DateTime.now().toUtc().add(const Duration(hours: 1))),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(theme: LudomusTheme.para(Faixa.kid), home: const MeuDiaPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(captura.passos, ['sobras']);

    await _tocar(tester, find.text('Já fiz'));
    await _tocar(tester, find.text('Tirar foto'));
    await _tocar(tester, _enviar());
    await tester.pumpAndSettle();
    expect(find.text('A foto não foi enviada'), findsOneWidget);
    expect(find.textContaining('Nada foi perdido.'), findsOneWidget);

    await _tocar(tester, find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(repo.arquivos, [jpegDeTeste, jpegDeTeste]);
    await _tocar(tester, find.text('Tentar depois'));
    await tester.pumpAndSettle();
    expect(find.text('A foto não foi enviada'), findsNothing);

    repo.falha = null;
    await _tocar(tester, find.text('Já fiz'));
    expect(find.text('Foto pronta'), findsOneWidget);
    await _tocar(tester, _enviar());
    await tester.pumpAndSettle();
    expect(repo.arquivos.length, 3);
    final cama = c.read(meuDiaProvider).value!.missoes.firstWhere((m) => m.id == 'lia-cama');
    expect(cama.status, StatusMissao.esperandoGuardiao);
    expect(find.text('Enviando ao Guardião...'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
