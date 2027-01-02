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
import 'package:ludomus/features/ideias/data/ideias_repository_fake.dart';
import 'package:ludomus/features/ideias/data/ideias_repository_supabase.dart';
import 'package:ludomus/features/ideias/domain/casos_de_uso/casos_de_uso_ideias.dart';
import 'package:ludomus/features/ideias/domain/entidades/ideias.dart';
import 'package:ludomus/features/ideias/presentation/ideias_providers.dart';
import 'package:ludomus/features/ideias/presentation/textos_ideias.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

import '../meu_dia/captura_fake.dart';

class _Repo extends IdeiasRepositoryFake {
  _Repo({super.faixa, super.novo}) : super(atraso: Duration.zero);

  Falha? falha;
  Falha? falhaAoEnviar;
  final enviadas = <NovaIdeia>[];

  @override
  Future<MinhasIdeias> carregar() async {
    if (falha case final f?) throw f;
    return super.carregar();
  }

  @override
  Future<void> sugerir(NovaIdeia ideia) async {
    if (falhaAoEnviar case final f?) throw f;
    enviadas.add(ideia);
    await super.sugerir(ideia);
  }

  Future<void> encher() async {
    for (final titulo in ['Separar brinquedos para doar', 'Montar um quebra-cabeça com a vó']) {
      await super.sugerir(
        NovaIdeia(titulo: titulo, habilidade: HabilidadeDaIdeia.organizacao, quando: QuandoFazer.semana),
      );
    }
  }
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1200),
  String rota = Rotas.ideias,
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
      ideiasRepositoryProvider.overrideWithValue(repo),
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
  if (rota != Rotas.meuDia) {
    c.read(appRouterProvider).go(rota);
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

ButtonStyleButton _botao(WidgetTester tester, String texto) =>
    tester.widget(find.ancestor(of: find.text(texto), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)));

/// Igual à resposta de `minhas_ideias()` (supabase/migrations/20270104100000_minhas_ideias_situacao.sql).
Map<String, dynamic> _json() {
  Map<String, dynamic> ideia(String id, String status, [Map<String, dynamic>? missao]) => {
    'id': id,
    'titulo': 'Ideia $id',
    'habilidade': 'cuidado',
    'quando': 'semana',
    'status': status,
    'enviada_em': '2026-12-14',
    'recado': status == 'para_depois' ? 'No sábado!' : null,
    'de': status == 'esperando' ? null : 'Mãe Ana',
    'missao': missao,
  };
  Map<String, dynamic> missao(String situacao, {String? feitaEm}) => {
    'data': '2026-12-19',
    'periodo': 'tarde',
    'moedas': 10,
    'xp': 15,
    'situacao': situacao,
    'feita_em': feitaEm,
  };
  return {
    'esperando': 1,
    'limite': 3,
    'pode_sugerir': true,
    'ideias': [
      ideia('a', 'esperando'),
      ideia('b', 'virou_missao', missao('vai_aparecer')),
      ideia('c', 'virou_missao', missao('feita', feitaEm: '2026-12-19')),
      ideia('d', 'virou_missao', missao('algo_novo')),
      ideia('e', 'virou_missao'),
      ideia('f', 'para_depois'),
      ideia('g', 'status_novo'),
    ],
  };
}

