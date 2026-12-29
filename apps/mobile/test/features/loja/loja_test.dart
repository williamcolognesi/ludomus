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
import 'package:ludomus/features/loja/data/loja_repository_fake.dart';
import 'package:ludomus/features/loja/data/loja_repository_supabase.dart';
import 'package:ludomus/features/loja/domain/casos_de_uso/casos_de_uso_loja.dart';
import 'package:ludomus/features/loja/domain/entidades/loja_do_jogador.dart';
import 'package:ludomus/features/loja/domain/entidades/semana_de_moedas.dart';
import 'package:ludomus/features/loja/presentation/loja_providers.dart';
import 'package:ludomus/features/loja/presentation/textos_loja.dart';
import 'package:ludomus/features/loja/presentation/widgets/recompensa_card.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

import '../meu_dia/captura_fake.dart';

class _Repo extends LojaRepositoryFake {
  _Repo({super.faixa, super.novo, super.vazia}) : super(atraso: Duration.zero);

  Falha? falha;
  final chamadas = <String>[];
  int cargas = 0;

  Future<T> _faz<T>(String nome, Future<T> Function() acao) async {
    chamadas.add(nome);
    if (falha case final f?) throw f;
    return acao();
  }

  @override
  Future<LojaDoJogador> carregar() async {
    cargas++;
    if (falha case final f?) throw f;
    return super.carregar();
  }

  @override
  Future<LojaDoJogador> trocar(String recompensaId, {required int preco}) =>
      _faz('trocar $recompensaId $preco', () => super.trocar(recompensaId, preco: preco));

  @override
  Future<LojaDoJogador> cancelar(String pedidoId) => _faz('cancelar $pedidoId', () => super.cancelar(pedidoId));

  @override
  Future<SemanaDeMoedas> semana(int semanasAtras) => _faz('semana $semanasAtras', () => super.semana(semanasAtras));
}

