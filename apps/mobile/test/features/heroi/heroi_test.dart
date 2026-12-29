import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/core/erros/falha.dart';
import 'package:ludomus/core/heroi/visual_do_heroi.dart';
import 'package:ludomus/core/router/app_router.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/heroi/data/heroi_repository_fake.dart';
import 'package:ludomus/features/heroi/data/heroi_repository_supabase.dart';
import 'package:ludomus/features/heroi/domain/casos_de_uso/casos_de_uso_heroi.dart';
import 'package:ludomus/features/heroi/domain/entidades/heroi_do_jogador.dart';
import 'package:ludomus/features/heroi/presentation/heroi_providers.dart';
import 'package:ludomus/features/heroi/presentation/textos_heroi.dart';
import 'package:ludomus/features/heroi/presentation/widgets/item_card.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

import '../meu_dia/captura_fake.dart';

class _Repo extends HeroiRepositoryFake {
  _Repo({super.faixa, super.novo, super.estrelas}) : super(atraso: Duration.zero);

  Falha? falha;
  final chamadas = <String>[];

  Future<HeroiDoJogador> _faz(String nome, Future<HeroiDoJogador> Function() acao) async {
    chamadas.add(nome);
    if (falha case final f?) throw f;
    return acao();
  }

  @override
  Future<HeroiDoJogador> carregar() async {
    if (falha case final f?) throw f;
    return super.carregar();
  }

  @override
  Future<HeroiDoJogador> comprar(String codigo) => _faz('comprar $codigo', () => super.comprar(codigo));

  @override
  Future<HeroiDoJogador> usar(String codigo, {required bool usar}) =>
      _faz('${usar ? 'usar' : 'tirar'} $codigo', () => super.usar(codigo, usar: usar));

  @override
  Future<HeroiDoJogador> trocarVisual(VisualDoHeroi visual) => _faz(visual.name, () => super.trocarVisual(visual));
}

class _Dia extends MeuDiaRepositoryFake {
  _Dia() : super(atraso: Duration.zero);

  int cargas = 0;

  @override
  Future<Dia> carregarDia(String jogadorId) {
    cargas++;
    return super.carregarDia(jogadorId);
  }
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1700),
  _Dia? dia,
  String rota = Rotas.heroi,
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(dia ?? _Dia()),
      heroiRepositoryProvider.overrideWithValue(repo),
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
  c.read(appRouterProvider).go(rota);
  await tester.pumpAndSettle();
  return c;
}

