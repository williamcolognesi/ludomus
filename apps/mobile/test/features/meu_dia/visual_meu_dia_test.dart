import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/botao_mais.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/chefe_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/heroi_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/missao_atual_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/resto_do_periodo.dart';

Chefe _chefe(int vida) => Chefe(nome: 'Cogumelo do Depois', habilidade: 'Ordem', vida: vida, vidaTotal: 8);

Missao _missao({int etapas = 3, Prova prova = Prova.nenhuma, StatusMissao status = StatusMissao.aFazer}) => Missao(
  id: 'm',
  titulo: 'Arrumar a cama',
  icone: IconeMissao.cama,
  periodo: Periodo.manha,
  etapas: etapas,
  moedas: 10,
  xp: 15,
  prova: prova,
  status: status,
);

Future<Dia> _dia(String id) => MeuDiaRepositoryFake(atraso: Duration.zero).carregarDia(id);

Dia _com(Dia d, {List<Missao>? missoes, EstrelaDoDia? estrela}) => Dia(
  jogadorId: d.jogadorId,
  jogadorNome: d.jogadorNome,
  faixa: d.faixa,
  data: d.data,
  estrelas: d.estrelas,
  moedas: d.moedas,
  novidades: d.novidades,
  nivel: d.nivel,
  chefe: d.chefe,
  estrela: estrela ?? d.estrela,
  missoes: missoes ?? d.missoes,
);

