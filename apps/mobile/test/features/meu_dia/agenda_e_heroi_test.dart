import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/heroi/visual_do_heroi.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/paginas/meu_dia_page.dart';
import 'package:ludomus/features/meu_dia/presentation/textos_meu_dia.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/heroi_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/resto_do_periodo.dart';

import 'captura_fake.dart';

/// Os códigos de `itens_heroi`, no banco.
const _doBanco = {
  VisualDoHeroi.fofo: ['laco', 'chapeu_festa', 'oculos_redondos', 'cachecol', 'coroa', 'capa', 'gravata', ..._raros],
  VisualDoHeroi.radical: ['bone', 'tenis', 'oculos_escuros', 'fone', 'skate', 'jaqueta', ..._raros],
};
const _raros = ['oculos_raros', 'brinco', 'chapeu_cogumelo', 'espada', 'dente_morcego'];

const _prova = ItemDaAgenda(id: 'p', titulo: 'Prova de Ciências', faltamDias: 1, horario: '08:00');
const _foto = ItemDaAgenda(id: 'f', titulo: 'Levar uma foto', faltamDias: 5);

Future<void> _mostrar(
  WidgetTester tester,
  Widget parte, {
  Faixa faixa = Faixa.kid,
  Preferencias prefs = const Preferencias(),
}) async {
  tester.view.physicalSize = const Size(320, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: LudomusTheme.para(faixa, prefs: prefs),
      home: Scaffold(body: SingleChildScrollView(child: parte)),
    ),
  );
  await tester.pumpAndSettle();
}

List<String> _camadas(WidgetTester tester) => [
  for (final s in tester.widgetList<SvgPicture>(
    find.descendant(of: find.byType(LmHeroi), matching: find.byType(SvgPicture)),
  ))
    (s.bytesLoader as SvgAssetLoader).assetName.split('/').last.replaceAll('.svg', ''),
];

/// O dia da Lia, com a agenda e as missões que o teste pedir.
class _Repo extends MeuDiaRepositoryFake {
  _Repo(this.muda) : super(atraso: Duration.zero);

  final Dia Function(Dia) muda;

  @override
  Future<Dia> carregarDia(String jogadorId) async => muda(await super.carregarDia(jogadorId));
}

Future<ProviderContainer> _abrirPagina(WidgetTester tester, Dia Function(Dia) muda) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(_Repo(muda)),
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
  return c;
}

