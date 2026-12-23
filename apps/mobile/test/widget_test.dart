import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/domain/entidades/jogador_do_aparelho.dart';
import 'package:ludomus/features/entrada/presentation/entrada_providers.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

const _aparelho = Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza');

Future<ProviderContainer> _abrir(
  WidgetTester tester, {
  bool conectado = true,
  List<JogadorDoAparelho>? jogadores,
}) async {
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
  if (conectado) await container.read(aparelhoProvider.notifier).conectar(_aparelho);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LudomusApp()));
  await tester.pumpAndSettle();
  return container;
}

/// Fecha a tela e para os relógios (renovar o passe, procurar jogadores).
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

void main() {
  testWidgets('A Lia entra com as figuras e vê o Meu dia', (tester) async {
    final app = await _abrir(tester);
    await _tocar(tester, find.text('Jogar'));
    await _tocar(tester, find.text('Lia'));
    for (final f in ['Estrela', 'Sol', 'Bola']) {
      await _tocar(tester, find.text(f));
    }
    await _tocar(tester, find.text('Entrar'));

    expect(find.text('Olá, Lia!'), findsOneWidget);
    expect(find.text('Cogumelo do Depois'), findsOneWidget);

    await _tocar(tester, find.byTooltip('Trocar de jogador'));
    expect(find.text('Quem vai jogar?'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('O Theo erra o PIN, recebe um aviso gentil e entra', (tester) async {
    final app = await _abrir(tester);
    await _tocar(tester, find.text('Jogar'));
    await _tocar(tester, find.text('Theo'));
    for (final n in ['1', '1', '1', '1']) {
      await _tocar(tester, find.text(n));
    }
    await _tocar(tester, find.text('Entrar'));
    expect(find.text('Não é esse. Tente de novo.'), findsOneWidget);

    for (final n in ['1', '2', '3', '4']) {
      await _tocar(tester, find.text(n));
    }
    await _tocar(tester, find.text('Entrar'));
    expect(find.text('Prêmio: baú com 5 estrelas'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('As preferências valem da senha em diante, nunca antes nem para outro jogador', (tester) async {
    const lia = EntradaRepositoryFake.lia;
    final app = await _abrir(
      tester,
      jogadores: [
        JogadorDoAparelho(
          id: lia.id,
          nome: lia.nome,
          faixa: lia.faixa,
          modo: lia.modo,
          temSegredo: true,
          preferencias: const Preferencias(
            tema: LmTema.escuro,
            fonte: LmFonte.dislexia,
            tamanho: LmTamanhoLetra.maximo,
            menosMovimento: true,
          ),
        ),
        EntradaRepositoryFake.theo,
      ],
    );
    BuildContext em(String texto) => tester.element(find.text(texto));
    Color fundo(String texto) => em(texto).cores.fundo;

    expect(fundo('Jogar'), LmCores.teen.fundo);
    await _tocar(tester, find.text('Jogar'));
    expect(fundo('Quem vai jogar?'), LmCores.teen.fundo);

    await _tocar(tester, find.text('Lia'));
    expect(fundo('Oi, Lia!'), LmCores.kidEscuro.fundo);
    expect(Theme.of(em('Oi, Lia!')).textTheme.bodyLarge!.fontFamily, LmTokens.fontFamilyDislexia);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    for (final f in ['Estrela', 'Sol', 'Bola', 'Entrar']) {
      await _tocar(tester, find.text(f));
    }
    expect(fundo('Olá, Lia!'), LmCores.kidEscuro.fundo);
    expect(MediaQuery.of(em('Olá, Lia!')).disableAnimations, isTrue);

    await _tocar(tester, find.byTooltip('Trocar de jogador'));
    expect(fundo('Quem vai jogar?'), LmCores.teen.fundo);
    await _tocar(tester, find.text('Theo'));
    expect(fundo('E aí, Theo'), LudomusTheme.para(Faixa.teen).extension<LmCores>()!.fundo);
    await _fechar(tester, app);
  });

  testWidgets('Celular novo: o Guardião conecta com o código', (tester) async {
    final app = await _abrir(tester, conectado: false);
    await _tocar(tester, find.text('Jogar'));
    expect(find.text('Este celular ainda não está pronto para jogar'), findsOneWidget);

    await _tocar(tester, find.text('Sou o Guardião: configurar'));
    await tester.enterText(find.byType(TextField), 'abc');
    await _tocar(tester, find.text('Conectar celular'));
    expect(find.textContaining('6 letras e números'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'abc 234');
    await _tocar(tester, find.text('Conectar celular'));
    expect(find.text('Pronto! Este celular agora é da Guilda Souza'), findsOneWidget);

    await _tocar(tester, find.text('Começar'));
    expect(find.text('Lia'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('Guilda sem jogadores explica o que fazer', (tester) async {
    final app = await _abrir(tester, jogadores: const []);
    await _tocar(tester, find.text('Jogar'));
    expect(find.text('Ainda não tem ninguém aqui'), findsOneWidget);
    await _fechar(tester, app);
  });

  testWidgets('Com letra 2x maior, nada estoura e os toques têm 44 ou mais', (tester) async {
    final alca = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final app = await _abrir(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await _tocar(tester, find.text('Jogar'));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await _tocar(tester, find.text('Lia'));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await _tocar(tester, find.byTooltip('Voltar para escolher quem vai jogar'));
    await _tocar(tester, find.text('Theo'));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await _tocar(tester, find.byTooltip('Voltar para escolher quem vai jogar'));
    await _tocar(tester, find.text('Lia'));
    for (final f in ['Estrela', 'Sol', 'Bola', 'Entrar']) {
      await _tocar(tester, find.text(f));
    }
    expect(find.text('Olá, Lia!'), findsOneWidget);
    alca.dispose();
    await _fechar(tester, app);
  });
}