void main() {
  late final Dia lia;
  late final Dia theo;
  setUpAll(() async {
    lia = await _dia(MeuDiaRepositoryFake.lia);
    theo = await _dia(MeuDiaRepositoryFake.theo);
  });

  Future<void> mostrar(
    WidgetTester tester,
    Widget parte, {
    Faixa faixa = Faixa.kid,
    Preferencias prefs = const Preferencias(),
    bool semMovimento = false,
  }) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: LudomusTheme.para(faixa, prefs: prefs),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: semMovimento),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: parte)),
      ),
    );
  }

  Finder desenho(String nome) => find.byWidgetPredicate(
    (w) =>
        w is SvgPicture &&
        w.bytesLoader is SvgAssetLoader &&
        (w.bytesLoader as SvgAssetLoader).assetName.contains(nome),
  );

  test('a cara do chefe muda na metade, no último quarto e ao ser derrotado', () {
    expect(_chefe(8).humor, HumorDoChefe.convencido);
    expect(_chefe(5).humor, HumorDoChefe.convencido);
    expect(_chefe(4).humor, HumorDoChefe.preocupado);
    expect(_chefe(3).humor, HumorDoChefe.preocupado);
    expect(_chefe(2).humor, HumorDoChefe.assustado);
    expect(_chefe(0).humor, HumorDoChefe.derrotado);
  });

  test('a tela abre no primeiro período com missão para fazer', () async {
    expect(lia.periodoPendente, Periodo.manha);
    expect(theo.periodoPendente, Periodo.tarde);
    expect(_com(lia, missoes: [_missao(status: StatusMissao.feita)]).periodoPendente, isNull);
  });

  testWidgets('chefe: só 11+ vê os números e o prêmio', (tester) async {
    await mostrar(
      tester,
      ChefeCard(chefe: _chefe(5), faixa: Faixa.teen),
      faixa: Faixa.teen,
    );
    expect(find.text('5/8'), findsOneWidget);
    expect(find.text('Prêmio: baú com 5 estrelas'), findsOneWidget);
    expect(desenho('cogumelo_verde_convencido'), findsOneWidget);

    await mostrar(tester, ChefeCard(chefe: _chefe(2), faixa: Faixa.kid));
    expect(find.text('5/8'), findsNothing);
    expect(find.text('Prêmio: baú com 5 estrelas'), findsNothing);
    expect(desenho('cogumelo_laranja_assustado'), findsOneWidget);
  });

  testWidgets('herói comemora só quando a estrela do dia é ganha', (tester) async {
    await mostrar(tester, HeroiCard(dia: lia));
    expect(desenho('fofo/corpo.svg'), findsOneWidget);
    await mostrar(tester, HeroiCard(dia: _com(lia, estrela: const EstrelaDoDia(feitas: 3, meta: 3, ganhou: true))));
    expect(desenho('fofo/corpo_festa.svg'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('até 10 anos, o nível aparece ao tocar no Faísca', (tester) async {
    await mostrar(tester, HeroiCard(dia: lia));
    expect(find.text('Aventureiro · Nível 4'), findsNothing);
    await tester.tap(find.byType(LmHeroi));
    await tester.pumpAndSettle();
    expect(find.text('Aventureiro · Nível 4'), findsOneWidget);
  });

  testWidgets('o balanço do herói para sozinho e não acontece com movimento reduzido', (tester) async {
    await mostrar(tester, HeroiCard(dia: theo), faixa: Faixa.teen, semMovimento: true);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(const SizedBox());
    await mostrar(tester, HeroiCard(dia: theo), faixa: Faixa.teen);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('"Mais" abre as quatro opções e devolve a escolhida', (tester) async {
    String? escolha;
    await mostrar(tester, BotaoMais(aoEscolher: (e) => escolha = e));
    await tester.tap(find.text('Mais'));
    await tester.pumpAndSettle();
    for (final nome in ['Sugerir missão', 'Minhas ideias', 'Combinados da guilda', 'Meu diário', 'Fechar']) {
      expect(find.text(nome), findsOneWidget);
    }
    await tester.tap(find.text('Meu diário'));
    await tester.pumpAndSettle();
    expect(escolha, 'Meu diário');
  });

  testWidgets('missão sem etapas tem um botão só', (tester) async {
    var fez = 0;
    await mostrar(
      tester,
      MissaoAtualCard(
        missao: _missao(etapas: 0, prova: Prova.foto),
        faixa: Faixa.kid,
        periodo: Periodo.manha,
        aoComecar: () {},
        aoJaFiz: () => fez++,
      ),
    );
    expect(find.text('Começar'), findsNothing);
    expect(find.text('Já fiz'), findsNothing);
    await tester.tap(find.text('Terminei e mandar foto'));
    expect(fez, 1);
  });

  testWidgets('a borda soma no tamanho do cartão, como no protótipo', (tester) async {
    await mostrar(tester, const PeriodoSemMissaoCard(texto: 'Manhã concluída. Mandou bem.', feito: true));
    // 64 do conteúdo + 12 e 12 de espaço + 2 e 2 de borda.
    expect(tester.getSize(find.byType(PeriodoSemMissaoCard)).height, 92);

    await mostrar(tester, Align(child: BotaoMais(aoEscolher: (_) {})));
    expect(tester.getSize(find.byType(BotaoMais)), const Size(54, 44));
  });

  testWidgets('XP da missão aparece só para 11+', (tester) async {
    for (final faixa in Faixa.values) {
      await mostrar(
        tester,
        MissaoAtualCard(missao: _missao(), faixa: faixa, periodo: Periodo.manha, aoComecar: () {}, aoJaFiz: () {}),
        faixa: faixa,
      );
      expect(find.text('+15 XP'), faixa == Faixa.teen ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('resto do período: fechado até 10 anos, aberto para 11+', (tester) async {
    Widget resto(Faixa f) => RestoDoPeriodo(key: ValueKey(f), missoes: [_missao()], periodo: Periodo.manha, faixa: f);
    await mostrar(tester, resto(Faixa.teen), faixa: Faixa.teen);
    expect(find.text('Arrumar a cama'), findsOneWidget);
    expect(find.text('Esconder'), findsNothing);

    await mostrar(tester, resto(Faixa.kid));
    expect(find.text('Arrumar a cama'), findsNothing);
    await tester.tap(find.text('Ver o resto da manhã (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Arrumar a cama'), findsOneWidget);
    await tester.tap(find.text('Esconder'));
    await tester.pumpAndSettle();
    expect(find.text('Arrumar a cama'), findsNothing);
  });

  // Estourar a largura derruba o teste sozinho.
  for (final fonte in LmFonte.values) {
    testWidgets('esperando ajuda, com a maior letra e a fonte ${fonte.name}, cabe em 360 de largura', (tester) async {
      for (final faixa in Faixa.values) {
        final prefs = Preferencias(fonte: fonte, tamanho: LmTamanhoLetra.maximo);
        await mostrar(
          tester,
          MissaoAtualCard(
            missao: _missao(),
            faixa: faixa,
            periodo: Periodo.manha,
            ajuda: const PedidoDeAjuda(missaoId: 'm', etapa: 2),
            aoComecar: () {},
            aoJaFiz: () {},
          ),
          faixa: faixa,
          prefs: prefs,
        );
        await mostrar(
          tester,
          BotaoMais(aoEscolher: (_) {}),
          faixa: faixa,
          prefs: prefs,
        );
        await tester.tap(find.text('Mais'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fechar'));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('sem chefe, o card conta quando ele aparece, nas duas idades', (tester) async {
    for (final (faixa, texto) in [
      (Faixa.kid, 'Quando uma habilidade tiver 3 missões, o chefe aparece.'),
      (Faixa.teen, 'Com 3 missões de uma habilidade, o chefe aparece.'),
    ]) {
      await mostrar(tester, ChefeCard(chefe: null, faixa: faixa), faixa: faixa);
      expect(find.text('Sem chefe por enquanto'), findsOneWidget);
      expect(find.textContaining(texto), findsOneWidget);
    }
  });
}
