import 'dart:io';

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
import 'package:ludomus/core/tempo/fuso.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/conquistas/data/conquistas_repository_fake.dart';
import 'package:ludomus/features/conquistas/data/conquistas_repository_supabase.dart';
import 'package:ludomus/features/conquistas/domain/casos_de_uso/carregar_conquistas.dart';
import 'package:ludomus/features/conquistas/domain/entidades/conquistas.dart';
import 'package:ludomus/features/conquistas/presentation/conquistas_providers.dart';
import 'package:ludomus/features/conquistas/presentation/textos_conquistas.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

import '../meu_dia/captura_fake.dart';

class _Repo extends ConquistasRepositoryFake {
  _Repo({super.faixa, super.novo}) : super(atraso: Duration.zero);

  Falha? falha;
  int cargas = 0;

  @override
  Future<Conquistas> carregar() async {
    cargas++;
    if (falha case final f?) throw f;
    return super.carregar();
  }
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1700),
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
      conquistasRepositoryProvider.overrideWithValue(repo),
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
  c.read(appRouterProvider).go(Rotas.conquistas);
  await tester.pumpAndSettle();
  return c;
}

Future<void> _fechar(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

Future<void> _acessivel(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

/// Igual à resposta de `minhas_conquistas()` (supabase/migrations/20261231101000_medalhas_conquistas_diario.sql).
Map<String, dynamic> _json() => {
  'nivel': {'numero': 4, 'titulo': 'Aventureiro', 'xp': 10, 'xp_do_proximo': 400},
  'estrelas': 12,
  'novo': false,
  // 2h da manhã em UTC ainda é o dia anterior em Brasília.
  'recado': {'texto': 'Que orgulho!', 'missao': 'Ler', 'de': 'Mãe Ana', 'em': '2026-12-14T02:00:00+00:00'},
  'sei_fazer': [
    {'titulo': 'Tomar banho', 'icone': 'banho', 'desde': '2026-12-01'},
  ],
  'quase_la': {'titulo': 'Arrumar a cama', 'vezes': 11, 'de': 14},
  'habilidades': [
    for (final (codigo, nome) in [
      ('cuidado', 'Cuidado'),
      ('organizacao', 'Organização'),
      ('estudos', 'Estudos'),
      ('nova', 'Nova'),
    ])
      {'codigo': codigo, 'nome': nome, 'nivel': 3, 'xp': 0, 'xp_do_proximo': 150},
  ],
  'medalhas': [
    for (final (codigo, em, faltam) in [
      ('primeira_missao', '2026-11-02T15:00:00+00:00', null),
      ('sete_estrelas', null, 3),
      ('primeiro_chefe', '2026-12-13T15:00:00+00:00', null),
      ('ideia_aprovada', null, null),
      ('semana_cheia', null, null),
      ('dez_estudos', null, 1),
      ('cinquenta', null, 12),
      ('cacador_chefes', null, 3),
      ('medalha_nova', null, null),
    ])
      {'codigo': codigo, 'nome': codigo, 'ganha_em': em, 'faltam': faltam},
  ],
  'chefes': {
    'total': 4,
    'vencidos': [
      {'codigo': 'nuvem', 'nome': 'Nuvem da Distração', 'em': '2026-12-13T15:00:00+00:00', 'vezes': 2},
    ],
  },
  'recordes': {
    'melhor_semana': 6,
    'melhor_mes': {'mes': '2026-11-01', 'missoes': 58},
  },
};

void main() {
  final agora = DateTime.utc(2026, 12, 14, 9);

  group('Dados', () {
    Future<Conquistas> ler(Object? json) => CarregarConquistas(
      ConquistasRepositorySupabase((funcao, [params = const {}]) async {
        expect(funcao, 'minhas_conquistas');
        return json;
      }),
    )();

    test('lê a resposta do banco e deixa de fora o que não conhece', () async {
      final q = await ler(_json());
      expect((q.nivel, q.estrelas, q.novo, q.totalDeChefes, q.melhorSemana), (4, 12, false, 4, 6));
      expect(q.habilidades.map((h) => h.codigo), CodigoDaHabilidade.values);
      expect(q.medalhas.map((m) => m.codigo), CodigoDaMedalha.values);
      expect(q.medalhas.where((m) => m.ganha).length, 2);
      expect(q.recado!.em.day, 13, reason: 'dia de Brasília');
      expect(q.seiFazer.single.desde, DateTime(2026, 12));
      expect((q.quaseLa!.vezes, q.quaseLa!.de), (11, 14));
      expect((q.chefes.single.vezes, q.melhorMes!.missoes, q.melhorMes!.mes.month), (2, 58, 11));
    });

    test('jogador novo: sem recado, quase lá nem recordes', () async {
      final q = await ler(
        _json()..addAll({
          'novo': true,
          'recado': null,
          'quase_la': null,
          'recordes': {'melhor_semana': null, 'melhor_mes': null},
        }),
      );
      expect((q.novo, q.recado, q.quaseLa, q.melhorSemana, q.melhorMes), (true, null, null, null, null));
    });

    test('resposta nula é sessão encerrada', () {
      expect(ler(null), throwsA(isA<Falha>().having((f) => f.acabouASessao, 'acabou', isTrue)));
    });

    test('abre na última medalha ganha, ou na primeira da lista', () async {
      expect((await ler(_json())).medalhaEmDestaque.codigo, CodigoDaMedalha.primeiroChefe);
      final novo = await const ConquistasRepositoryFake(atraso: Duration.zero, novo: true).carregar();
      expect(novo.medalhaEmDestaque.codigo, CodigoDaMedalha.primeiraMissao);
    });
  });

  group('Textos', () {
    test('datas', () {
      expect(diaRelativo(DateTime.utc(2026, 12, 14, 1), agora), 'hoje');
      expect(diaRelativo(DateTime.utc(2026, 12, 13, 23), agora), 'ontem');
      expect(diaRelativo(DateTime.utc(2026, 12, 1), agora), '1º de dez');
      expect(diaDoMes(DateTime.utc(2025, 3, 2), agora, porExtenso: true), '2 de março de 2025');
      expect(nomeDoMes(DateTime.utc(2026, 11)), 'Novembro');
    });

    test('medalha ganha diz quando; a que falta diz como e quantas', () async {
      final kid = await const ConquistasRepositoryFake(atraso: Duration.zero).carregar();
      const textos = TextosConquistas(Faixa.kid);
      String de(CodigoDaMedalha codigo, {DateTime? em, int? faltam}) =>
          textos.medalha(Medalha(codigo: codigo, nome: 'M', ganhaEm: em, faltam: faltam), kid, agora);
      final dia = DateTime.utc(2026, 12, 13);
      expect(de(CodigoDaMedalha.primeiroChefe, em: dia), 'M: venceu o Cogumelo do Depois em 13 de dezembro.');
      expect(de(CodigoDaMedalha.ideiaAprovada), 'M: ainda não. Sugira uma missão e o Guardião aprove.');
      expect(de(CodigoDaMedalha.dezEstudos, faltam: 3), endsWith('10 missões de Estudos confirmadas. Faltam 3.'));
      expect(de(CodigoDaMedalha.cinquenta, faltam: 1), endsWith(' Falta 1.'));
      for (final m in CodigoDaMedalha.values) {
        expect(de(m, em: dia), endsWith(' em 13 de dezembro.'));
      }
      expect(
        const TextosConquistas(
          Faixa.teen,
        ).medalha(const Medalha(codigo: CodigoDaMedalha.dezEstudos, nome: 'M'), kid, agora),
        contains('Intelecto'),
      );
    });

    test('chefe, recado, plural', () {
      final nuvem = ChefeVencido(codigo: 'nuvem', nome: 'Nuvem da Distração', em: agora, vezes: 2);
      expect(TextosConquistas.rotuloDoChefe(nuvem), 'Nuvem da Distração, vencida 2 vezes');
      expect(TextosConquistas.recado(RecadoDoGuardiao(texto: 'x', em: agora), agora), 'Recado · hoje');
      expect(TextosConquistas.estrelas(1), '1 estrela');
      expect(TextosConquistas.chefesVencidos(1), '1 chefe vencido');
      expect(TextosConquistas.chefesVencidos(0), '0 chefes vencidos');
    });
  });

  group('Tela', () {
    testWidgets('mostra tudo e a medalha tocada', (tester) async {
      final c = await _abrir(tester, _Repo());
      for (final texto in [
        'Nível 4',
        '12 estrelas',
        '2 chefes vencidos',
        'Recado · Mãe Ana · ontem',
        'Tomar banho',
        'Quase lá: Arrumar a cama, 11 de 14 dias sem ajuda. Quem decide é o Guardião, junto com você.',
        '140/150 XP',
        '5 de 8',
        '2 de 4',
        '6 estrelas',
      ]) {
        expect(find.text(texto), findsOneWidget, reason: texto);
      }
      expect(find.text('Em breve'), findsNWidgets(2));
      expect(find.textContaining('venceu o Cogumelo do Depois'), findsOneWidget);
      expect(find.byType(AvisoDeComeco), findsNothing);

      await _tocar(tester, '50 missões');
      expect(find.text('50 missões: ainda não. Tenha 50 missões confirmadas. Faltam 12.'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('11+: nomes e jeito de falar da idade', (tester) async {
      final c = await _abrir(tester, _Repo(faixa: Faixa.teen));
      expect(find.textContaining('Vigor'), findsOneWidget);
      expect(find.text('Recado · Pai Carlos · ontem'), findsOneWidget);
      expect(find.textContaining('Você e o Guardião decidem juntos.'), findsOneWidget);
      expect(find.textContaining('derrotou o Cogumelo'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('jogador novo: explica a primeira medalha e não mostra o que ainda não existe', (tester) async {
      final c = await _abrir(tester, _Repo(novo: true));
      expect(find.text('Aqui ficam suas conquistas!'), findsOneWidget);
      expect(find.text('Já sei fazer sozinho'), findsNothing);
      expect(find.textContaining('Recado'), findsNothing);
      expect(find.text('Em breve'), findsNWidgets(4));
      expect(find.text('—'), findsNWidgets(2));
      expect(find.text('0 de 8'), findsOneWidget);
      expect(find.text('Primeira missão: ainda não. Tenha sua primeira missão confirmada.'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem internet: tenta de novo; se atualizar falhar, mantém o que estava', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      expect(find.text('Não conseguimos abrir suas conquistas'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, 'Tentar de novo');
      expect(find.text('Suas habilidades'), findsOneWidget);

      repo.falha = const Falha.semInternet();
      await tester.fling(find.text('Conquistas').first, const Offset(0, 900), 2000);
      await tester.pumpAndSettle();
      expect(find.text('Não deu para atualizar. Confira a internet e tente de novo.'), findsOneWidget);
      expect(find.text('Suas habilidades'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sessão encerrada volta para Quem vai jogar; voltar leva ao Meu dia', (tester) async {
      var c = await _abrir(tester, _Repo());
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Olá, Lia!'), findsOneWidget);
      await _fechar(tester, c);

      c = await _abrir(tester, _Repo()..falha = const Falha.sessaoEncerrada());
      expect(c.read(sessaoJogadorProvider), isNull);
      await _fechar(tester, c);
    });

    testWidgets('leitor de tela', (tester) async {
      final semantica = tester.ensureSemantics();
      final c = await _abrir(tester, _Repo());
      for (final rotulo in [
        'Estudos, nível 3. 140 de 150 XP para o próximo nível',
        'Primeira missão, conquistada',
        'Caçador de chefes, ainda não conquistada',
        'Cogumelo do Depois, vencido',
        'Melhor semana: 6 estrelas',
      ]) {
        expect(find.bySemanticsLabel(rotulo), findsOneWidget, reason: rotulo);
      }
      expect(
        tester.getSemantics(find.bySemanticsLabel('Primeiro chefe, conquistada')),
        isSemantics(isButton: true, isSelected: true, hasTapAction: true),
      );
      await _fechar(tester, c);
      semantica.dispose();
    });

    test('cada chefe tem desenho', () {
      for (final d in ['chefe_misterio_1', 'chefe_misterio_2', 'chefe_monstro', 'chefe_sofa', 'chefe_nuvem']) {
        expect(File('assets/ilustracoes/$d.svg').existsSync(), isTrue, reason: d);
      }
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
        for (final letra in [LmTamanhoLetra.values.first, LmTamanhoLetra.values.last]) {
          for (final novo in [false, true]) {
            final c = await _abrir(
              tester,
              _Repo(faixa: faixa, novo: novo),
              prefs: Preferencias(tema: prefs.tema, altoContraste: prefs.altoContraste, tamanho: letra),
              tela: const Size(320, 3600),
            );
            await _acessivel(tester);
            await _fechar(tester, c);
          }
        }
        semantica.dispose();
      });
    }
  }
}