void main() {
  group('herói', () {
    test('todo item do banco tem desenho, camada e nome', () {
      for (final MapEntry(key: visual, value: itens) in _doBanco.entries) {
        for (final i in itens) {
          expect(File('assets/heroi/${visual.name}/$i.svg').existsSync(), isTrue, reason: '${visual.name} $i');
          expect(LmHeroi.camadas[visual], contains(i));
          expect(LmHeroi.descricao(visual, [i]), contains('usando'), reason: '${visual.name} $i');
        }
      }
    });

    testWidgets('sem comprar nada, vem sem acessório', (tester) async {
      await _mostrar(tester, const LmHeroi(visual: VisualDoHeroi.fofo));
      expect(_camadas(tester), ['corpo', 'cabeca']);
      await _mostrar(tester, const LmHeroi(visual: VisualDoHeroi.radical));
      expect(_camadas(tester), ['base', 'moletom', 'frente']);
    });

    testWidgets('a capa fica atrás e a coroa na frente; item desconhecido é ignorado', (tester) async {
      await _mostrar(tester, const LmHeroi(visual: VisualDoHeroi.fofo, itens: ['coroa', 'novo', 'capa'], festa: true));
      expect(_camadas(tester), ['capa', 'corpo_festa', 'cabeca_festa', 'coroa']);
      expect(tester.takeException(), isNull);
    });

    test('o leitor de tela diz o que ele está usando', () {
      expect(LmHeroi.descricao(VisualDoHeroi.fofo, []), 'Faísca, o dragãozinho');
      expect(
        LmHeroi.descricao(VisualDoHeroi.fofo, ['laco', 'capa', 'novo', 'brinco']),
        'Faísca, o dragãozinho, usando laço, capa de herói e brinco de argola',
      );
      expect(LmHeroi.descricao(VisualDoHeroi.radical, ['tenis']), 'Brasa, o dragão de moletom, usando tênis neon');
    });

    testWidgets('até 10 anos com o visual Radical mostra o Brasa', (tester) async {
      final semantica = tester.ensureSemantics();
      final lia = await tester.runAsync(
        () => MeuDiaRepositoryFake(atraso: Duration.zero).carregarDia(MeuDiaRepositoryFake.lia),
      );
      await _mostrar(
        tester,
        HeroiCard(
          dia: lia!.copyWith(
            heroi: const Heroi(visual: VisualDoHeroi.radical, usando: ['bone']),
          ),
        ),
      );
      expect(_camadas(tester), ['base', 'moletom', 'frente', 'bone']);
      final heroi = find.bySemanticsLabel('Brasa, o dragão de moletom, usando boné. Toque para ver o seu nível');
      expect(heroi, findsOneWidget);
      await tester.tap(find.byType(LmHeroi));
      await tester.pumpAndSettle();
      expect(find.textContaining('Toque no Brasa para fechar.'), findsOneWidget);
      semantica.dispose();
    });
  });

  group('agenda da escola', () {
    test('quando: hoje, amanhã ou em N dias; a hora só quando está perto', () {
      String quando(int dias, [String? hora]) =>
          TextosMeuDia.quando(ItemDaAgenda(id: 'i', titulo: 't', faltamDias: dias, horario: hora));
      expect(quando(0), 'hoje');
      expect(quando(0, '08:00'), 'hoje às 08:00');
      expect(quando(1, '08:00'), 'amanhã às 08:00');
      expect(quando(2, '08:00'), 'em 2 dias');
      expect(quando(7), 'em 7 dias');
    });

    testWidgets('até 10 anos: entra na conta do resto e aparece ao tocar', (tester) async {
      await _mostrar(
        tester,
        const RestoDoPeriodo(missoes: [], agenda: [_prova, _foto], periodo: Periodo.tarde, faixa: Faixa.kid),
      );
      expect(find.text('Prova de Ciências'), findsNothing);
      await tester.tap(find.text('Ver o resto da tarde (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Prova de Ciências'), findsOneWidget);
      expect(find.text('amanhã às 08:00'), findsOneWidget);
      expect(find.text('em 5 dias'), findsOneWidget);
    });

    for (final faixa in Faixa.values) {
      for (final (nome, prefs) in [
        ('claro', const Preferencias()),
        ('escuro', const Preferencias(tema: LmTema.escuro)),
        ('alto contraste', const Preferencias(altoContraste: true)),
        (
          'escuro, alto contraste e letra máxima',
          const Preferencias(tema: LmTema.escuro, altoContraste: true, tamanho: LmTamanhoLetra.maximo),
        ),
      ]) {
        testWidgets('contraste: ${faixa.name}, $nome', (tester) async {
          await _mostrar(
            tester,
            const AgendaDaEscola(agenda: [_prova, _foto]),
            faixa: faixa,
            prefs: prefs,
          );
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          expect(tester.takeException(), isNull);
        });
      }
    }

    test('sem os óculos em uso, o Brasa comemora sem óculos', () {
      final festa = File('assets/heroi/radical/frente_festa.svg').readAsStringSync();
      expect(festa, isNot(contains('#15151b')), reason: 'nada aparece de graça');
    });

    testWidgets('na página: aparece no dia livre, sem tirar o convite de sugerir', (tester) async {
      final c = await _abrirPagina(tester, (d) => d.copyWith(missoes: [], agenda: [_prova]));
      expect(find.text('Hoje é dia livre!'), findsOneWidget);
      expect(find.text('Sugerir uma missão'), findsOneWidget);
      expect(find.text('Prova de Ciências'), findsOneWidget);
      c.dispose();
    });

    testWidgets('na página: aparece no dia só com missão sem pressa', (tester) async {
      final c = await _abrirPagina(
        tester,
        (d) => d.copyWith(
          agenda: [_prova],
          missoes: const [
            Missao(
              id: 'm',
              titulo: 'Regar as plantas',
              icone: IconeMissao.planta,
              periodo: Periodo.manha,
              etapas: 0,
              moedas: 10,
              ficouDeAntes: true,
            ),
          ],
        ),
      );
      expect(find.text('Quando puder'), findsOneWidget);
      expect(find.text('Prova de Ciências'), findsOneWidget);
      c.dispose();
    });

    testWidgets('na página: está em todos os períodos, e sem agenda não sobra lista vazia', (tester) async {
      Missao missao(Periodo p) =>
          Missao(id: p.name, titulo: 'Missão ${p.name}', icone: IconeMissao.planta, periodo: p, etapas: 0, moedas: 10);
      final missoes = [for (final p in Periodo.values) missao(p)];
      var c = await _abrirPagina(tester, (d) => d.copyWith(missoes: missoes, agenda: [_prova]));
      for (final (aba, nome) in [('Manhã', 'manhã'), ('Tarde', 'tarde'), ('Noite', 'noite')]) {
        await tester.tap(find.text(aba));
        await tester.pumpAndSettle();
        expect(find.text('Ver o resto da $nome (1)'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      c.dispose();

      c = await _abrirPagina(tester, (d) => d.copyWith(missoes: missoes, agenda: []));
      expect(find.byType(RestoDoPeriodo), findsNothing);
      c.dispose();
    });
  });
}
