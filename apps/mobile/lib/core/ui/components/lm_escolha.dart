import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Pílula que se escolhe entre outras: Fofo ou Radical, filtros da Loja.
class LmEscolha extends StatelessWidget {
  const LmEscolha({
    super.key,
    required this.texto,
    required this.escolhida,
    required this.aoTocar,
    required this.fundo,
    required this.frente,
    this.comBorda = false,
  });

  final String texto;
  final bool escolhida;
  final VoidCallback aoTocar;

  /// Cores de quando está escolhida.
  final Color fundo;
  final Color frente;
  final bool comBorda;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      button: true,
      selected: escolhida,
      inMutuallyExclusiveGroup: true,
      label: texto,
      onTap: aoTocar,
      excludeSemantics: true,
      // O toque tem 44 de altura; o que aparece é menor, como no protótipo.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: LmTokens.a11yMinTouch, minWidth: LmTokens.a11yMinTouch),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space2),
              decoration: BoxDecoration(
                color: escolhida ? fundo : (comBorda ? c.superficie : null),
                borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                border: comBorda ? Border.all(color: escolhida ? fundo : c.borda, width: c.larguraBorda) : null,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  texto,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: escolhida ? frente : (comBorda ? c.texto : c.textoSuave)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
