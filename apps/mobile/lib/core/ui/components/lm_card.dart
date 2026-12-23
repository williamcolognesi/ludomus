import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Cartão base do app: fundo branco, borda suave e cantos arredondados.
class LmCard extends StatelessWidget {
  const LmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(LmTokens.space7),
    this.cor,
    this.corDaBorda,
    this.larguraDaBorda,
    this.tracejada = false,
    this.aoTocar,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? cor;
  final Color? corDaBorda;

  /// Sem valor, usa a borda do tema (mais grossa no alto contraste).
  final double? larguraDaBorda;

  /// Borda tracejada, usada em ações secundárias ("Ver o resto da manhã").
  /// Por enquanto desenha uma borda contínua mais clara.
  final bool tracejada;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final raio = BorderRadius.circular(LmTokens.radius2xl);
    return Material(
      color: cor ?? (tracejada ? Colors.transparent : c.superficie),
      shape: RoundedRectangleBorder(
        borderRadius: raio,
        side: BorderSide(color: corDaBorda ?? c.borda, width: math.max(larguraDaBorda ?? 1.5, c.larguraBorda)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