Future<ProviderContainer> _abrir(
  WidgetTester tester,
  _Repo repo, {
  Preferencias prefs = const Preferencias(),
  Size tela = const Size(360, 1700),
  String rota = Rotas.loja,
}) async {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [
      cofreProvider.overrideWithValue(CofreEmMemoria()),
      capturaDeProvaProvider.overrideWithValue(CapturaFake()),
      meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
      lojaRepositoryProvider.overrideWithValue(repo),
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

Future<void> _tocar(WidgetTester tester, String texto, {String? em}) async {
  final alvo = em == null
      ? find.text(texto)
      : find.descendant(of: find.widgetWithText(RecompensaCard, em), matching: find.text(texto));
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> _acessivel(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

const _sorvete = 'Sorvete no fim de semana';
const _pizza = 'Ajudar a fazer a pizza do jantar';

/// Igual à resposta de `loja()` (supabase/migrations/20261224081000_loja.sql).
final _loja = {
  'moedas': 90,
  'recompensas': [
    for (final (id, categoria, preco, limite, situacao) in [
      ('a', 'diversao', 60, 'sem_limite', 'disponivel'),
      ('b', 'comida', 60, 'semana', 'limite'),
      ('c', 'tela', 60, 'mes', 'esperando'),
      ('d', 'categoria_nova', 120, 'mes', 'sem_saldo'),
    ])
      {
        'id': id,
        'titulo': id,
        'categoria': categoria,
        'preco': preco,
        'limite': limite,
        'faltam': preco > 90 ? preco - 90 : 0,
        'situacao': situacao,
      },
  ],
  'pedidos': [
    {'id': 'p', 'titulo': 'c', 'categoria': 'tela', 'preco': 60, 'status': 'aguardando', 'recado': null, 'de': null},
    {
      'id': 'q',
      'titulo': 'x',
      'categoria': 'tela',
      'preco': 10,
      'status': 'recusado',
      'recado': 'Hoje não',
      'de': 'Mãe Ana',
    },
  ],
};

final _extrato = {
  'saldo': 90,
  'de': '2026-11-30',
  'ate': '2026-12-06',
  'ganhou': 15,
  'trocou': 0,
  'lancamentos': [
    for (final (i, (tipo, valor, titulo, pedido, recado, guardiao)) in [
      ('missao', 10, 'Ler', null, null, 'Mãe Ana'),
      ('missao', 5, 'Mochila', null, null, null),
      ('troca_devolvida', 60, 'Parque', 'recusado', 'Vai chover', 'Mãe Ana'),
      ('troca', -60, 'Parque', 'recusado', 'Vai chover', 'Mãe Ana'),
      ('troca_devolvida', 60, 'Cinema', 'cancelado', null, null),
      ('troca', -60, 'Cinema', 'cancelado', null, null),
      ('troca', -60, 'Filme', 'entregue', null, 'Mãe Ana'),
      ('troca', -60, 'Pizza', 'aguardando', null, null),
      ('saldo_anterior', 75, null, null, null, null),
    ].indexed)
      {
        'id': 'l$i',
        'tipo': tipo,
        'valor': valor,
        'titulo': titulo,
        'dia': '2026-12-06',
        'pedido': pedido,
        'recado': recado,
        'guardiao': guardiao,
      },
  ],
};

void main() {
  group('banco', () {
    test('lê a resposta de loja, mesmo com categoria nova', () async {
      final l = await LojaRepositorySupabase((funcao, [p = const {}]) async => _loja).carregar();
      expect(l.moedas, 90);
      expect(
        [for (final r in l.recompensas) r.situacao],
        [
          SituacaoDaRecompensa.disponivel,
          SituacaoDaRecompensa.limite,
          SituacaoDaRecompensa.esperando,
          SituacaoDaRecompensa.semSaldo,
        ],
      );
      expect(l.recompensas.last.categoria, CategoriaDaRecompensa.diversao);
      expect([for (final r in l.recompensas) TextosLoja.motivo(r)], [null, 'volta na segunda', null, 'faltam 30']);
      expect([for (final p in l.pedidos) p.status], [StatusDoPedido.aguardando, StatusDoPedido.recusado]);
      expect(l.pedidos.last.recado, 'Hoje não');
    });

    test('lê a resposta de meu_extrato e conta cada lançamento', () async {
      final s = await LojaRepositorySupabase((funcao, [p = const {}]) async => _extrato).semana(1);
      expect((s.saldo, s.ganhou, s.trocou), (90, 15, 0));
      expect(periodoCurto(s.de, s.ate), '30 de nov a 6 de dez');
      final agora = DateTime.utc(2026, 12, 9);
      expect(
        [for (final l in s.lancamentos) '${TextosLoja.comSinal(l.valor)} ${TextosLoja.detalhe(l, agora)}'],
        [
          '+10 dom 6 · aprovada',
          '+5 dom 6',
          '+60 dom 6 · pedido recusado: “Vai chover” · moedas devolvidas',
          '−60 dom 6 · trocou · o pedido foi recusado depois',
          '+60 dom 6 · você cancelou o pedido · moedas devolvidas',
          '−60 dom 6 · trocou · você cancelou depois',
          '−60 dom 6 · entregue',
          '−60 dom 6 · esperando o Guardião',
          '+75 dom 6 · guardadas de antes',
        ],
      );
      expect(TextosLoja.titulo(s.lancamentos.last), 'Saldo anterior');
      expect(TextosLoja.detalhe(s.lancamentos.first, DateTime.utc(2026, 12, 6, 20)), 'hoje · aprovada');
    });

    test('cada ação chama a função dela, com o preço que o jogador viu', () async {
      final chamadas = <(String, Map<String, dynamic>)>[];
      final repo = LojaRepositorySupabase((funcao, [p = const {}]) async {
        chamadas.add((funcao, p));
        return switch (funcao) {
          'loja' => _loja,
          'meu_extrato' => _extrato,
          _ => null,
        };
      });
      await repo.trocar('a', preco: 60);
      await repo.cancelar('p');
      await repo.semana(2);
      expect(chamadas.map((c) => c.$1), ['trocar_recompensa', 'loja', 'cancelar_pedido', 'loja', 'meu_extrato']);
      expect(chamadas[0].$2, {'p_recompensa_id': 'a', 'p_preco': 60});
      expect(chamadas[2].$2, {'p_pedido_id': 'p'});
      expect(chamadas[4].$2, {'p_semanas_atras': 2});
    });

    test('sem resposta, a sessão acabou', () async {
      final repo = LojaRepositorySupabase((funcao, [p = const {}]) async => null);
      final acabou = throwsA(isA<Falha>().having((f) => f.acabouASessao, 'sessão', isTrue));
      await expectLater(repo.carregar(), acabou);
      await expectLater(repo.semana(0), acabou);
    });
  });

  group('casos de uso', () {
    test('só troca o que está disponível', () async {
      final repo = _Repo();
      final loja = await CarregarLoja(repo)();
      for (final r in loja.recompensas) {
        if (r.situacao == SituacaoDaRecompensa.disponivel) continue;
        await expectLater(TrocarRecompensa(repo)(r), throwsA(isA<Falha>()), reason: r.titulo);
      }
      expect(repo.chamadas, isEmpty);
      final depois = await TrocarRecompensa(repo)(loja.recompensas[1]);
      expect(repo.chamadas, ['trocar r1 120']);
      expect(depois.moedas, 120);
    });

    test('só cancela o que está esperando, e as moedas voltam', () async {
      final repo = _Repo();
      final loja = await repo.carregar();
      for (final p in loja.pedidos.where((p) => p.status != StatusDoPedido.aguardando)) {
        await expectLater(CancelarPedido(repo)(p), throwsA(isA<Falha>()));
      }
      expect(repo.chamadas, isEmpty);
      expect((await CancelarPedido(repo)(loja.pedidos.first)).moedas, 390);
    });

    test('Minhas moedas vai até 3 semanas atrás', () async {
      final repo = _Repo();
      final semana = CarregarSemanaDeMoedas(repo);
      await semana(-1);
      await semana(3);
      await semana(9);
      expect(repo.chamadas, ['semana 0', 'semana 3', 'semana 3']);
    });
  });

  test('uma moeda no singular', () {
    const p = PedidoDaLoja(id: 'p', titulo: 'Abraço', preco: 1, status: StatusDoPedido.aguardando);
    expect(TextosLoja.cancelado(p), 'Pedido cancelado. 1 moeda voltou.');
    expect(TextosLoja.cancelar(p), startsWith('Abraço. A moeda volta para você agora.'));
  });

  test('todo ícone tem arquivo', () {
    for (final i in LmIcones.values) {
      expect(File('assets/icones/${i.name}.svg').existsSync(), isTrue, reason: i.name);
    }
  });

  group('Loja', () {
    testWidgets('troca com confirmação e vira pedido', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      expect(find.text('240 moedas'), findsOneWidget);
      await _tocar(tester, 'Trocar', em: _sorvete);
      expect(find.text('Trocar por $_sorvete?'), findsOneWidget);
      expect(
        find.text('Vão sair 120 das suas 240 moedas. Seu Guardião recebe o pedido e combina com você quando vai ser.'),
        findsOneWidget,
      );
      await _tocar(tester, 'Agora não');
      expect(repo.chamadas, isEmpty);

      await _tocar(tester, 'Trocar', em: _sorvete);
      await _tocar(tester, 'Confirmar troca');
      expect(repo.chamadas, ['trocar r1 120']);
      expect(find.text('120 moedas'), findsOneWidget);
      expect(find.text('Pedido enviado ao seu Guardião.'), findsOneWidget);
      expect(find.text('Aguardando'), findsNWidgets(2));
      // O botão trava: não dá para pedir duas vezes.
      await _tocar(tester, 'Pedido', em: _sorvete);
      expect(find.text('Confirmar troca'), findsNothing);
      await _fechar(tester, c);
    });

    testWidgets('sem saldo diz quanto falta, com barrinha; no limite diz quando volta', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      expect(find.text('300 · faltam 60'), findsOneWidget);
      expect(find.text('200 · volta na segunda'), findsOneWidget);
      expect(find.byType(LmBarraProgresso), findsNWidgets(2));
      for (final r in ['Noite do pijama com cabana na sala', 'Passeio no parque com a família']) {
        await _tocar(tester, 'Trocar', em: r);
        expect(find.text('Confirmar troca'), findsNothing);
      }
      await _fechar(tester, c);
    });

    testWidgets('cancela o pedido e as moedas voltam', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, 'Cancelar pedido');
      expect(find.text('Cancelar o pedido?'), findsOneWidget);
      expect(
        find.text('$_pizza. As 150 moedas voltam para você agora. Dá para cancelar enquanto o Guardião não entregou.'),
        findsOneWidget,
      );
      await _tocar(tester, 'Voltar');
      expect(repo.chamadas, isEmpty);
      await _tocar(tester, 'Cancelar pedido');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancelar pedido'));
      await tester.pumpAndSettle();
      expect(repo.chamadas, ['cancelar pr2']);
      expect(find.text('390 moedas'), findsOneWidget);
      expect(find.text('Pedido cancelado. 150 moedas voltaram.'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('pedidos de hoje: o recusado traz o recado', (tester) async {
      final c = await _abrir(tester, _Repo());
      expect(find.text('Entregue hoje'), findsOneWidget);
      expect(find.text('Recusado hoje'), findsOneWidget);
      expect(find.text('Recado: “Hoje não dá, amanhã a gente vê juntos.” As moedas voltaram.'), findsOneWidget);
      expect(find.textContaining('saem daqui amanhã'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('filtra pela categoria, com os nomes de cada idade', (tester) async {
      var c = await _abrir(tester, _Repo());
      await _tocar(tester, 'Comidinhas');
      expect(find.byType(RecompensaCard), findsNWidgets(2));
      expect(find.text('Tela e jogos'), findsNothing, reason: 'não há recompensa desta categoria');
      await _tocar(tester, 'Todas');
      expect(find.byType(RecompensaCard), findsNWidgets(6));
      await _fechar(tester, c);
      c = await _abrir(tester, _Repo(faixa: Faixa.teen));
      await _tocar(tester, 'Rolês');
      expect(find.byType(RecompensaCard), findsNWidgets(2));
      expect(find.text('Esperando'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sem moedas explica como ganhar; sem recompensas também não fica vazia', (tester) async {
      var c = await _abrir(tester, _Repo(novo: true));
      expect(find.text('Você ainda não tem moedas'), findsOneWidget);
      expect(find.textContaining('A recompensa mais barata custa 60.'), findsOneWidget);
      expect(find.text('Seus pedidos'), findsNothing);
      expect(find.text('Minhas moedas ›'), findsOneWidget);
      await _fechar(tester, c);
      c = await _abrir(tester, _Repo(vazia: true));
      expect(find.text('Sua loja ainda está vazia'), findsOneWidget);
      expect(find.text('Todas'), findsNothing);
      await _fechar(tester, c);
    });

    testWidgets('o preço mudou: avisa e busca a loja de novo', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, 'Trocar', em: _sorvete);
      final antes = repo.cargas;
      repo.falha = const Falha('preco_mudou', 'O preço mudou. Confira e confirme de novo.');
      await tester.tap(find.text('Confirmar troca'));
      repo.falha = const Falha('preco_mudou', 'O preço mudou. Confira e confirme de novo.');
      await tester.pumpAndSettle();
      expect(find.text('O preço mudou. Confira e confirme de novo.'), findsOneWidget);
      expect(repo.cargas, greaterThan(antes));
      expect(find.text('240 moedas'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('voltar para o app busca a resposta do Guardião', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      final antes = repo.cargas;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pumpAndSettle();
      expect(repo.cargas, greaterThan(antes));
      await _fechar(tester, c);
    });

    testWidgets('sem internet dá para tentar de novo; sessão encerrada volta para Quem vai jogar', (tester) async {
      final repo = _Repo()..falha = const Falha.semInternet();
      final c = await _abrir(tester, repo);
      expect(find.text('Não conseguimos abrir a loja'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, 'Tentar de novo');
      expect(find.text('240 moedas'), findsOneWidget);
      repo.falha = const Falha.sessaoEncerrada();
      await _tocar(tester, 'Trocar', em: _sorvete);
      await _tocar(tester, 'Confirmar troca');
      expect(c.read(sessaoJogadorProvider), isNull);
      expect(find.text('240 moedas'), findsNothing);
      await _fechar(tester, c);
    });

    testWidgets('sair do jogo com a pergunta aberta não troca nada', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, 'Trocar', em: _sorvete);
      await c.read(sessaoJogadorProvider.notifier).sair();
      await tester.pumpAndSettle();
      expect(find.text('Confirmar troca'), findsNothing);
      expect(repo.chamadas, isEmpty);
      await _fechar(tester, c);
    });

    testWidgets('leitor de tela', (tester) async {
      final semantica = tester.ensureSemantics();
      final c = await _abrir(tester, _Repo());
      for (final rotulo in [
        'Trocar 120 moedas por $_sorvete',
        '$_pizza: pedido enviado',
        'Ir ao cinema: faltam 160 moedas',
        'Passeio no parque com a família: você já trocou nesta semana, volta na segunda',
        'Moedas juntadas para Ir ao cinema',
        'Cancelar o pedido $_pizza',
      ]) {
        expect(find.bySemanticsLabel(rotulo), findsOneWidget, reason: rotulo);
      }
      await _fechar(tester, c);
      semantica.dispose();
    });
  });

  group('Minhas moedas', () {
    testWidgets('abre pela Loja, anda pelas semanas e volta', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo);
      await _tocar(tester, 'Minhas moedas ›');
      expect(find.text('Esta semana'), findsOneWidget);
      expect(find.text('+10'), findsNWidgets(2), reason: 'na linha e no Ganhou');

      await tester.tap(find.byTooltip('Semana seguinte'));
      await tester.pumpAndSettle();
      expect(find.text('Esta semana'), findsOneWidget, reason: 'não existe semana que vem');

      await tester.tap(find.byTooltip('Semana anterior'));
      await tester.pumpAndSettle();
      expect(find.text('Semana passada'), findsOneWidget);
      // O pedido recusado aparece nas duas linhas e não conta no Trocou.
      expect(find.text('+200'), findsOneWidget);
      expect(find.text('−200'), findsOneWidget);
      expect(find.text('+25'), findsOneWidget);
      expect(find.text('−60'), findsNWidgets(2));
      expect(find.text('240 moedas'), findsOneWidget, reason: 'o saldo é sempre o total');

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Semana anterior'));
        await tester.pumpAndSettle();
      }
      expect(find.text('3 semanas atrás'), findsOneWidget);
      expect(find.text('Nada nesta semana.'), findsOneWidget);

      await tester.tap(find.byTooltip('Voltar para a loja'));
      await tester.pumpAndSettle();
      expect(find.text('Seus pedidos'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('filtra ganhos e trocas; o que voltou não é ganho', (tester) async {
      final c = await _abrir(tester, _Repo(), rota: Rotas.minhasMoedas);
      await tester.tap(find.byTooltip('Semana anterior'));
      await tester.pumpAndSettle();
      await _tocar(tester, 'Ganhos');
      expect(find.text('Ler um livrinho'), findsOneWidget);
      expect(find.text('+200'), findsNothing);
      await _tocar(tester, 'Trocas');
      expect(find.text('Ler um livrinho'), findsNothing);
      expect(find.text('+200'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('a troca de agora já aparece', (tester) async {
      final c = await _abrir(tester, _Repo());
      await _tocar(tester, 'Trocar', em: _sorvete);
      await _tocar(tester, 'Confirmar troca');
      await _tocar(tester, 'Minhas moedas ›');
      expect(find.text('hoje · esperando o Guardião'), findsOneWidget);
      expect(find.text('−120'), findsNWidgets(2));
      await _fechar(tester, c);
    });

    testWidgets('jogador novo: explica o que vai aparecer', (tester) async {
      final c = await _abrir(tester, _Repo(novo: true), rota: Rotas.minhasMoedas);
      expect(find.textContaining('Ainda não tem nada aqui.'), findsOneWidget);
      expect(find.text('0 moedas'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('uma semana não abriu: o saldo fica e dá para tentar de novo', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo, rota: Rotas.minhasMoedas);
      repo.falha = const Falha.semInternet();
      await tester.tap(find.byTooltip('Semana anterior'));
      await tester.pumpAndSettle();
      expect(find.text('Não conseguimos abrir esta semana'), findsOneWidget);
      expect(find.text('240 moedas'), findsOneWidget);
      repo.falha = null;
      await _tocar(tester, 'Tentar de novo');
      expect(find.text('Ler um livrinho'), findsOneWidget);
      await _fechar(tester, c);
    });

    testWidgets('sessão encerrada volta para Quem vai jogar', (tester) async {
      final repo = _Repo();
      final c = await _abrir(tester, repo, rota: Rotas.minhasMoedas);
      repo.falha = const Falha.sessaoEncerrada();
      await tester.tap(find.byTooltip('Semana anterior'));
      await tester.pumpAndSettle();
      expect(c.read(sessaoJogadorProvider), isNull);
      await _fechar(tester, c);
    });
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
      const tela = Size(320, 3600);
      testWidgets('acessibilidade: ${faixa.name}, $nome', (tester) async {
        final semantica = tester.ensureSemantics();
        var c = await _abrir(
          tester,
          _Repo(faixa: faixa),
          prefs: prefs,
          tela: tela,
        );
        await _acessivel(tester);
        await _tocar(tester, 'Cancelar pedido');
        await _acessivel(tester);
        await _tocar(tester, 'Voltar');
        await _tocar(tester, 'Minhas moedas ›');
        await _acessivel(tester);
        await tester.tap(find.byTooltip('Semana anterior'));
        await tester.pumpAndSettle();
        await _acessivel(tester);
        await _fechar(tester, c);
        c = await _abrir(
          tester,
          _Repo(faixa: faixa, novo: true),
          prefs: prefs,
          tela: tela,
        );
        await _acessivel(tester);
        await _fechar(tester, c);
        semantica.dispose();
      });
    }
  }
}
