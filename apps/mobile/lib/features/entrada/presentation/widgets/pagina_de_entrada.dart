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
                        padding: const EdgeInsets.all(LmTokens.space8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (voltarPara != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton.outlined(
                                  tooltip: rotuloVoltar,
                                  onPressed: () => context.go(voltarPara!),
                                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                  style: IconButton.styleFrom(
                                    backgroundColor: context.cores.superficie,
                                    foregroundColor: context.cores.texto,
                                    side: BorderSide(color: context.cores.borda),
                                  ),
                                  icon: const Icon(Icons.chevron_left_rounded),
                                ),
                              ),
                            ...filhos,
                            if (rodape.isNotEmpty) ...[
                              const Spacer(),
                              const SizedBox(height: LmTokens.space9),
                              ...rodape,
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