Future<void> _fechar(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

Future<void> _tocar(WidgetTester tester, String texto, {String? item}) async {
  final alvo = item == null
      ? find.text(texto)
      : find.descendant(of: find.widgetWithText(ItemCard, item), matching: find.text(texto));
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

List<String> _usando(WidgetTester tester) => tester.widget<LmHeroi>(find.byType(LmHeroi)).itens;

/// Igual à resposta de `meu_heroi()` (supabase/tests/heroi.test.sql).
Map<String, dynamic> _json({String? libera = 'a coroa'}) => {
  'estilo': 'fofo',
  'nome': 'Faísca',
  'estrelas': 9,
  'novo': false,
  'nivel': {'numero': 4, 'titulo': 'Aventureiro', 'xp': 320, 'xp_do_proximo': 400},
  'proximo': {'nivel': 5, 'faltam': 80, 'libera': libera},
  'itens': [
    for (final (codigo, estado) in [
      ('laco', 'usando'),
      ('chapeu_festa', 'guardado'),
      ('oculos_redondos', 'disponivel'),
      ('cachecol', 'sem_estrelas'),
      ('coroa', 'bloqueado'),
    ])
      {'codigo': codigo, 'nome': codigo, 'lugar': 'x', 'raro': false, 'nivel': 1, 'preco': 10, 'estado': estado},
  ],
};

void main() {
  group('banco', () {
    test('lê a resposta de meu_heroi', () async {
      final h = await HeroiRepositorySupabase((funcao, [p = const {}]) async => _json()).carregar();
      expect((h.visual, h.estrelas, h.novo, h.nivel, h.titulo), (VisualDoHeroi.fofo, 9, false, 4, 'Aventureiro'));
      expect(TextosHeroi.proximoNivel(h), 'Faltam 80 XP para o nível 5, que libera a coroa.');
      expect(
        [for (final i in h.itens) i.estado],
        EstadoDoItem.values.toList()..setAll(0, const [
          EstadoDoItem.usando,
          EstadoDoItem.guardado,
          EstadoDoItem.disponivel,
          EstadoDoItem.semEstrelas,
          EstadoDoItem.bloqueado,
        ]),
      );
    });

    test('nível sem item novo diz só quanto falta', () async {
      final h = await HeroiRepositorySupabase((funcao, [p = const {}]) async => _json(libera: null)).carregar();
      expect(TextosHeroi.proximoNivel(h), 'Faltam 80 XP para o nível 5.');
    });

    test('cada ação chama a função dela e busca o herói de novo', () async {
      final chamadas = <(String, Map<String, dynamic>)>[];
      final repo = HeroiRepositorySupabase((funcao, [p = const {}]) async {
        chamadas.add((funcao, p));
        return funcao == 'meu_heroi' ? _json() : null;
      });
      await repo.comprar('laco');
      await repo.usar('laco', usar: false);
      await repo.trocarVisual(VisualDoHeroi.radical);
      expect(chamadas.map((c) => c.$1), [
        'comprar_item',
        'meu_heroi',
        'usar_item',
        'meu_heroi',
        'trocar_visual',
        'meu_heroi',
      ]);
      expect(chamadas[0].$2, {'p_item': 'laco'});
      expect(chamadas[2].$2, {'p_item': 'laco', 'p_usar': false});
      expect(chamadas[4].$2, {'p_estilo': 'radical'});
    });

    test('sem resposta, a sessão acabou', () {
      expect(
        HeroiRepositorySupabase((funcao, [p = const {}]) async => null).carregar(),
        throwsA(isA<Falha>().having((f) => f.acabouASessao, 'sessão', isTrue)),
      );
    });
  });

  group('casos de uso', () {
    test('sem estrelas ou sem nível, explica e não chama o servidor', () async {
      final repo = _Repo(estrelas: 9);
      final h = await repo.carregar();
      final tocar = TocarNoItem(repo);
      Matcher falha(String texto) => throwsA(isA<Falha>().having((f) => f.mensagem, 'mensagem', texto));
      await expectLater(tocar(h, h.item('cachecol')!), falha('Falta 1 estrela para esse item.'));
      await expectLater(tocar(h, h.item('coroa')!), falha('Esse item libera no nível 5.'));
      expect(repo.chamadas, isEmpty);
    });

    test('o visual que já está não chama o servidor', () async {
      final repo = _Repo();
      final h = await repo.carregar();
      expect(await TrocarVisual(repo)(h, VisualDoHeroi.fofo), same(h));
      expect(repo.chamadas, isEmpty);
    });
  });

  test('o recado combina com o nome e com a idade', () async {
    final repo = _Repo(estrelas: 40);
    final antes = await repo.carregar();
    final depois = await repo.comprar('coroa');
    expect(const TextosHeroi(Faixa.kid).recado(antes, depois, 'coroa'), 'Coroa é sua! Guardado: laço.');
    expect(const TextosHeroi(Faixa.teen).recado(antes, depois, 'coroa'), 'Coroa é sua. Guardado: laço.');
    expect(const TextosHeroi(Faixa.teen).recado(depois, await repo.usar('coroa', usar: false), 'coroa'), '');
  });

  test('cada item com a concordância dele', () async {
    Future<String> comprado(Faixa faixa, String codigo) async {
      final repo = _Repo(faixa: faixa, novo: true, estrelas: 50);
      final antes = await repo.carregar();
      return const TextosHeroi(Faixa.kid).recado(antes, await repo.comprar(codigo), codigo);
    }

    expect(await comprado(Faixa.kid, 'laco'), 'Laço é seu!');
    expect(await comprado(Faixa.kid, 'dente_morcego'), 'Dentinho de morcego é seu!');
    expect(await comprado(Faixa.teen, 'dente_morcego'), 'Presa de morcego é sua!');
    expect(await comprado(Faixa.teen, 'tenis'), 'Tênis neon são seus!');
    expect(await comprado(Faixa.teen, 'jaqueta'), 'Jaqueta é sua!');
  });

  test('leitor de tela: sem estrelas, diz quantas faltam', () async {
    final h = await _Repo(estrelas: 2).carregar();
    expect(TextosHeroi.rotulo(h.item('cachecol')!, 2), 'Trocar 10 estrelas por Cachecol: faltam 8 estrelas');
    expect(TextosHeroi.rotulo(h.item('cachecol')!, 9), 'Trocar 10 estrelas por Cachecol: falta 1 estrela');
  });

  test('todo item tem figura, no visual dele', () async {
    for (final f in Faixa.values) {
      for (final i in (await _Repo(faixa: f).carregar()).itens) {
        final visual = f == Faixa.kid ? 'fofo' : 'radical';
        expect(File('assets/heroi/$visual/figura_${i.codigo}.svg').existsSync(), isTrue, reason: '$visual ${i.codigo}');
      }
    }
  });

  group('tela', () {
    testWidgets('compra, veste no lugar do outro, volta e tira', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      expect(find.text('13 estrelas'), findsOneWidget);
      expect(_usando(tester), ['laco']);

      await _tocar(tester, '8', item: 'Óculos redondos');
      await _tocar(tester, 'Confirmar troca');
      expect(find.text('Óculos redondos são seus!'), findsOneWidget);
      expect(find.text('5 estrelas'), findsOneWidget);
      expect(_usando(tester), ['laco', 'oculos_redondos']);

      await _tocar(tester, 'Usar', item: 'Chapéu de festa');
      expect(find.text('Chapéu de festa no Faísca! Guardado: laço.'), findsOneWidget);
      expect(_usando(tester), ['chapeu_festa', 'oculos_redondos']);

      await _tocar(tester, 'Usando', item: 'Chapéu de festa');
      expect(find.textContaining('Guardado'), findsNothing);
      expect(_usando(tester), ['oculos_redondos']);
      expect(repo.chamadas, ['comprar oculos_redondos', 'usar chapeu_festa', 'tirar chapeu_festa']);
      await _fechar(tester, c);
    });

    testWidgets('trocar estrelas pede confirmação; desistir não gasta nada', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, '8', item: 'Óculos redondos');
      expect(find.text('Trocar por Óculos redondos?'), findsOneWidget);
      expect(find.text('Vão sair 8 das suas 13 estrelas. O item fica com você para sempre.'), findsOneWidget);
      await _tocar(tester, 'Agora não');
      expect(find.text('13 estrelas'), findsOneWidget);

      // O voltar do celular só fecha a pergunta.
      await _tocar(tester, '8', item: 'Óculos redondos');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Trocar por Óculos redondos?'), findsNothing);
      expect(find.text('Seu herói'), findsOneWidget);
      expect(repo.chamadas, isEmpty);

      // Colocar e tirar não custa nada: não pergunta.
      await _tocar(tester, 'Usar', item: 'Chapéu de festa');
      expect(repo.chamadas, ['usar chapeu_festa']);
      await _fechar(tester, c);
    });

    testWidgets('sair do jogo com a pergunta aberta não troca nada', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, '8', item: 'Óculos redondos');
      await c.read(sessaoJogadorProvider.notifier).sair();
      await tester.pumpAndSettle();
      expect(find.text('Trocar por Óculos redondos?'), findsNothing);
      expect(repo.chamadas, isEmpty);
      await _fechar(tester, c);
    });

    testWidgets('sem estrelas: diz quantas faltam; bloqueado não responde', (tester) async {
      final repo = _Repo(estrelas: 2);
      final c = await _abrir(tester, repo);
      await _tocar(tester, '10', item: 'Cachecol');
      expect(find.text('Faltam 8 estrelas para esse item.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Confirmar troca'), findsNothing);
      expect(tester.widget<ItemCard>(find.widgetWithText(ItemCard, 'Cachecol')).item.estado, EstadoDoItem.semEstrelas);
      await _tocar(tester, 'Nível 5', item: 'Coroa');
      expect(repo.chamadas, isEmpty);
      await _fechar(tester, c);
    });

    testWidgets('troca de visual: muda o herói e os itens, mas não o título nem as cores da idade', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, 'Radical');
      expect(find.text('Brasa'), findsOneWidget);
      expect(find.text('Boné'), findsOneWidget);
      expect(find.text('Laço'), findsNothing);
      expect(find.text('Aventureiro'), findsWidgets);
      expect(find.text('Faltam 80 XP para o nível 5, que libera o skate.'), findsOneWidget);
      expect(tester.element(find.text('Brasa')).cores.acao, LmCores.kid.acao);
      final figura = find.byType(FiguraDoItem).first;
      final circulo = tester.widget<Container>(find.descendant(of: figura, matching: find.byType(Container)));
      expect((circulo.decoration! as BoxDecoration).color, LmCores.kid.primariaMaisSuave);
      await _tocar(tester, 'Fofo');
      expect(_usando(tester), ['laco'], reason: 'volta como estava');
      await _fechar(tester, c);
    });

    testWidgets('raros: gravata só no Fofo', (tester) async {
      final c = await _abrir(tester, _Repo());
      await _tocar(tester, 'Raros');
      expect(find.text('Raro'), findsNWidgets(6));
      expect(find.text('Nív. 7 ·'), findsOneWidget);
      expect(find.text('Gravata-borboleta'), findsOneWidget);
      await _tocar(tester, 'Radical');
      expect(find.text('Raro'), findsNWidgets(5));
      expect(find.text('Óculos neon'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('jogador novo: explica como começar, do jeito de cada idade', (tester) async {
      var c = await _abrir(tester, _Repo(novo: true));
      expect(find.text('Seu herói está só começando!'), findsOneWidget);
      expect(find.textContaining('Junte 4 estrelas e troque pelo primeiro acessório, o laço.'), findsOneWidget);
      await _fechar(tester, c);
      c = await _abrir(tester, _Repo(novo: true, faixa: Faixa.teen));
      expect(find.text('Começo de jornada'), findsOneWidget);
      expect(find.textContaining('Com 4 estrelas você troca pelo primeiro item, o boné.'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem internet: avisa, e o herói continua na tela', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      repo.falha = const Falha.semInternet();
      await _tocar(tester, '8', item: 'Óculos redondos');
      await _tocar(tester, 'Confirmar troca');
      expect(find.text('Confira a internet e tente de novo.'), findsOneWidget);
      expect(find.text('13 estrelas'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, '8', item: 'Óculos redondos');
      await _tocar(tester, 'Confirmar troca');
      expect(find.text('5 estrelas'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('não abriu: dá para tentar de novo', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      expect(find.text('Não conseguimos abrir o seu herói'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, 'Tentar de novo');
      expect(find.text('Seu herói'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sessão encerrada: volta para Quem vai jogar', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      repo.falha = const Falha.sessaoEncerrada();
      await _tocar(tester, '8', item: 'Óculos redondos');
      await _tocar(tester, 'Confirmar troca');
      expect(c.read(sessaoJogadorProvider), isNull);
      expect(find.text('Seu herói'), findsNothing);
      await _fechar(tester, c);
    });

    testWidgets('abas: vai do Meu dia ao Herói e volta com o dia atualizado, também pelo voltar do celular', (
      tester,
    ) async {
      final dia = _Dia();
      final c = await _abrir(tester, _Repo(), dia: dia, rota: Rotas.meuDia);
      final antes = dia.cargas;
      await _tocar(tester, 'Herói');
      expect(find.text('Seu herói'), findsOneWidget);
      await _tocar(tester, 'Hoje');
      expect(find.text('Olá, Lia!'), findsOneWidget);
      expect(dia.cargas, greaterThan(antes));

      await _tocar(tester, 'Herói');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Olá, Lia!'), findsOneWidget);

      await _tocar(tester, 'Conquistas');
      expect(find.text('Conquistas chega em breve.'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('leitor de tela: herói, nível e botões', (tester) async {
      final semantica = tester.ensureSemantics();
      final c = await _abrir(tester, _Repo());
      for (final rotulo in [
        'Faísca, o dragãozinho, usando laço',
        'Nível 4, Aventureiro. 320 de 400 XP',
        'Classificação Aventureiro, níveis 4–6, a sua agora',
        'Laço: em uso, toque para tirar',
        'Usar Chapéu de festa',
        'Trocar 8 estrelas por Óculos redondos',
        'Coroa: libera no nível 5 e custa 12 estrelas',
      ]) {
        expect(find.bySemanticsLabel(rotulo), findsOneWidget, reason: rotulo);
      }
      await _fechar(tester, c);
      semantica.dispose();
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
          final c = await _abrir(
            tester,
            _Repo(faixa: faixa, novo: true),
            prefs: prefs,
            tela: const Size(320, 3200),
          );
          for (final aba in ['Acessórios', 'Raros']) {
            await _tocar(tester, aba);
            expect(tester.takeException(), isNull);
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          }
          await _fechar(tester, c);
          semantica.dispose();
        });

        testWidgets('acessibilidade da confirmação: ${faixa.name}, $nome', (tester) async {
          final semantica = tester.ensureSemantics();
          final c = await _abrir(
            tester,
            _Repo(faixa: faixa),
            prefs: prefs,
            tela: const Size(320, 3200),
          );
          await _tocar(tester, '8', item: faixa == Faixa.kid ? 'Óculos redondos' : 'Óculos escuros');
          expect(find.text('Confirmar troca'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await _fechar(tester, c);
          semantica.dispose();
        });
      }
    }
  });
}
