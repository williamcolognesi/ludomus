import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';

/// Moldura das telas de entrada: tema da faixa, voltar e conteúdo que rola
/// quando a letra é grande. O [rodape] fica embaixo quando sobra espaço.
class PaginaDeEntrada extends StatelessWidget {
  const PaginaDeEntrada({
    super.key,
    this.faixa = Faixa.teen,
    this.preferencias = const Preferencias(),
    this.voltarPara,
    this.rotuloVoltar = 'Voltar',
    required this.filhos,
    this.rodape = const [],
  });

  /// As telas antes de escolher o jogador usam o roxo da marca.
  final Faixa faixa;

  /// Só depois de escolher o jogador; antes, o padrão.
  final Preferencias preferencias;
  final String? voltarPara;
  final String rotuloVoltar;
  final List<Widget> filhos;
  final List<Widget> rodape;

  static Widget _margem(Widget filho) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space2),
    child: filho,
  );

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: LudomusTheme.para(faixa, prefs: preferencias, botoesGrandes: true),
      child: Builder(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        // Com os 4 de _margem, 20 dos lados. O voltar fica fora dela: o toque é maior que o círculo.
                        padding: const EdgeInsets.fromLTRB(
                          LmTokens.spacePx16,
                          LmTokens.spacePx18,
                          LmTokens.spacePx16,
                          LmTokens.space8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (voltarPara != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: LmBotaoRedondo(
                                  icone: LmIcones.voltar,
                                  rotulo: rotuloVoltar,
                                  aoTocar: () => context.go(voltarPara!),
                                  tamanho: 42,
                                  tamanhoDoIcone: 20,
                                  toque: LmTokens.spacePx48,
                                ),
                              ),
                            ...filhos.map(_margem),
                            if (rodape.isNotEmpty) ...[
                              const Spacer(),
                              const SizedBox(height: LmTokens.space9),
                              ...rodape.map(_margem),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Guilda Souza" fica como está; "Os Silva" vira "guilda Os Silva".
String comPalavraGuilda(String nome) => nome.toLowerCase().startsWith('guilda') ? nome : 'guilda $nome';
