import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/router/app_router.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/item_da_ordem.dart';

import 'captura_fake.dart';

const _link = 'Mudar a ordem da noite';
const _pronto = 'Pronto, essa é a minha ordem';
const _titulo = 'Em que ordem você quer fazer?';
const _fechada = 'Agora não dá para mudar a ordem. Dá para mudar antes de começar, quando o seu Guardião deixa.';

class _Repo extends MeuDiaRepositoryFake {
  _Repo() : super(atraso: Duration.zero, comOrdem: true);

  Falha? falha;
  final ordens = <List<String>>[];

  /// Muda o dia que o servidor devolve, como se algo tivesse acontecido fora do celular.
  Dia Function(Dia)? mudarDia;

  @override
  Future<Dia> carregarDia(String jogadorId) async {
    final dia = await super.carregarDia(jogadorId);
    return mudarDia?.call(dia) ?? dia;
  }

  @override
  Future<Dia> mudarOrdem({required String jogadorId, required Periodo periodo, required List<String> missoes}) async {
    if (falha case final f?) throw f;
    ordens.add(missoes);
    return super.mudarOrdem(jogadorId: jogadorId, periodo: periodo, missoes: missoes);
  }
}

Missao _missao(
  String id, {
  Periodo periodo = Periodo.noite,
  StatusMissao status = StatusMissao.aFazer,
  bool deAntes = false,
}) => Missao(
  id: id,
  titulo: id,
  icone: IconeMissao.livro,
  periodo: periodo,
  etapas: 0,
  moedas: 5,
  status: status,
  ficouDeAntes: deAntes,
);

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Faixa faixa = Faixa.kid,
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1000),
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(repo),
    ],
  );
  await c
      .read(aparelhoProvider.notifier)
      .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
  final kid = faixa == Faixa.kid;
  await c
      .read(sessaoJogadorProvider.notifier)
      .entrar(
        JogadorAtivo(
          id: kid ? MeuDiaRepositoryFake.lia : MeuDiaRepositoryFake.theo,
          nome: kid ? 'Lia' : 'Theo',
          faixa: faixa,
        ),
        Passe(accessToken: 'x', sessaoId: 's', expiraEm: DateTime.now().toUtc().add(const Duration(hours: 1))),
      );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        theme: LudomusTheme.para(faixa, prefs: prefs),
        routerConfig: c.read(appRouterProvider),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

