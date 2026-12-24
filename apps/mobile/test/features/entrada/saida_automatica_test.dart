import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/domain/entidades/jogador_do_aparelho.dart';
import 'package:ludomus/features/entrada/presentation/entrada_providers.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/periodos_tabs.dart';

const _parado = 'Celular da Guilda Souza · sai sozinho após 5 min parado';

Future<ProviderContainer> _abrir(WidgetTester tester, {List<JogadorDoAparelho>? jogadores}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      entradaRepositoryProvider.overrideWithValue(EntradaRepositoryFake(atraso: Duration.zero, jogadores: jogadores)),
      meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
    ],
  );
  await container
      .read(aparelhoProvider.notifier)
      .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LudomusApp()));
  await tester.pumpAndSettle();
  await _tocar(tester, find.text('Jogar'));
  return container;
}

Future<void> _fechar(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox());
  container.dispose();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> _entrarComoLia(WidgetTester tester) async {
  for (final t in ['Lia', 'Estrela', 'Sol', 'Bola', 'Entrar']) {
    await _tocar(tester, find.text(t));
  }
  expect(find.text('Olá, Lia!'), findsOneWidget);
}

Future<void> _esperar(WidgetTester tester, Duration tempo) async {
  await tester.pump(tempo);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Celular da família: sai após 5 min sem toque e a missão continua onde estava', (tester) async {
    final app = await _abrir(tester);
    expect(find.text(_parado), findsOneWidget);
    await _entrarComoLia(tester);

    // Pede ajuda e abre outra aba: nada disso se perde.
    final dia = app.read(meuDiaProvider).value!;
    final aberta = dia.missoes.firstWhere((m) => m.pendente);
    unawaited(app.read(meuDiaProvider.notifier).pedirAjuda(aberta.id, etapa: 2));
    await tester.pumpAndSettle();
    await _tocar(tester, find.descendant(of: find.byType(PeriodosTabs), matching: find.text('Noite')));

    await _esperar(tester, const Duration(minutes: 4, seconds: 50));
    expect(find.text('Olá, Lia!'), findsOneWidget);
    await _esperar(tester, const Duration(seconds: 11));
    expect(find.text('Quem vai jogar?'), findsOneWidget);

    await _entrarComoLia(tester);
    final depois = app.read(meuDiaProvider).value!;
    expect(depois.ajuda?.missaoId, aberta.id);
    expect(depois.ajuda?.etapa, 2);
    expect(tester.widget<PeriodosTabs>(find.byType(PeriodosTabs)).selecionado.name, 'noite');
    await _fechar(tester, app);
  });

  testWidgets('Um toque em qualquer lugar recomeça os 5 minutos', (tester) async {
    final app = await _abrir(tester);
    await _entrarComoLia(tester);
    await _esperar(tester, const Duration(minutes: 4));
    await tester.tapAt(const Offset(4, 400));
    await _esperar(tester, const Duration(minutes: 4));
    expect(find.text('Olá, Lia!'), findsOneWidget);
    await _esperar(tester, const Duration(minutes: 1, seconds: 1));
    expect(find.text('Quem vai jogar?'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('Usar o leitor de tela também conta como uso', (tester) async {
    final alca = tester.ensureSemantics();
    final app = await _abrir(tester);
    await _entrarComoLia(tester);
    await _esperar(tester, const Duration(minutes: 4));
    final no = tester.getSemantics(find.text('Olá, Lia!'));
    tester.platformDispatcher.onSemanticsActionEvent!(
      SemanticsActionEvent(type: SemanticsAction.didGainAccessibilityFocus, viewId: tester.view.viewId, nodeId: no.id),
    );
    await _esperar(tester, const Duration(minutes: 4));
    expect(find.text('Olá, Lia!'), findsOneWidget);
    alca.dispose();
    await _fechar(tester, app);
  });

  testWidgets('Com a janela "Mais" aberta, sai do mesmo jeito', (tester) async {
    final app = await _abrir(tester);
    await _entrarComoLia(tester);
    await _tocar(tester, find.text('Mais'));
    expect(find.byType(BottomSheet), findsOneWidget);
    await _esperar(tester, const Duration(minutes: 5, seconds: 1));
    expect(find.text('Quem vai jogar?'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await _fechar(tester, app);
  });

  testWidgets('Celular do jogador: não sai parado e o rodapé diz de quem é', (tester) async {
    final app = await _abrir(tester, jogadores: const [EntradaRepositoryFake.lia]);
    expect(find.text('Celular de Lia · Guilda Souza'), findsOneWidget);
    expect(find.textContaining('sai sozinho'), findsNothing);
    expect(find.text('Lia entra com a senha de figuras.', findRichText: true), findsOneWidget);
    await _entrarComoLia(tester);
    await _esperar(tester, const Duration(minutes: 30));
    expect(find.text('Olá, Lia!'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('Quem vai jogar? com as medidas do protótipo', (tester) async {
    final app = await _abrir(tester);
    TextStyle estilo(String texto) =>
        tester.renderObject<RenderParagraph>(find.textContaining(texto, findRichText: true)).text.style!;
    LmCard cartao(String texto) =>
        tester.widget(find.ancestor(of: find.textContaining(texto, findRichText: true), matching: find.byType(LmCard)));

    expect(estilo('Área do Guardião').color, LmTokens.webPrimaryStrong);
    expect(IconTheme.of(tester.element(find.byIcon(Icons.lock_outline_rounded))).color, LmTokens.webPrimaryStrong);
    expect(tester.widgetList<LmIcone>(find.byType(LmIcone)).map((i) => i.icone), [LmIcones.voltar, LmIcones.casa]);

    expect(estilo('Cada jogador entra').fontWeight, FontWeight.w600);
    expect(estilo('Cada jogador entra').height, 1.45);
    expect(cartao('Cada jogador entra').raio, 18);
    expect(cartao('Cada jogador entra').padding, const EdgeInsets.symmetric(vertical: 14, horizontal: 16));

    expect(cartao('com o Faísca').raio, 24);
    expect(estilo('com o Faísca').fontWeight, FontWeight.w700);
    expect(estilo('com o Brasa').fontWeight, FontWeight.w700);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await _fechar(tester, app);
  });
}
