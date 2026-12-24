import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Pílula com ícone e número: estrelas e moedas no cabeçalho.
class LmPill extends StatelessWidget {
  const LmPill({super.key, required this.icone, required this.texto, this.rotulo});

  final Widget icone;
  final String texto;

  /// Texto lido pelo leitor de tela, por exemplo "12 estrelas".
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      label: rotulo,
      excludeSemantics: rotulo != null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(LmTokens.space3, LmTokens.spacePx5, LmTokens.space5, LmTokens.spacePx5),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(LmTokens.radiusPill),
          border: Border.all(color: c.borda, width: c.larguraBorda),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icone,
            const SizedBox(width: LmTokens.spacePx5),
            Text(texto, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}
