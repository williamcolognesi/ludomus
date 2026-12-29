import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/presentation/entrada_providers.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/heroi_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/missao_atual_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/periodos_tabs.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/resto_do_periodo.dart';

import 'captura_fake.dart';

Missao _missao(
  String id, {
  bool deAntes = false,
  Periodo periodo = Periodo.manha,
  StatusMissao status = StatusMissao.aFazer,
  int etapas = 0,
}) => Missao(
  id: id,
  titulo: 'Missão $id',
  icone: IconeMissao.planta,
  periodo: periodo,
  etapas: etapas,
  moedas: 10,
  xp: 15,
  prova: Prova.foto,
  status: status,
  ficouDeAntes: deAntes,
);

void main() {
  late final Dia base;
  setUpAll(() async {
    base = await MeuDiaRepositoryFake(atraso: Duration.zero).carregarDia(MeuDiaRepositoryFake.lia);
  });

  Future<void> mostrar(
    WidgetTester tester,
    Widget parte, {
    Faixa faixa = Faixa.kid,
    Preferencias prefs = const Preferencias(),
  }) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: LudomusTheme.para(faixa, prefs: prefs),
        home: Scaffold(body: SingleChildScrollView(child: parte)),
      ),
    );
  }

  /// Entra no app como a Lia, num dia em que só há a missão que ficou de antes.
  Future<ProviderContainer> abrirMeuDia(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(
      overrides: [
        cofreProvider.overrideWithValue(CofreEmMemoria()),
        entradaRepositoryProvider.overrideWithValue(EntradaRepositoryFake(atraso: Duration.zero)),
        capturaDeProvaProvider.overrideWithValue(CapturaFake()),
        meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero, soFicouDeAntes: true)),
      ],
    );
    await c
        .read(aparelhoProvider.notifier)
        .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const LudomusApp()));
    await tester.pumpAndSettle();
    for (final toque in ['Jogar', 'Lia', 'Estrela', 'Sol', 'Bola', 'Entrar']) {
      await tester.tap(find.text(toque).first);
      await tester.pumpAndSettle();
    }
    return c;
  }

  test('dia só com a missão que ficou de antes não é dia livre', () {
    expect(base.copyWith(missoes: [_missao('a', deAntes: true)]).estado, EstadoDoDia.semPressa);
    expect(base.copyWith(missoes: []).estado, EstadoDoDia.diaLivre);
    expect(base.copyWith(missoes: [_missao('a', deAntes: true), _missao('b')]).estado, EstadoDoDia.normal);
  });

  test('com missões de hoje, a que ficou de antes vem por último e não puxa a aba', () {
    final dia = base.copyWith(
      missoes: [
        _missao('antes', deAntes: true),
        _missao('feita', status: StatusMissao.feita),
        _missao('hoje'),
        _missao('tarde', periodo: Periodo.tarde),
      ],
    );
    expect(dia.doPeriodo(Periodo.manha).map((m) => m.id), ['feita', 'hoje', 'antes']);

    final manhaFeita = base.copyWith(
      missoes: [
        _missao('antes', deAntes: true),
        _missao('tarde', periodo: Periodo.tarde),
      ],
    );
    expect(manhaFeita.periodoPendente, Periodo.tarde);
    expect(base.copyWith(missoes: [_missao('antes', deAntes: true)]).periodoPendente, Periodo.manha);
  });

  testWidgets('mostra a missão sem abas e, feita, dá a estrela com o herói comemorando', (tester) async {
    final c = await abrirMeuDia(tester);
    expect(find.text('Hoje tem só uma missão, sem pressa. Bora?'), findsOneWidget);
    expect(find.text('Faça quando puder: ela vale a estrela do dia.'), findsOneWidget);
    expect(find.text('Quando puder'), findsOneWidget);
    expect(find.text('Com foto · 10 moedas'), findsOneWidget);
    expect(find.text('Sem pressa: ela fica aqui até você fazer.'), findsOneWidget);
    expect(find.byType(PeriodosTabs), findsNothing);
    expect(find.text('Hoje é dia livre!'), findsNothing);

    for (final toque in ['Terminei e mandar foto', 'Tirar foto', 'Enviar ao Guardião']) {
      await tester.tap(find.text(toque));
      await tester.pumpAndSettle();
    }
    expect(find.text('Enviada para o Guardião. Você ganhou a estrela do dia!'), findsOneWidget);
    expect(find.text('Uhuul! Você ganhou a estrela do dia!'), findsOneWidget);
    expect(find.text('Terminei e mandar foto'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is SvgPicture &&
            w.bytesLoader is SvgAssetLoader &&
            (w.bytesLoader as SvgAssetLoader).assetName.contains('fofo/corpo_festa'),
      ),
      findsOneWidget,
    );

    // Fecha tudo aqui para o relógio da saída automática (US-E02) não sobrar.
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets('num dia com outras missões, troca o "Agora" por "Quando puder"', (tester) async {
    Widget cartao(Missao m) =>
        MissaoAtualCard(missao: m, faixa: Faixa.kid, periodo: Periodo.manha, aoComecar: () {}, aoJaFiz: () {});
    await mostrar(tester, cartao(_missao('a', deAntes: true)));
    expect(find.text('Quando puder'), findsOneWidget);
    expect(find.textContaining('Agora'), findsNothing);

    await mostrar(tester, cartao(_missao('a')));
    expect(find.text('Quando puder'), findsNothing);
    expect(find.text('Agora · Manhã'), findsOneWidget);

    await mostrar(
      tester,
      RestoDoPeriodo(missoes: [_missao('a', deAntes: true)], periodo: Periodo.manha, faixa: Faixa.teen),
      faixa: Faixa.teen,
    );
    expect(find.text('quando puder'), findsOneWidget);
  });

  testWidgets('a que vale só hoje ganha a etiqueta e continua com o "Agora", nas duas idades', (tester) async {
    for (final (faixa, id, periodo) in [
      (Faixa.kid, MeuDiaRepositoryFake.lia, 'Manhã'),
      (Faixa.teen, MeuDiaRepositoryFake.theo, 'Tarde'),
    ]) {
      final dia = (await tester.runAsync(
        () => MeuDiaRepositoryFake(atraso: Duration.zero, comUmaSoHoje: true).carregarDia(id),
      ))!;
      expect(dia.estado, EstadoDoDia.normal);
      final periodoDoDia = dia.periodoPendente!;
      final missao = dia.doPeriodo(periodoDoDia).firstWhere((m) => m.pendente);
      for (final prefs in [const Preferencias(), const Preferencias(tamanho: LmTamanhoLetra.maximo)]) {
        await mostrar(
          tester,
          MissaoAtualCard(missao: missao, faixa: faixa, periodo: periodoDoDia, aoComecar: () {}, aoJaFiz: () {}),
          faixa: faixa,
          prefs: prefs,
        );
        expect(find.text('Só hoje'), findsOneWidget);
        expect(find.text('Agora · $periodo'), findsOneWidget);
        expect(find.text('Quando puder'), findsNothing);
      }
    }
  });

  testWidgets('11+ vê o XP e o texto do jeito dele', (tester) async {
    final dia = await tester.runAsync(
      () => MeuDiaRepositoryFake(atraso: Duration.zero, soFicouDeAntes: true).carregarDia(MeuDiaRepositoryFake.theo),
    );
    await mostrar(
      tester,
      Column(
        children: [
          HeroiCard(dia: dia!),
          MissaoSemPressaCard(missao: dia.missoes.single, faixa: Faixa.teen, aoComecar: () {}, aoJaFiz: () {}),
        ],
      ),
      faixa: Faixa.teen,
    );
    expect(find.text('Hoje só tem uma missão, sem pressa. De boa.'), findsOneWidget);
    expect(find.text('Com foto · 15 XP · 10 moedas'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('com duas que ficaram de antes, o texto não fala em uma só', (tester) async {
    final dia = base.copyWith(
      missoes: [_missao('a', deAntes: true), _missao('b', deAntes: true)],
      estrela: const EstrelaDoDia(feitas: 0, meta: 1, ganhou: false),
    );
    await mostrar(tester, HeroiCard(dia: dia));
    expect(find.text('Hoje só tem missões sem pressa. Bora?'), findsOneWidget);
    expect(find.text('Faça quando puder: uma delas já vale a estrela do dia.'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  // Estourar a largura derruba o teste sozinho.
  testWidgets('cabe em 360 de largura com a maior letra, com e sem etapas ou ajuda', (tester) async {
    for (final faixa in Faixa.values) {
      for (final fonte in LmFonte.values) {
        for (final m in [
          _missao('a', deAntes: true),
          _missao('a', deAntes: true, etapas: 3),
          _missao('a', deAntes: true, status: StatusMissao.esperandoGuardiao),
        ]) {
          for (final ajuda in [null, if (m.etapas > 0) const PedidoDeAjuda(missaoId: 'a', etapa: 2)]) {
            await mostrar(
              tester,
              MissaoSemPressaCard(missao: m, faixa: faixa, ajuda: ajuda, aoComecar: () {}, aoJaFiz: () {}),
              faixa: faixa,
              prefs: Preferencias(fonte: fonte, tamanho: LmTamanhoLetra.maximo),
            );
          }
        }
      }
    }
  });
}