/// Desmonta antes de soltar o roteador.
Future<void> _fechar(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

/// Direto pela rota, como o link faz.
Future<void> _irParaAOrdem(WidgetTester tester, ProviderContainer c) async {
  c.read(appRouterProvider).go(Rotas.ordem('noite'));
  await tester.pumpAndSettle();
}

List<String> _lista(WidgetTester tester) => [
  for (final i in tester.widgetList<ItemDaOrdem>(find.byType(ItemDaOrdem))) i.missao.titulo,
];

void main() {
  group('regras', () {
    final base = Dia(
      jogadorId: 'j',
      jogadorNome: 'Lia',
      faixa: Faixa.kid,
      data: DateTime(2026, 12, 28),
      estrelas: 0,
      moedas: 0,
      novidades: 0,
      estrela: const EstrelaDoDia(feitas: 0, meta: 1, ganhou: false),
      missoes: const [],
      podeOrdenar: const {Periodo.noite},
    );

    test('só com o período liberado e 2 missões ou mais por fazer', () {
      final duas = base.copyWith(
        missoes: [
          _missao('a'),
          _missao('b'),
          _missao('c', periodo: Periodo.tarde),
        ],
      );
      expect(duas.podeMudarOrdem(Periodo.noite), isTrue);
      expect(duas.podeMudarOrdem(Periodo.tarde), isFalse);
      expect(duas.copyWith(podeOrdenar: {}).podeMudarOrdem(Periodo.noite), isFalse);
      expect(base.copyWith(missoes: [_missao('a')]).podeMudarOrdem(Periodo.noite), isFalse);
    });

    test('a que ficou de antes é sem pressa: não entra na ordem', () {
      final dia = base.copyWith(missoes: [_missao('antes', deAntes: true), _missao('a'), _missao('b')]);
      expect(dia.paraOrdenar(Periodo.noite).map((m) => m.id), ['a', 'b']);
      expect(
        base.copyWith(missoes: [_missao('antes', deAntes: true), _missao('a')]).podeMudarOrdem(Periodo.noite),
        isFalse,
      );
    });

    test('ordem com menos de 2 ou repetida não vai para o servidor', () async {
      final repo = _Repo();
      final mudar = MudarOrdem(repo);
      for (final ids in [
        <String>[],
        ['a'],
        ['a', 'a'],
      ]) {
        await expectLater(
          mudar(jogadorId: MeuDiaRepositoryFake.lia, periodo: Periodo.noite, missoes: ids),
          throwsA(isA<Falha>().having((f) => f.chave, 'chave', 'ordem_invalida')),
        );
      }
      expect(repo.ordens, isEmpty);
    });
  });

  testWidgets('arruma, salva e a primeira vira a missão em destaque; feita, o link some', (tester) async {
    final repo = _Repo();
    final c = await _abrir(tester, repo);
    expect(find.text(_link), findsNothing, reason: 'na manhã a ordem é do Guardião');
    await _tocar(tester, find.text('Noite'));
    await _tocar(tester, find.text(_link));
    expect(find.text(_titulo), findsOneWidget);
    expect(find.text('Eu escolho · Noite'), findsOneWidget);
    expect(_lista(tester), ['Tomar banho', 'Guardar os brinquedos', 'Vestir o pijama']);

    await _tocar(tester, find.byTooltip('Subir Vestir o pijama'));
    expect(find.text('Vestir o pijama agora é a número 2.'), findsOneWidget);
    await _tocar(tester, find.byTooltip('Descer Tomar banho'));
    expect(_lista(tester), ['Vestir o pijama', 'Tomar banho', 'Guardar os brinquedos']);
    expect(repo.ordens, isEmpty, reason: 'só vai ao servidor no Pronto');

    await _tocar(tester, find.text(_pronto));
    expect(repo.ordens, [
      ['roupa', 'banho', 'brinquedos'],
    ]);
    expect(find.text('Combinado! Primeiro: vestir o pijama. Você pode mudar a ordem até começar.'), findsOneWidget);
    expect(find.text(_pronto), findsNothing);

    // Mexer de novo volta a pedir o Pronto.
    await _tocar(tester, find.byTooltip('Subir Tomar banho'));
    expect(find.text(_pronto), findsOneWidget);
    await _tocar(tester, find.text(_pronto));

    await _tocar(tester, find.text('Voltar para o Meu dia'));
    expect(find.text('Agora · Noite'), findsOneWidget, reason: 'volta na mesma aba');
    expect(find.text('Tomar banho'), findsOneWidget);
    expect(find.text(_link), findsOneWidget, reason: 'dá para mudar até começar');
    await _tocar(tester, find.text('Terminei'));
    expect(find.text(_link), findsNothing);
    await _fechar(tester, c);
  });

  testWidgets('a primeira não sobe e a última não desce', (tester) async {
    final c = await _abrir(tester, _Repo());
    await _irParaAOrdem(tester, c);
    bool ligada(String rotulo) =>
        tester
            .widget<IconButton>(find.ancestor(of: find.byTooltip(rotulo), matching: find.byType(IconButton)).first)
            .onPressed !=
        null;
    expect(ligada('Subir Tomar banho'), isFalse);
    expect(ligada('Descer Tomar banho'), isTrue);
    expect(ligada('Subir Vestir o pijama'), isTrue);
    expect(ligada('Descer Vestir o pijama'), isFalse);
    await _fechar(tester, c);
  });

  testWidgets('sem internet, avisa e guarda a ordem na tela para tentar de novo', (tester) async {
    final repo = _Repo()..falha = const Falha.semInternet();
    final c = await _abrir(tester, repo);
    await _irParaAOrdem(tester, c);
    await _tocar(tester, find.byTooltip('Descer Tomar banho'));
    await _tocar(tester, find.text(_pronto));
    expect(find.text('Confira a internet e tente de novo.'), findsWidgets);
    expect(_lista(tester).first, 'Guardar os brinquedos');
    repo.falha = null;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _tocar(tester, find.text(_pronto));
    expect(repo.ordens.single.first, 'brinquedos');
    await _fechar(tester, c);
  });

  testWidgets('começou em outro celular: mostra que não dá mais, sem perder nada', (tester) async {
    final repo = _Repo();
    final c = await _abrir(tester, repo);
    await _irParaAOrdem(tester, c);
    repo
      ..falha = const Falha('periodo_comecou', 'Você já começou esse período. Amanhã dá para mudar de novo.')
      ..mudarDia = (dia) => dia.copyWith(podeOrdenar: {});
    await _tocar(tester, find.text(_pronto));
    expect(find.text(_fechada), findsOneWidget);
    await _tocar(tester, find.text('Voltar para o Meu dia'));
    expect(find.text('Olá, Lia!'), findsOneWidget);
    await _fechar(tester, c);
  });

  testWidgets('missão nova com a tela aberta vai para o fim, sem desfazer a ordem', (tester) async {
    final repo = _Repo();
    final c = await _abrir(tester, repo);
    await _irParaAOrdem(tester, c);
    await _tocar(tester, find.byTooltip('Descer Tomar banho'));
    repo.mudarDia = (dia) => dia.copyWith(missoes: [_missao('Nova'), ...dia.missoes.where((m) => m.id != 'roupa')]);
    c.invalidate(meuDiaProvider);
    await tester.pumpAndSettle();
    expect(_lista(tester), ['Guardar os brinquedos', 'Tomar banho', 'Nova']);
    await _fechar(tester, c);
  });

  testWidgets('período que não existe ou não está liberado não quebra', (tester) async {
    final c = await _abrir(tester, _Repo());
    for (final p in ['manha', 'xyz']) {
      c.read(appRouterProvider).go(Rotas.ordem(p));
      await tester.pumpAndSettle();
      expect(find.text(_fechada), findsOneWidget);
    }
    await _fechar(tester, c);
  });

  testWidgets('sem jogador, a tela da ordem volta para Quem vai jogar', (tester) async {
    final c = await _abrir(tester, _Repo());
    await _irParaAOrdem(tester, c);
    await c.read(sessaoJogadorProvider.notifier).sair();
    await tester.pumpAndSettle();
    expect(find.text(_titulo), findsNothing);
    final GoRouter rota = c.read(appRouterProvider);
    expect(rota.state.matchedLocation, Rotas.quemVaiJogar);
    await _fechar(tester, c);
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
      testWidgets('acessibilidade: ${faixa.name}, $nome', (tester) async {
        final semantica = tester.ensureSemantics();
        final c = await _abrir(tester, _Repo(), faixa: faixa, prefs: prefs, tela: const Size(320, 1600));
        await _tocar(tester, find.text('Noite'));
        Future<void> conferir() async {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(tester.takeException(), isNull);
        }

        await conferir();
        await _tocar(tester, find.text(_link));
        expect(find.bySemanticsLabel('1. Tomar banho'), findsOneWidget);
        await _tocar(tester, find.byTooltip('Descer Tomar banho'));
        await conferir();
        await _tocar(tester, find.text(_pronto));
        await conferir();
        c.read(appRouterProvider).go(Rotas.ordem('manha'));
        await tester.pumpAndSettle();
        expect(find.text(_fechada), findsOneWidget);
        await conferir();
        semantica.dispose();
        await _fechar(tester, c);
      });
    }
  }
}
