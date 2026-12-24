import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/domain/entidades/jogador_do_aparelho.dart';
import 'package:ludomus/features/entrada/presentation/entrada_providers.dart';
import 'package:ludomus/features/entrada/presentation/widgets/senha_de_figuras.dart';
import 'package:ludomus/features/entrada/presentation/widgets/teclado_pin.dart';

/// Abre a tela de senha do jogador, em 390 x 844 como no protótipo.
Future<void> _abrir(
  WidgetTester tester,
  JogadorDoAparelho jogador, {
  Preferencias preferencias = const Preferencias(),
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  final container = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      entradaRepositoryProvider.overrideWithValue(
        EntradaRepositoryFake(
          atraso: Duration.zero,
          jogadores: [
            JogadorDoAparelho(
              id: jogador.id,
              nome: jogador.nome,
              faixa: jogador.faixa,
              modo: jogador.modo,
              temSegredo: true,
              preferencias: preferencias,
            ),
          ],
        ),
      ),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    tester.view.reset();
  });
  await container
      .read(aparelhoProvider.notifier)
      .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LudomusApp()));
  await tester.pumpAndSettle();
  await _tocar(tester, 'Jogar');
  await _tocar(tester, jogador.nome);
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.pumpAndSettle();
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

const _lia = EntradaRepositoryFake.lia;
const _theo = EntradaRepositoryFake.theo;

void main() {
  Iterable<LmCard> espacos(WidgetTester tester) => tester
      .widgetList<LmCard>(find.descendant(of: find.byType(SenhaDeFiguras), matching: find.byType(LmCard)))
      .take(3);
  Size cartao(WidgetTester tester, String figura) =>
      tester.getSize(find.ancestor(of: find.text(figura), matching: find.byType(LmCard)));

  testWidgets('Figuras: medidas do protótipo', (tester) async {
    await _abrir(tester, _lia);
    final cartoes = find.descendant(of: find.byType(SenhaDeFiguras), matching: find.byType(LmCard));
    expect(tester.getSize(cartoes.first), const Size(66, 66));
    expect(cartao(tester, 'Estrela').height, 86);
    expect(cartao(tester, 'Bola').height, 86);
    expect(tester.getSize(find.byType(FilledButton)).height, 54);
    expect(tester.getSize(find.byType(OutlinedButton)).height, 54);
    expect(tester.getSize(find.byTooltip('Voltar para escolher quem vai jogar')), const Size(48, 48));
  });

  testWidgets('Figuras: espaço vazio é tracejado, preenchido é inteiro, e Apagar limpa', (tester) async {
    await _abrir(tester, _lia);
    expect(espacos(tester).map((e) => e.tracejada), [true, true, true]);
    await _tocar(tester, 'Apagar');
    await _tocar(tester, 'Estrela');
    expect(espacos(tester).map((e) => e.tracejada), [false, true, true]);
    await _tocar(tester, 'Apagar');
    expect(espacos(tester).map((e) => e.tracejada), [true, true, true]);
  });

  testWidgets('PIN: medidas do protótipo', (tester) async {
    await _abrir(tester, _theo);
    final teclas = find.descendant(of: find.byType(TecladoPin), matching: find.byType(OutlinedButton));
    expect(teclas, findsNWidgets(11));
    for (final t in teclas.evaluate()) {
      expect(t.size!.height, 66);
    }
    expect(tester.getSize(find.byType(FilledButton)), const Size(318, 54));
  });

  for (final jogador in [_lia, _theo]) {
    for (final tema in LmTema.values) {
      for (final contraste in [false, true]) {
        testWidgets('${jogador.nome}, ${tema.name}${contraste ? ', alto contraste' : ''}: lê bem e usa as suas cores', (
          tester,
        ) async {
          final prefs = Preferencias(tema: tema, altoContraste: contraste);
          await _abrir(tester, jogador, preferencias: prefs);
          final cores = LudomusTheme.para(jogador.faixa, prefs: prefs).extension<LmCores>()!;
          final esqueceu = tester.widget<Text>(find.textContaining('Esqueceu'));
          expect(esqueceu.style!.color, cores.textoSuave);

          // O guia de contraste do Flutter pula botão desligado; aqui ele também precisa ser lido.
          final entrar = tester.widget<Material>(
            find.descendant(of: find.byType(FilledButton), matching: find.byType(Material)).first,
          );
          final a = entrar.color!.computeLuminance();
          final b = entrar.textStyle!.color!.computeLuminance();
          final razao = a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
          expect(razao, greaterThanOrEqualTo(LmTokens.a11yMinContrast));

          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        });
      }
    }
  }
}
