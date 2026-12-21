import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Barra de progresso arredondada (vida do chefe, XP de habilidade).
class LmBarraProgresso extends StatelessWidget {
  const LmBarraProgresso({super.key, required this.valor, this.cor, this.altura = 8});

  /// De 0 a 1.
  final double valor;
  final Color? cor;
  final double altura;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return ClipRRect(
      borderRadius: BorderRadius.circular(LmTokens.radiusPill),
      child: LinearProgressIndicator(
        value: valor.clamp(0, 1).toDouble(),
        minHeight: altura,
        backgroundColor: c.borda,
        color: cor ?? c.primaria,
      ),
    );
  }
}
