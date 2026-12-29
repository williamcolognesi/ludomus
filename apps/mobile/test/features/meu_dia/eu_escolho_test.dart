import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/paginas/meu_dia_page.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/missao_atual_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/opcoes_da_escolha.dart';

import 'captura_fake.dart';

const _livro = 'Ler um livrinho por 15 min';
const _plantas = 'Regar as plantas';
const _pergunta = 'Eu escolho: qual você quer fazer hoje?';

class _Repo extends MeuDiaRepositoryFake {
  _Repo() : super(atraso: Duration.zero, comEscolha: true);

  Falha? falha;
  final escolhas = <int>[];
  int envios = 0;

  @override
  Future<Dia> escolherOpcao({required String jogadorId, required String missaoId, required int opcao}) async {
    if (falha case final f?) throw f;
    escolhas.add(opcao);
    return super.escolherOpcao(jogadorId: jogadorId, missaoId: missaoId, opcao: opcao);
  }

  @override
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
    Uint8List? arquivo,
  }) {
    envios++;
    return super.concluirMissao(jogadorId: jogadorId, missaoId: missaoId, prova: prova, frase: frase, arquivo: arquivo);
  }
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Faixa faixa = Faixa.kid,
  Preferencias prefs = const Preferencias(),
}) async {
  tester.view.physicalSize = const Size(360, 1600);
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
      child: MaterialApp(
        theme: LudomusTheme.para(faixa, prefs: prefs),
        home: const MeuDiaPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Missao _missao({int? escolha, StatusMissao status = StatusMissao.aFazer, bool deAntes = false}) => Missao(
  id: 'm',
  titulo: escolha == null ? 'Eu escolho' : _plantas,
  icone: escolha == null ? IconeMissao.escolha : IconeMissao.planta,
  periodo: Periodo.tarde,
  etapas: 0,
  moedas: 15,
  status: status,
  ficouDeAntes: deAntes,
  opcoes: const [
    OpcaoDeMissao(_livro, IconeMissao.livro),
    OpcaoDeMissao(_plantas, IconeMissao.planta),
    OpcaoDeMissao('Montar um quebra-cabeça', IconeMissao.quebraCabeca),
  ],
  escolha: escolha,
);

List<LmIcones> _icones(WidgetTester tester) => [
  for (final i in tester.widgetList<LmIcone>(
    find.descendant(of: find.byType(OpcoesDaEscolha), matching: find.byType(LmIcone)),
  ))
    i.icone,
];

void main() {
  group('regras', () {
    test('falta escolher só antes da primeira escolha; trocar, só até terminar', () {
      expect((_missao().faltaEscolher, _missao().podeTrocarEscolha), (true, false));
      expect((_missao(escolha: 2).faltaEscolher, _missao(escolha: 2).podeTrocarEscolha), (false, true));
      final feita = _missao(escolha: 2).copyWith(status: StatusMissao.esperandoGuardiao);
      expect(feita.opcoes, isEmpty);
      expect((feita.escolha, feita.podeTrocarEscolha), (2, false));
      // Devolvida, refaz a mesma opção.
      expect(_missao(escolha: 2, status: StatusMissao.devolvida).podeTrocarEscolha, isFalse);
    });

    test('sem escolher, a missão não vai para o servidor', () async {
      final repo = _Repo();
      await expectLater(
        ConcluirMissao(repo).call(jogadorId: MeuDiaRepositoryFake.lia, missao: _missao()),
        throwsA(isA<Falha>().having((f) => f.chave, 'chave', 'escolha_obrigatoria')),
      );
      expect(repo.envios, 0);
    });

    test('só existem as opções que o Guardião escreveu', () async {
      final repo = _Repo();
      for (final opcao in [0, 4]) {
        await expectLater(
          EscolherOpcao(repo).call(jogadorId: MeuDiaRepositoryFake.lia, missao: _missao(), opcao: opcao),
          throwsA(isA<Falha>().having((f) => f.chave, 'chave', 'escolha_invalida')),
        );
      }
      expect(repo.escolhas, isEmpty);
    });
  });

  group('no Meu dia', () {
    testWidgets('escolhe, troca e a missão passa a ser a escolhida', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      expect(find.text(_pergunta), findsOneWidget);
      expect(find.textContaining('Terminei'), findsNothing);
      expect([for (final i in _icones(tester)) i], [LmIcones.livro, LmIcones.planta, LmIcones.quebraCabeca]);

      await tester.tap(find.text(_livro));
      await tester.pumpAndSettle();
      expect(repo.escolhas, [1]);
      expect(find.text(_pergunta), findsNothing);
      expect(find.text(_livro), findsOneWidget);
      expect(find.text('Agora · Manhã · você escolheu'), findsOneWidget);
      expect(find.text('Terminei e mandar áudio'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MissaoAtualCard),
          matching: find.byWidgetPredicate((w) => w is LmIcone && w.icone == LmIcones.livro),
        ),
        findsOneWidget,
        reason: 'a missão usa o ícone da opção',
      );

      await tester.tap(find.text('Escolher outra'));
      await tester.pumpAndSettle();
      expect(find.text(_pergunta), findsOneWidget);
      await tester.tap(find.text(_plantas));
      await tester.pumpAndSettle();
      expect(repo.escolhas, [1, 2]);
      expect(find.text(_pergunta), findsNothing);
      expect(find.text(_plantas), findsOneWidget);
      c.dispose();
    });

    testWidgets('tocar na mesma opção só fecha, sem chamar o servidor', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await tester.tap(find.text(_livro));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher outra'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_livro));
      await tester.pumpAndSettle();
      expect(repo.escolhas, [1]);
      expect(find.text('Escolher outra'), findsOneWidget);
      c.dispose();
    });

    testWidgets('sem internet, avisa e as opções continuam na tela', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      await tester.tap(find.text(_livro));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text(_pergunta), findsOneWidget);
      c.dispose();
    });

    testWidgets('11+: outro jeito de perguntar; feita, não troca mais', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo, faixa: Faixa.teen);
      expect(find.text('Você escolhe: qual vai ser hoje?'), findsOneWidget);
      await tester.tap(find.text('Treino em casa'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terminei'));
      await tester.pumpAndSettle();
      expect(repo.envios, 1);
      expect(find.text('Escolher outra'), findsNothing);
      c.dispose();
    });

    testWidgets('leitor de tela: cada opção é um botão, e a de agora vem marcada', (tester) async {
      final s = tester.ensureSemantics();
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await tester.tap(find.bySemanticsLabel('Opção 2: $_plantas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Escolher outra'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Opção 2: $_plantas')),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Opção 1: $_livro')),
        isSemantics(isButton: true, isSelected: false, hasTapAction: true),
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      s.dispose();
      c.dispose();
    });

    testWidgets('letra muito grande: uma opção embaixo da outra, sem estourar', (tester) async {
      final c = await _abrir(tester, _Repo(), prefs: const Preferencias(tamanho: LmTamanhoLetra.maximo));
      final a = tester.getTopLeft(find.text(_livro)), b = tester.getTopLeft(find.text(_plantas));
      expect(b.dy > a.dy, isTrue);
      expect(tester.takeException(), isNull);
      c.dispose();
    });
  });

  for (final faixa in Faixa.values) {
    for (final tema in LmTema.values) {
      for (final alto in [false, true]) {
        testWidgets('contraste das opções: ${faixa.name}, ${tema.name}, alto contraste $alto', (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: LudomusTheme.para(
                faixa,
                prefs: Preferencias(tema: tema, altoContraste: alto),
              ),
              home: Scaffold(
                body: OpcoesDaEscolha(missao: _missao(escolha: 2), faixa: faixa, aoEscolher: (_) {}),
              ),
            ),
          );
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        });
      }
    }
  }

  testWidgets('a que ficou de antes também deixa escolher', (tester) async {
    int? escolhida;
    await tester.pumpWidget(
      MaterialApp(
        theme: LudomusTheme.para(Faixa.kid),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MissaoSemPressaCard(
              missao: _missao(deAntes: true),
              faixa: Faixa.kid,
              aoComecar: () {},
              aoJaFiz: () {},
              aoEscolher: (o) => escolhida = o,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Quando puder'), findsOneWidget);
    await tester.tap(find.text('Montar um quebra-cabeça'));
    expect(escolhida, 3);
  });
}
