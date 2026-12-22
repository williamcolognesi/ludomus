import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Pílula com ícone e número: estrelas e moedas no cabeçalho.
class LmPill extends StatelessWidget {
  const LmPill({super.key, required this.icone, required this.texto, this.corDoIcone, this.rotulo});

  final IconData icone;
  final String texto;
  final Color? corDoIcone;

  /// Texto lido pelo leitor de tela, por exemplo "12 estrelas".
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      label: rotulo,
      excludeSemantics: rotulo != null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space3),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(LmTokens.radiusPill),
          border: Border.all(color: c.borda, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 18, color: corDoIcone ?? c.primaria),
            const SizedBox(width: LmTokens.space3),
            Text(
              texto,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}