void main() {
  group('Dados', () {
    test('lê a resposta do banco e deixa de fora o que não conhece', () async {
      final m = await CarregarIdeias(
        IdeiasRepositorySupabase((funcao, [params = const {}]) async {
          expect(funcao, 'minhas_ideias');
          return _json();
        }),
      )();
      expect((m.esperando, m.limite, m.podeSugerir), (1, 3, true));
      expect(m.ideias.map((i) => i.id), ['a', 'b', 'c', 'd', 'e', 'f']);
      expect(m.ideias.map((i) => i.missao?.situacao), [
        null,
        SituacaoDaMissao.vaiAparecer,
        SituacaoDaMissao.feita,
        SituacaoDaMissao.saiu,
        null,
        null,
      ]);
      expect((m.ideias.last.recado, m.ideias.last.de), ('No sábado!', 'Mãe Ana'));
    });

    test('resposta nula é sessão encerrada', () {
      final repo = IdeiasRepositorySupabase((_, [_ = const {}]) async => null);
      expect(repo.carregar(), throwsA(isA<Falha>().having((f) => f.acabouASessao, 'acabou', isTrue)));
    });

    test('manda a ideia com os nomes do banco e o texto limpo', () async {
      final repo = IdeiasRepositorySupabase((funcao, [params = const {}]) async {
        expect(funcao, 'sugerir_missao');
        expect(params, {'p_titulo': 'Bolo', 'p_habilidade': 'organizacao', 'p_quando': 'amanha'});
        return 'id';
      });
      await SugerirMissao(repo)(
        const NovaIdeia(titulo: '  Bolo ', habilidade: HabilidadeDaIdeia.organizacao, quando: QuandoFazer.amanha),
      );
    });

    test('sem texto, ou com texto demais, nem chega ao banco', () async {
      final repo = _Repo();
      for (final titulo in ['  ', ' Oi ', 'a' * 61]) {
        await expectLater(
          SugerirMissao(repo)(
            NovaIdeia(titulo: titulo, habilidade: HabilidadeDaIdeia.cuidado, quando: QuandoFazer.hoje),
          ),
          throwsA(isA<Falha>().having((f) => f.chave, 'chave', 'titulo_invalido')),
        );
      }
      expect(repo.enviadas, isEmpty);
    });
  });

  test('Textos', () {
    final agora = DateTime.utc(2026, 12, 14, 9);
    DateTime dia(int d) => DateTime.utc(2026, 12, d);
    expect(
      [
        for (final d in [14, 13, 11, 7, -14]) TextosIdeias.enviada(dia(d), agora),
      ],
      ['Enviada hoje', 'Enviada ontem', 'Enviada sexta', 'Enviada semana passada', 'Enviada em 16 de nov'],
    );
    String missao(SituacaoDaMissao? s, {int? em, int? feita, String? de = 'Mãe Ana'}) => TextosIdeias.missao(
      Ideia(
        id: '1',
        titulo: 'Bolo',
        habilidade: HabilidadeDaIdeia.cuidado,
        status: StatusDaIdeia.virouMissao,
        enviadaEm: dia(10),
        de: de,
        missao: s == null
            ? null
            : MissaoDaIdeia(
                situacao: s,
                periodo: PeriodoDaMissao.tarde,
                xp: 10,
                moedas: 5,
                data: em == null ? null : dia(em),
                feitaEm: feita == null ? null : dia(feita),
              ),
      ),
      agora,
    );
    const porAna = 'aprovada por Mãe Ana';
    expect(missao(SituacaoDaMissao.vaiAparecer, em: 15), 'Vai aparecer amanhã à tarde · $porAna');
    expect(missao(SituacaoDaMissao.vaiAparecer, em: 18), 'Vai aparecer na sexta à tarde · $porAna');
    expect(missao(SituacaoDaMissao.vaiAparecer, em: 19), 'Vai aparecer no sábado à tarde · $porAna');
    expect(missao(SituacaoDaMissao.vaiAparecer, em: 28), 'Vai aparecer em 28 de dez, à tarde · $porAna');
    expect(missao(SituacaoDaMissao.noMeuDia, em: 14), 'Já está no seu Meu dia, à tarde · $porAna');
    expect(missao(SituacaoDaMissao.feita, em: 14, feita: 14), 'Feita hoje · $porAna');
    expect(missao(SituacaoDaMissao.feita, em: 11, feita: 11), 'Feita em 11 de dez · $porAna');
    // Sem acusar que não foi feita.
    expect(missao(SituacaoDaMissao.saiu, em: 11), 'Aprovada por Mãe Ana');
    expect(missao(null, de: null), 'Aprovada');
  });

  group('Minhas ideias', () {
    testWidgets('abre pelo Mais, filtra e volta', (tester) async {
      final c = await _abrir(tester, _Repo(), rota: Rotas.meuDia);
      await _tocar(tester, find.text('Mais'));
      await _tocar(tester, find.text('Minhas ideias'));
      expect(find.text('Regar as plantas'), findsOneWidget);
      expect(find.text('Virou missão!'), findsNWidgets(2));
      expect(find.text('+15 XP'), findsOneWidget);

      await _tocar(tester, find.text('Para outra vez (1)'));
      expect(find.text('Regar as plantas'), findsNothing);
      expect(find.textContaining('Adorei a ideia!', findRichText: true), findsOneWidget);

      await _tocar(tester, find.text('Todas'));
      await _tocar(tester, find.text('Ver no Meu dia ›'));
      expect(find.text('Olá, Lia!'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('com 3 esperando, Nova ideia fica parada e o aviso explica', (tester) async {
      final repo = _Repo();
      await tester.runAsync(repo.encher);
      final c = await _abrir(tester, repo);
      expect(_botao(tester, 'Nova ideia').onPressed, isNull);
      expect(find.text(const TextosIdeias(Faixa.kid).lotado), findsOneWidget);
      expect(find.bySemanticsLabel('Nova ideia, indisponível: 3 ideias esperando'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem nenhuma ideia, convida a mandar a primeira', (tester) async {
      final c = await _abrir(tester, _Repo(novo: true));
      expect(find.text('Suas ideias aparecem aqui!'), findsOneWidget);
      expect(find.text('Todas'), findsNothing);
      await _tocar(tester, find.text('Nova ideia'));
      expect(find.text('Sugerir uma missão'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem internet: tenta de novo; se atualizar falhar, mantém o que estava', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      expect(find.text('Não conseguimos abrir suas ideias'), findsOneWidget);
      expect(_botao(tester, 'Nova ideia').onPressed, isNull);
      repo.falha = null;
      await _tocar(tester, find.text('Tentar de novo'));
      expect(find.text('Regar as plantas'), findsOneWidget);

      repo.falha = const Falha.semInternet();
      await tester.fling(find.text('Regar as plantas'), const Offset(0, 900), 2000);
      await tester.pumpAndSettle();
      expect(find.text('Não deu para atualizar. Confira a internet e tente de novo.'), findsOneWidget);
      expect(find.text('Regar as plantas'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sessão encerrada volta para Quem vai jogar', (tester) async {
      final c = await _abrir(tester, _Repo()..falha = const Falha.sessaoEncerrada());
      expect(c.read(sessaoJogadorProvider), isNull);
      await _fechar(tester, c);
    });
  });

  group('Sugerir missão', () {
    testWidgets('pelo Mais: escreve, escolhe, envia e vê na lista', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo, rota: Rotas.meuDia);
      await _tocar(tester, find.text('Mais'));
      await _tocar(tester, find.text('Sugerir missão'));
      expect(find.text('Esperando o Guardião: 1 de 3 ideias.'), findsOneWidget);
      expect(_botao(tester, 'Enviar ao Guardião').onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Oi');
      await tester.pump();
      expect(find.text(TextosIdeias.curta), findsOneWidget);
      expect(_botao(tester, 'Enviar ao Guardião').onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Fazer um bolo');
      await tester.pump();
      expect(find.text(TextosIdeias.curta), findsNothing);
      await _tocar(tester, find.text('Organização'));
      await _tocar(tester, find.text('Na semana'));
      await _tocar(tester, find.text('Enviar ao Guardião'));
      expect(find.text('Sugestão enviada!'), findsOneWidget);
      final n = repo.enviadas.single;
      expect((n.titulo, n.habilidade, n.quando), ('Fazer um bolo', HabilidadeDaIdeia.organizacao, QuandoFazer.semana));

      await _tocar(tester, find.text('Ver minhas ideias ›'));
      expect(find.text('Sugestão enviada!'), findsNothing);
      expect(find.text('Fazer um bolo'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('a partir de Minhas ideias, a lista de trás já muda ao fechar', (tester) async {
      final c = await _abrir(tester, _Repo());
      await _tocar(tester, find.text('Nova ideia'));
      await tester.enterText(find.byType(TextField), 'Fazer um bolo');
      await tester.pump();
      await _tocar(tester, find.text('Enviar ao Guardião'));
      await _tocar(tester, find.text('Fechar'));
      expect(find.text('Fazer um bolo'), findsOneWidget);
      expect(find.text('Esperando (2)'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('Cancelar, o voltar do celular e tocar fora fecham e deixam a tela de trás', (tester) async {
      for (final fechar in <Future<void> Function()>[
        () => _tocar(tester, find.text('Cancelar')),
        () async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
        () async {
          await tester.tapAt(const Offset(180, 20));
          await tester.pumpAndSettle();
        },
      ]) {
        final c = await _abrir(tester, _Repo(), rota: Rotas.sugerirMissao);
        expect(find.text('Sugerir uma missão'), findsOneWidget);
        await fechar();
        expect(find.text('Sugerir uma missão'), findsNothing);
        expect(find.text('Olá, Lia!'), findsOneWidget);
        // Abre de novo: a rota não ficou presa.
        c.read(appRouterProvider).go(Rotas.sugerirMissao);
        await tester.pumpAndSettle();
        expect(find.text('Sugerir uma missão'), findsOneWidget);
        await _fechar(tester, c);
      }
    });

    testWidgets('se o envio falha, diz o motivo e guarda o que foi escrito', (tester) async {
      final repo = _Repo()..falhaAoEnviar = const Falha.semInternet();
      final c = await _abrir(tester, repo, rota: Rotas.sugerirMissao);
      await tester.enterText(find.byType(TextField), 'Fazer um bolo');
      await tester.pump();
      await _tocar(tester, find.text('Enviar ao Guardião'));
      expect(find.text(TextosIdeias.semInternet), findsOneWidget);
      expect(find.text('Fazer um bolo'), findsOneWidget);
      repo.falhaAoEnviar = null;
      await _tocar(tester, find.text('Tentar de novo'));
      expect(find.text('Sugestão enviada!'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('com 3 esperando, não há formulário; se lotou por outro celular, também não', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo, rota: Rotas.sugerirMissao);
      await tester.enterText(find.byType(TextField), 'Fazer um bolo');
      await tester.pump();
      await tester.runAsync(repo.encher);
      await _tocar(tester, find.text('Enviar ao Guardião'));
      expect(find.text('Você já tem 3 ideias esperando!'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await _fechar(tester, c);
    });

    testWidgets('com o teclado aberto na tela pequena, dá para chegar no botão', (tester) async {
      final c = await _abrir(
        tester,
        _Repo(),
        rota: Rotas.sugerirMissao,
        tela: const Size(320, 568),
        prefs: const Preferencias(tamanho: LmTamanhoLetra.maximo),
      );
      await tester.enterText(find.byType(TextField), 'Fazer um bolo');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tocar(tester, find.text('Enviar ao Guardião'));
      expect(find.text('Sugestão enviada!'), findsOneWidget);
      await _fechar(tester, c);
    });
  });

  testWidgets('leitor de tela', (tester) async {
    final semantica = tester.ensureSemantics();
    final c = await _abrir(tester, _Repo(), rota: Rotas.novaIdeia);
    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(isTextField: true, label: 'O que você quer fazer?\nEx.: Regar as plantas'),
    );
    expect(tester.getSemantics(find.bySemanticsLabel('Hoje')), isSemantics(isButton: true, isSelected: true));
    await _fechar(tester, c);
    semantica.dispose();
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
          for (final cheio in [false, true]) {
            for (final rota in [Rotas.ideias, Rotas.sugerirMissao]) {
              final repo = _Repo(faixa: faixa);
              if (cheio) await tester.runAsync(repo.encher);
              final c = await _abrir(
                tester,
                repo,
                prefs: Preferencias(tema: prefs.tema, altoContraste: prefs.altoContraste, tamanho: letra),
                tela: const Size(320, 2600),
                rota: rota,
              );
              expect(tester.takeException(), isNull);
              await expectLater(tester, meetsGuideline(textContrastGuideline));
              await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
              await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
              await _fechar(tester, c);
            }
          }
        }
        // Erro de envio, com a caixa dentro do quadro.
        final repo = _Repo(faixa: faixa)..falhaAoEnviar = const Falha.semInternet();
        final c = await _abrir(tester, repo, prefs: prefs, rota: Rotas.sugerirMissao);
        await tester.enterText(find.byType(TextField), 'Fazer um bolo');
        await tester.pump();
        await _tocar(tester, find.text('Enviar ao Guardião'));
        await tester.enterText(find.byType(TextField), 'Oi');
        await tester.pumpAndSettle();
        expect(find.text('Tentar de novo'), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await _fechar(tester, c);
        semantica.dispose();
      });
    }
  }
}
