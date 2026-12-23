import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';
import 'lm_icone.dart';

/// Botão redondo do cabeçalho. O círculo tem 34, como no protótipo, e o toque tem 44.
class LmBotaoRedondo extends StatelessWidget {
  const LmBotaoRedondo({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
    this.contador = 0,
  });

  final LmIcones icone;
  final String rotulo;
  final VoidCallback aoTocar;

  /// Bolinha vermelha com número; zero não aparece. O [rotulo] precisa dizer o número também.
  final int contador;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return IconButton(
      tooltip: rotulo,
      onPressed: aoTocar,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: LmTokens.a11yMinTouch, height: LmTokens.a11yMinTouch),
      style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.superficie,
              shape: BoxShape.circle,
              border: Border.all(color: c.borda, width: c.larguraBorda),
            ),
            child: LmIcone(icone, tamanho: 18, cor: c.texto),
          ),
          if (contador > 0)
            Positioned(
              top: -5,
              right: -5,
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  padding: const EdgeInsets.symmetric(horizontal: LmTokens.space1),
                  decoration: BoxDecoration(
                    color: c.perigoAcao,
                    borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                    border: Border.all(color: c.superficie, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$contador',
                    // A bolinha não cresce: o número inteiro está no rótulo do botão.
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: LmTokens.fontSizeXs,
                      height: 1.1,
                      fontWeight: LmTokens.weightBlack,
                      color: c.sobrePerigoAcao,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
