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
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/paginas/meu_dia_page.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/chefe_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/missao_atual_card.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/quadro_da_frase.dart';

class _RepoQueFalha extends MeuDiaRepositoryFake {
  _RepoQueFalha() : super(atraso: Duration.zero);

  Falha? falha;
  Falha? falhaAoCarregar;
  String? fraseRecebida;

  @override
  Future<Dia> carregarDia(String jogadorId) async {
    if (falhaAoCarregar case final f?) throw f;
    return super.carregarDia(jogadorId);
  }

  @override
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
    Uint8List? arquivo,
  }) async {
    if (falha case final f?) throw f;
    fraseRecebida = frase;
    return super.concluirMissao(jogadorId: jogadorId, missaoId: missaoId, prova: prova, frase: frase, arquivo: arquivo);
  }
}

Future<void> _mostrar(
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
  await tester.pumpAndSettle();
}

/// O Theo no Meu dia, com a missão da tarde que pede frase.
Future<ProviderContainer> _theoNoMeuDia(WidgetTester tester, MeuDiaRepositoryFake repo) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = ProviderContainer(
    overrides: [cofreProvider.overrideWithValue(CofreEmMemoria()), meuDiaRepositoryProvider.overrideWithValue(repo)],
  );
  await c
      .read(aparelhoProvider.notifier)
      .conectar(const Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza'));
  await c
      .read(sessaoJogadorProvider.notifier)
      .entrar(
        const JogadorAtivo(id: MeuDiaRepositoryFake.theo, nome: 'Theo', faixa: Faixa.teen),
        Passe(accessToken: 'x', sessaoId: 's', expiraEm: DateTime.now().toUtc().add(const Duration(hours: 1))),
      );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(theme: LudomusTheme.para(Faixa.teen), home: const MeuDiaPage()),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Missao _missao({
  StatusMissao status = StatusMissao.aFazer,
  Recado? recado,
  Recado? dica,
  String? pedido,
  int etapas = 3,
}) => Missao(
  id: 'm',
  titulo: 'Arrumar a cama',
  icone: IconeMissao.cama,
  periodo: Periodo.manha,
  etapas: etapas,
  moedas: 10,
  xp: 15,
  status: status,
  recado: recado,
  dica: dica,
  pedido: pedido,
);

void main() {
  final fontes = [const Preferencias(), const Preferencias(tamanho: LmTamanhoLetra.maximo)];

  testWidgets('missão devolvida: "Para revisar", o recado de quem mandou e Refazer', (tester) async {
    for (final (faixa, de, deQuem, nada) in [
      (Faixa.kid, 'Mãe Ana', 'Recado · Mãe Ana', 'Nada foi tirado. Refaça quando puder.'),
      (Faixa.teen, 'Pai Carlos', 'Recado · Pai Carlos', 'Nada foi tirado. Refaz quando der.'),
      (Faixa.kid, null, 'Recado do Guardião', 'Nada foi tirado. Refaça quando puder.'),
    ]) {
      for (final prefs in fontes) {
        await _mostrar(
          tester,
          MissaoAtualCard(
            missao: _missao(
              status: StatusMissao.devolvida,
              recado: Recado(texto: 'Faltou o lençol', de: de),
            ),
            faixa: faixa,
            periodo: Periodo.manha,
            aoComecar: () {},
            aoJaFiz: () {},
          ),
          faixa: faixa,
          prefs: prefs,
        );
        expect(find.text('Para revisar'), findsOneWidget);
        expect(find.textContaining('$deQuem: “Faltou o lençol”', findRichText: true), findsOneWidget);
        expect(find.text(nada), findsOneWidget);
        expect(find.text('Refazer'), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    }
  });

  testWidgets('sem pressa e devolvida: também mostra o recado', (tester) async {
    await _mostrar(
      tester,
      MissaoSemPressaCard(
        missao: _missao(
          status: StatusMissao.devolvida,
          recado: const Recado(texto: 'Rega de novo', de: 'Mãe Ana'),
          etapas: 0,
        ),
        faixa: Faixa.kid,
        aoComecar: () {},
        aoJaFiz: () {},
      ),
    );
    expect(find.text('Para revisar'), findsOneWidget);
    expect(find.text('Quando puder'), findsNothing);
    expect(find.textContaining('Rega de novo', findRichText: true), findsOneWidget);
  });

  testWidgets('Dica do Guardião: aparece na missão de hoje, sem "Para revisar"', (tester) async {
    for (final (prefs, de, deQuem) in [
      (fontes.first, 'Mãe Ana', 'Dica · Mãe Ana'),
      (fontes.last, 'Mãe Ana', 'Dica · Mãe Ana'),
      (fontes.first, null, 'Dica do Guardião'),
    ]) {
      await _mostrar(
        tester,
        MissaoAtualCard(
          missao: _missao(
            dica: Recado(texto: 'Estica o lençol antes.', de: de),
          ),
          faixa: Faixa.kid,
          periodo: Periodo.manha,
          aoComecar: () {},
          aoJaFiz: () {},
        ),
        prefs: prefs,
      );
      expect(find.textContaining('$deQuem: Estica o lençol antes.', findRichText: true), findsOneWidget);
      expect(find.text('Para revisar'), findsNothing);
      expect(find.text('Começar'), findsOneWidget);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
  });

  testWidgets('o chefe ficou mais forte', (tester) async {
    Chefe chefe(int novas) =>
        Chefe(nome: 'Sofá Gigante', habilidade: 'Cuidado', vida: 5, vidaTotal: 6, missoesNovas: novas);
    await _mostrar(tester, ChefeCard(chefe: chefe(2), faixa: Faixa.kid));
    expect(find.text('+2 missões de Cuidado: o chefe ficou mais forte!'), findsOneWidget);
    await _mostrar(tester, ChefeCard(chefe: chefe(1), faixa: Faixa.kid));
    expect(find.text('+1 missão de Cuidado: o chefe ficou mais forte!'), findsOneWidget);
    await _mostrar(tester, ChefeCard(chefe: chefe(0), faixa: Faixa.kid));
    expect(find.textContaining('mais forte'), findsNothing);
  });

  testWidgets('a frase: vazia não envia, e uma falha não apaga o que foi escrito', (tester) async {
    final repo = _RepoQueFalha()..falha = const Falha.semInternet();
    final c = await _theoNoMeuDia(tester, repo);
    final enviar = find.widgetWithText(FilledButton, 'Enviar ao Guardião');

    await _tocar(tester, find.text('Já fiz'));
    expect(find.text('Escreva uma frase'), findsOneWidget);
    expect(tester.widget<FilledButton>(enviar).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'O final é surpreendente');
    await tester.pumpAndSettle();
    await _tocar(tester, enviar);
    expect(find.text('Confira a internet e tente de novo.'), findsOneWidget);

    repo.falha = null;
    await _tocar(tester, find.text('Já fiz'));
    expect(find.text('O final é surpreendente'), findsOneWidget);
    await _tocar(tester, enviar);
    expect(repo.fraseRecebida, 'O final é surpreendente');
    expect(find.text('Escreva uma frase'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets('voltar para o app sem internet mantém o dia, mas nunca o de outro jogador', (tester) async {
    final repo = _RepoQueFalha();
    final c = await _theoNoMeuDia(tester, repo);
    expect(find.text('E aí, Theo'), findsOneWidget);

    repo.falhaAoCarregar = const Falha.semInternet();
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pumpAndSettle();
    expect(c.read(meuDiaProvider).hasError, isTrue);
    expect(find.text('E aí, Theo'), findsOneWidget);

    await c
        .read(sessaoJogadorProvider.notifier)
        .entrar(
          const JogadorAtivo(id: MeuDiaRepositoryFake.lia, nome: 'Lia', faixa: Faixa.kid),
          Passe(accessToken: 'y', sessaoId: 's2', expiraEm: DateTime.now().toUtc().add(const Duration(hours: 1))),
        );
    await tester.pumpAndSettle();
    expect(find.text('E aí, Theo'), findsNothing);
    expect(find.text('Não conseguimos abrir o seu dia'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });

  testWidgets('a frase mostra o pedido do Guardião ou o texto padrão da faixa', (tester) async {
    for (final (faixa, pedido, esperado) in [
      (Faixa.kid, 'Conta do que você mais gostou.', 'Conta do que você mais gostou.'),
      (Faixa.kid, null, 'Conta pra gente como foi.'),
      (Faixa.teen, null, 'Conta em uma frase como foi.'),
    ]) {
      final rascunho = TextEditingController();
      await _mostrar(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => pedirFrase(
              context,
              missao: _missao(pedido: pedido),
              faixa: faixa,
              rascunho: rascunho,
            ),
            child: const Text('abrir'),
          ),
        ),
        faixa: faixa,
      );
      await _tocar(tester, find.text('abrir'));
      expect(find.text(esperado), findsOneWidget);
      await _tocar(tester, find.text('Cancelar'));
      await tester.pumpWidget(const SizedBox());
      rascunho.dispose();
    }
  });

  testWidgets('sessão encerrada no servidor: o jogador sai', (tester) async {
    final repo = _RepoQueFalha()..falha = const Falha.sessaoEncerrada();
    final c = await _theoNoMeuDia(tester, repo);
    await _tocar(tester, find.text('Já fiz'));
    await tester.enterText(find.byType(TextField), 'Oi');
    await tester.pumpAndSettle();
    await _tocar(tester, find.widgetWithText(FilledButton, 'Enviar ao Guardião'));
    expect(c.read(sessaoJogadorProvider), isNull);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
