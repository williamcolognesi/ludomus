import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/sessao/aparelho.dart';
import 'package:ludomus/core/sessao/cofre.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/sessao/passe.dart';
import 'package:ludomus/core/sessao/sessao_jogador.dart';
import 'package:ludomus/core/ui/components/componentes.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';
import 'package:ludomus/features/entrada/data/entrada_repository_fake.dart';
import 'package:ludomus/features/entrada/presentation/entrada_providers.dart';
import 'package:ludomus/features/entrada/presentation/widgets/aviso_de_erro.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/dia.dart';
import 'package:ludomus/features/meu_dia/domain/entidades/missao.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';
import 'package:ludomus/features/meu_dia/presentation/paginas/meu_dia_page.dart';
import 'package:ludomus/features/meu_dia/presentation/widgets/periodos_tabs.dart';

double contraste(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

const _temas = {
  'claro': Preferencias(),
  'escuro': Preferencias(tema: LmTema.escuro),
  'alto contraste claro': Preferencias(altoContraste: true),
  'alto contraste escuro': Preferencias(tema: LmTema.escuro, altoContraste: true),
};

/// Sem o número do sino: a bolinha é pequena e a medição pegaria o fundo da página.
/// O par dele (branco sobre perigoAcao) é conferido no teste da paleta.
class _SemNovidades extends MeuDiaRepositoryFake {
  _SemNovidades() : super(atraso: Duration.zero);

  @override
  Future<Dia> carregarDia(String jogadorId) async {
    final d = await super.carregarDia(jogadorId);
    return Dia(
      jogadorId: d.jogadorId,
      jogadorNome: d.jogadorNome,
      faixa: d.faixa,
      data: d.data,
      estrelas: d.estrelas,
      moedas: d.moedas,
      novidades: 0,
      estrela: d.estrela,
      missoes: d.missoes,
      chefe: d.chefe,
      nivel: d.nivel,
    );
  }
}

void main() {
  for (final faixa in Faixa.values) {
    for (final MapEntry(key: nome, value: prefs) in _temas.entries) {
      test('barra do chefe e bolinhas da estrela com 3:1 ou mais: ${faixa.name}, $nome', () {
        final c = LudomusTheme.para(faixa, prefs: prefs).extension<LmCores>()!;
        // No alto contraste, o fundo da barra é a superfície.
        expect(contraste(c.chefe, c.altoContraste ? c.superficie : c.chefeSuave), greaterThanOrEqualTo(3));
        expect(contraste(c.textoChefe, c.superficie), greaterThanOrEqualTo(4.5));
        // As bolinhas são só da versão até 10 anos.
        if (faixa == Faixa.kid) expect(contraste(c.contornoBolinha, c.primariaSuave), greaterThanOrEqualTo(3));
      });

      test('texto com 4,5:1 ou mais: ${faixa.name}, $nome', () {
        final c = LudomusTheme.para(faixa, prefs: prefs).extension<LmCores>()!;
        final pares = <String, (Color, Color)>{
          'botão': (c.sobreAcao, c.acao),
          'botão de perigo e contador': (Colors.white, c.perigoAcao),
          for (final (nome, fundo) in [
            ('fundo', c.fundo),
            ('superfície', c.superficie),
            ('cartão do herói', c.primariaSuave),
          ]) ...{
            'texto em $nome': (c.texto, fundo),
            'texto suave em $nome': (c.textoSuave, fundo),
            'destaque em $nome': (c.primariaEscura, fundo),
          },
          'ouro na superfície': (c.textoOuro, c.superficie),
          'ouro': (c.textoOuro, c.ouroSuave),
          'ouro mais suave': (c.textoOuro, c.ouroMaisSuave),
          'texto no aviso gentil': (c.texto, c.ouroSuave),
          'aviso': (c.textoAviso, c.avisoSuave),
          'perigo': (c.textoPerigo, c.perigoSuave),
          'sucesso': (c.textoSucesso, c.sucessoSuave),
          'info': (c.info, c.infoSuave),
          if (!c.altoContraste) ...{'aba': (c.texto, c.borda), 'contagem da aba': (c.textoSuave, c.borda)},
        };
        for (final MapEntry(key: par, value: (texto, fundo)) in pares.entries) {
          expect(contraste(texto, fundo), greaterThanOrEqualTo(LmTokens.a11yMinContrast), reason: par);
        }
      });
    }
  }

  for (final MapEntry(key: nome, value: tema) in _temas.entries) {
    for (final fonte in LmFonte.values) {
      for (final tamanho in [LmTamanhoLetra.padrao, LmTamanhoLetra.maximo]) {
        testWidgets('Meu dia legível e sem estouro: $nome, ${fonte.name}, ${tamanho.name}', (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final container = ProviderContainer(
            overrides: [
              cofreProvider.overrideWithValue(CofreEmMemoria()),
              entradaRepositoryProvider.overrideWithValue(EntradaRepositoryFake(atraso: Duration.zero)),
              meuDiaRepositoryProvider.overrideWithValue(_SemNovidades()),
            ],
          );
          const aparelho = Aparelho(id: 'a', token: 't', guildaId: 'g', guildaNome: 'Guilda Souza');
          await container.read(aparelhoProvider.notifier).conectar(aparelho);
          final lia = JogadorAtivo(id: MeuDiaRepositoryFake.lia, nome: 'Lia', faixa: Faixa.kid);
          final passe = Passe(accessToken: 'p', sessaoId: 's', expiraEm: DateTime.now().add(const Duration(hours: 1)));
          await container.read(sessaoJogadorProvider.notifier).entrar(lia, passe);
          final prefs = Preferencias(
            tema: tema.tema,
            altoContraste: tema.altoContraste,
            fonte: fonte,
            tamanho: tamanho,
          );
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: LudomusTheme.para(Faixa.kid, prefs: prefs),
                home: const MeuDiaPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Olá, Lia!'), findsOneWidget);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.pumpWidget(const SizedBox());
          container.dispose();
        });
      }
    }

    // A medição padrão pula as abas, que têm descrição própria para o leitor de tela.
    testWidgets('abas de período legíveis: $nome', (tester) async {
      final dados = LudomusTheme.para(Faixa.kid, prefs: tema);
      final c = dados.extension<LmCores>()!;
      final dia = await tester.runAsync(() => _SemNovidades().carregarDia(MeuDiaRepositoryFake.lia));
      await tester.pumpWidget(
        MaterialApp(
          theme: dados,
          home: Scaffold(
            body: PeriodosTabs(dia: dia!, selecionado: Periodo.manha, aoSelecionar: (_) {}),
          ),
        ),
      );
      final abas = find.byType(PeriodosTabs);
      final faixaDeFundo = tester
          .widgetList<Container>(find.descendant(of: abas, matching: find.byType(Container)))
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .firstOrNull
          ?.color;
      final textos = find.descendant(of: abas, matching: find.byType(RichText));
      expect(textos, findsNWidgets(6));
      for (final e in textos.evaluate()) {
        final daAba = e.findAncestorWidgetOfExactType<Material>()!.color!;
        final fundo = daAba.a == 0 ? (faixaDeFundo ?? c.fundo) : daAba;
        final texto = e.widget as RichText;
        expect(
          contraste(texto.text.style!.color!, fundo),
          greaterThanOrEqualTo(LmTokens.a11yMinContrast),
          reason: texto.text.toPlainText(),
        );
      }
    });

    testWidgets('avisos e etiquetas legíveis: $nome', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LudomusTheme.para(Faixa.kid, prefs: tema),
          home: Scaffold(
            body: Column(
              children: [
                const AvisoDeErro('Não é esse. Tente de novo.'),
                for (final tipo in LmEtiquetaTipo.values) LmEtiqueta(texto: tipo.name, tipo: tipo),
              ],
            ),
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
