import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/router/app_router.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/diario/data/diario_repository_fake.dart';
import 'package:ludomus/features/diario/data/diario_repository_supabase.dart';
import 'package:ludomus/features/diario/domain/casos_de_uso/carregar_diario.dart';
import 'package:ludomus/features/diario/domain/entidades/diario.dart';
import 'package:ludomus/features/diario/presentation/diario_providers.dart';
import 'package:ludomus/features/diario/presentation/textos_diario.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

import '../meu_dia/captura_fake.dart';

class _Repo extends DiarioRepositoryFake {
  _Repo({super.faixa, DateTime? hoje, this.diario})
    : super(atraso: Duration.zero, hoje: hoje ?? DateTime.utc(2026, 12, 14, 9));

  final Diario? diario;
  Falha? falha;

  @override
  Future<Diario> carregar([DateTime? mes]) async {
    if (falha case final f?) throw f;
    return diario ?? await super.carregar(mes);
  }
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1200),
  bool peloMais = false,
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
      diarioRepositoryProvider.overrideWithValue(repo),
      preferenciasAtivasProvider.overrideWithValue(prefs),
    ],
  );
  await c
      .read(aparelhoProvider.notifier)
      .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
  final kid = repo.faixa == Faixa.kid;
  await c
      .read(sessaoJogadorProvider.notifier)
      .entrar(
        JogadorAtivo(
          id: kid ? MeuDiaRepositoryFake.lia : MeuDiaRepositoryFake.theo,
          nome: kid ? 'Lia' : 'Theo',
          faixa: repo.faixa,
        ),
        Passe(accessToken: 'x', sessaoId: 's', expiraEm: DateTime.now().toUtc().add(const Duration(hours: 1))),
      );
  await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const LudomusApp()));
  await tester.pumpAndSettle();
  if (peloMais) {
    await _tocar(tester, find.text('Mais'));
    await _tocar(tester, find.text('Meu diário'));
  } else {
    c.read(appRouterProvider).go(Rotas.diario);
    await tester.pumpAndSettle();
  }
  return c;
}

