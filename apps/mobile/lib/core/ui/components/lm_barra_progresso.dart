import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Barra de progresso arredondada (vida do chefe, XP de habilidade).
class LmBarraProgresso extends StatelessWidget {
  const LmBarraProgresso({super.key, required this.valor, this.cor, this.corDoFundo, this.altura = 8});

  /// De 0 a 1.
  final double valor;
  final Color? cor;
  final Color? corDoFundo;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final barra = ClipRRect(
      borderRadius: BorderRadius.circular(LmTokens.radiusPill),
      child: LinearProgressIndicator(
        value: valor.clamp(0, 1).toDouble(),
        minHeight: altura,
        // Arredonda também a ponta do que já foi preenchido.
        borderRadius: BorderRadius.circular(LmTokens.radiusPill),
        backgroundColor: c.altoContraste ? c.superficie : (corDoFundo ?? c.borda),
        color: cor ?? c.primaria,
      ),
    );
    if (!c.altoContraste) return barra;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LmTokens.radiusPill),
        border: Border.all(color: c.borda),
      ),
      child: barra,
    );
  }
}