Future<void> _fechar(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Finder _dia(int dia) => find.byKey(ValueKey(dia));

/// Igual à resposta de `meu_diario()` (supabase/migrations/20270101100000_acompanhamento_visao_geral.sql).
Map<String, dynamic> _json() {
  Map<String, dynamic> missao(String titulo, bool feita, String situacao) => {
    'titulo': titulo,
    'icone': 'bed',
    'feita': feita,
    'situacao': situacao,
  };
  return {
    'mes': '2026-12-01',
    'hoje': '2026-12-14',
    'primeiro_mes': '2026-10-01',
    'estrelas': 1,
    'feitas': 5,
    'dias': [
      {
        'dia': '2026-12-13',
        'feitas': 3,
        'total': 4,
        'estrela': true,
        'missoes': [
          missao('A', true, 'concluida'),
          missao('B', true, 'aguardando'),
          missao('C', true, 'devolvida'),
          missao('D', false, 'nao_feita'),
        ],
      },
      {
        'dia': '2026-12-14',
        'feitas': 2,
        'total': 3,
        'estrela': false,
        'missoes': [missao('E', true, 'devolvida'), missao('F', true, 'concluida'), missao('G', false, 'pendente')],
      },
    ],
  };
}

Diario _diario({required DateTime hoje, DateTime? mes, Map<int, DiaDoDiario> dias = const {}}) => Diario(
  mes: mes ?? DateTime.utc(hoje.year, hoje.month),
  hoje: hoje,
  primeiroMes: DateTime.utc(2026, 11),
  estrelas: 0,
  feitas: 0,
  dias: dias,
);

void main() {
  group('Dados', () {
    Future<Diario> ler(Object? json) => CarregarDiario(
      DiarioRepositorySupabase((funcao, [params = const {}]) async {
        expect(funcao, 'meu_diario');
        expect(params, isEmpty);
        return json;
      }),
    )();

    test('lê a resposta do banco', () async {
      final d = await ler(_json());
      expect([d.estrelas, d.feitas, ...d.dias.keys], [1, 5, 13, 14]);
      expect((d.doDia(13).feitas, d.doDia(13).total, d.doDia(13).estrela), (3, 4, true));
      expect(d.doDia(2).total, 0);
    });

    test('devolvida só pede revisão no dia; depois continua feita', () async {
      final d = await ler(_json());
      expect(d.doDia(13).missoes.map((m) => m.situacao), [
        SituacaoNoDiario.feita,
        SituacaoNoDiario.aguardando,
        SituacaoNoDiario.feita,
        SituacaoNoDiario.naoFeita,
      ]);
      expect(d.doDia(14).missoes.map((m) => m.situacao), [
        SituacaoNoDiario.paraRevisar,
        SituacaoNoDiario.feita,
        SituacaoNoDiario.porFazer,
      ]);
      expect(d.doDia(14).missoes.where((m) => m.feita).length, d.doDia(14).feitas);
    });

    test('pede o mês ao banco', () async {
      final repo = DiarioRepositorySupabase((funcao, [params = const {}]) async {
        expect(params, {'p_mes': '2026-11-01'});
        return _json();
      });
      await CarregarDiario(repo)(DateTime.utc(2026, 11));
    });

    test('as setas vão do mês da primeira missão ao atual', () async {
      expect((await ler(_json())).primeiroMes.month, 10);
      expect((await ler(_json()..remove('primeiro_mes'))).mesAnterior, isNull);
      final hoje = DateTime.utc(2027, 1, 5);
      final janeiro = _diario(hoje: hoje);
      expect((janeiro.mesAnterior, janeiro.mesSeguinte, janeiro.diaInicial), (DateTime.utc(2026, 12), null, 5));
      final novembro = _diario(hoje: hoje, mes: DateTime.utc(2026, 11));
      expect((novembro.mesAnterior, novembro.mesSeguinte), (null, DateTime.utc(2026, 12)));
      expect(novembro.diaInicial, 30);
    });

    test('resposta nula é sessão encerrada', () {
      expect(ler(null), throwsA(isA<Falha>().having((f) => f.acabouASessao, 'acabou', isTrue)));
    });

    test('o calendário começa no domingo e tem os dias do mês', () {
      (int, int) mes(int ano, int mes) {
        final d = _diario(hoje: DateTime.utc(ano, mes, 1));
        return (d.vaziosNoComeco, d.totalDeDias);
      }

      expect(mes(2026, 12), (2, 31), reason: 'terça');
      expect(mes(2026, 11), (0, 30), reason: 'domingo');
      expect(mes(2028, 2), (2, 29), reason: 'bissexto');
      expect(mes(2026, 8), (6, 31), reason: 'sábado: 6 semanas');
      final d = _diario(hoje: DateTime(2026, 12, 14));
      expect([d.jaChegou(13), d.jaChegou(14), d.jaChegou(15)], [true, true, false]);
      expect([d.ehHoje(13), d.ehHoje(14)], [false, true]);
    });
  });

  test('Textos', () {
    final d = _diario(
      hoje: DateTime.utc(2026, 12, 14),
      dias: const {
        1: DiaDoDiario(feitas: 1, total: 1),
        2: DiaDoDiario(total: 2),
        13: DiaDoDiario(feitas: 3, total: 4, estrela: true),
        14: DiaDoDiario(feitas: 1, total: 4),
      },
    );
    expect(TextosDiario.mes(d.mes), 'Dezembro de 2026');
    expect(TextosDiario.titulo(d, 14), 'Hoje, 14 de dezembro');
    expect(TextosDiario.titulo(d, 13), 'Domingo, 13 de dezembro');
    expect(TextosDiario.titulo(d, 1), 'Terça, 1º de dezembro');
    expect(TextosDiario.resumo(d, 14), '1 de 4 missões até agora');
    expect(TextosDiario.resumo(d, 1), '1 de 1 missão');
    expect(TextosDiario.resumo(d, 3), 'Nenhuma missão neste dia.');
    expect(
      [
        for (final dia in [1, 2, 3, 13, 14]) TextosDiario.etiqueta(d, dia),
      ],
      ['1 feita', null, null, 'Ganhou a estrela', 'Em andamento'],
    );
    expect(TextosDiario.rotuloDoDia(d, 14), '14 de dezembro, hoje, 1 missão feita');
    expect(TextosDiario.rotuloDoDia(d, 2), '2 de dezembro', reason: 'dia com 0 feitas não acusa nada');
    expect(TextosDiario.rotuloDoDia(d, 3), '3 de dezembro, nenhuma missão');
    final cedo = _diario(hoje: DateTime.utc(2026, 12, 14), dias: const {14: DiaDoDiario(total: 4)});
    expect(TextosDiario.rotuloDoDia(cedo, 14), '14 de dezembro, hoje, 0 missões feitas');
    expect(TextosDiario.rotuloDoDia(d, 15), '15 de dezembro, ainda não chegou');
    expect(const TextosDiario(Faixa.teen).situacao(SituacaoNoDiario.porFazer), 'Pra fazer');
  });

  group('Tela', () {
    testWidgets('abre pelo Mais, em hoje, e mostra o dia tocado', (tester) async {
      final c = await _abrir(tester, _Repo(), peloMais: true);
      expect(find.text('Dezembro de 2026'), findsOneWidget);
      expect(find.text('Hoje, 14 de dezembro'), findsOneWidget);
      expect(find.text('1 de 4 missões até agora'), findsOneWidget);
      expect(find.text('Aguardando'), findsOneWidget);
      expect(find.text('Para fazer'), findsNWidgets(3));

      await _tocar(tester, _dia(12));
      expect(find.text('Sábado, 12 de dezembro'), findsOneWidget);
      expect(find.text('Ganhou a estrela'), findsOneWidget);
      expect(find.text('Feita'), findsNWidgets(4));

      await _tocar(tester, _dia(13));
      expect(find.text('Nenhuma missão neste dia.'), findsOneWidget);

      await _tocar(tester, _dia(15));
      expect(find.text('Domingo, 13 de dezembro'), findsOneWidget, reason: 'o que não chegou não responde');
      await _fechar(tester, c);
    });

    testWidgets('setas de mês: o que passou abre no último dia, e voltar abre em hoje', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      IconButton seta(String nome) => tester.widget(
        find.ancestor(of: find.byTooltip(nome), matching: find.byType(IconButton)).evaluate().isEmpty
            ? find.descendant(of: find.byTooltip(nome), matching: find.byType(IconButton))
            : find.ancestor(of: find.byTooltip(nome), matching: find.byType(IconButton)),
      );
      expect(seta('Mês seguinte').onPressed, isNull);
      await _tocar(tester, _dia(12));

      repo.falha = const Falha.semInternet();
      await _tocar(tester, find.byTooltip('Mês anterior'));
      expect(find.text('Não conseguimos abrir este mês'), findsOneWidget);
      expect(find.text('Novembro de 2026'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, find.text('Tentar de novo'));
      expect(find.text('Segunda, 30 de novembro'), findsOneWidget);
      expect(seta('Mês anterior').onPressed, isNull, reason: 'é o da primeira missão');

      await _tocar(tester, find.byTooltip('Mês seguinte'));
      expect(find.text('Hoje, 14 de dezembro'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('Hoje, a seta e o voltar do celular levam ao Meu dia', (tester) async {
      for (final voltar in <Future<void> Function()>[
        () => _tocar(tester, find.text('Hoje')),
        () => _tocar(tester, find.byTooltip('Voltar para hoje')),
        () async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
      ]) {
        final c = await _abrir(tester, _Repo());
        await voltar();
        expect(find.text('Olá, Lia!'), findsOneWidget);
        await _fechar(tester, c);
      }
    });

    testWidgets('se o mês vira com a tela aberta, volta para hoje', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, _dia(12));
      c.updateOverrides([
        cofreProvider.overrideWithValue(CofreEmMemoria()),
        capturaDeProvaProvider.overrideWithValue(CapturaFake()),
        meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
        diarioRepositoryProvider.overrideWithValue(_Repo(hoje: DateTime.utc(2027, 1, 1, 9))),
        preferenciasAtivasProvider.overrideWithValue(const Preferencias()),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Hoje, 1º de janeiro'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem internet: tenta de novo; se atualizar falhar, mantém o que estava', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      expect(find.text('Não conseguimos abrir seu diário'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, find.text('Tentar de novo'));
      expect(find.text('Dezembro de 2026'), findsOneWidget);

      repo.falha = const Falha.semInternet();
      await tester.fling(find.text('Dezembro de 2026'), const Offset(0, 900), 2000);
      await tester.pumpAndSettle();
      expect(find.text('Não deu para atualizar. Confira a internet e tente de novo.'), findsOneWidget);
      expect(find.text('Dezembro de 2026'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sessão encerrada volta para Quem vai jogar', (tester) async {
      final c = await _abrir(tester, _Repo()..falha = const Falha.sessaoEncerrada());
      expect(c.read(sessaoJogadorProvider), isNull);
      await _fechar(tester, c);
    });

    testWidgets('leitor de tela', (tester) async {
      final semantica = tester.ensureSemantics();
      final c = await _abrir(tester, _Repo());
      expect(
        tester.getSemantics(find.bySemanticsLabel('14 de dezembro, hoje, 1 missão feita')),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true, isEnabled: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('15 de dezembro, ainda não chegou')),
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
      );
      expect(find.bySemanticsLabel('Escovar os dentes\nAguardando'), findsOneWidget);
      await _fechar(tester, c);
      semantica.dispose();
    });
  });

  for (final faixa in Faixa.values) {
    for (final (nome, prefs) in [
      ('claro', const Preferencias()),
      ('escuro', const Preferencias(tema: LmTema.escuro)),
      ('contraste', const Preferencias(altoContraste: true)),
      ('contraste escuro', const Preferencias(altoContraste: true, tema: LmTema.escuro)),
    ]) {
      testWidgets('acessível: ${faixa.name}, $nome', (tester) async {
        final semantica = tester.ensureSemantics();
        const cheio = DiaDoDiario(feitas: 12, total: 12, estrela: true);
        for (final letra in [LmTamanhoLetra.values.first, LmTamanhoLetra.values.last]) {
          for (final repo in [
            _Repo(faixa: faixa),
            // 6 semanas e um dia com muitas missões.
            _Repo(
              faixa: faixa,
              diario: _diario(hoje: DateTime.utc(2026, 8, 31), dias: const {30: cheio, 31: cheio}),
            ),
          ]) {
            final c = await _abrir(
              tester,
              repo,
              prefs: Preferencias(tema: prefs.tema, altoContraste: prefs.altoContraste, tamanho: letra),
              tela: const Size(320, 1800),
            );
            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            if (repo.diario == null) {
              await _tocar(tester, _dia(12));
              await expectLater(tester, meetsGuideline(textContrastGuideline));
            }
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await _fechar(tester, c);
          }
        }
        semantica.dispose();
      });
    }
  }
}
