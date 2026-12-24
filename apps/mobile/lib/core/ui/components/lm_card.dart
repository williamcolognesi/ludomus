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
    this.raio = LmTokens.radius2xl,
    this.tracejada = false,
    this.aoTocar,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? cor;
  final Color? corDaBorda;

  /// Sem valor, usa a borda do tema (mais grossa no alto contraste).
  final double? larguraDaBorda;
  final double raio;

  /// Borda tracejada, usada em ações secundárias ("Ver o resto da manhã") e em telas vazias.
  final bool tracejada;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final borda = BorderSide(color: corDaBorda ?? c.borda, width: math.max(larguraDaBorda ?? 1.5, c.larguraBorda));
    // Como no protótipo, a borda soma no tamanho; desenhada por cima, ela achataria o cartão.
    final folga = borda.color.a == 0 ? 0.0 : borda.width;
    final cartao = Material(
      color: cor ?? (tracejada ? Colors.transparent : c.superficie),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(raio),
        side: tracejada ? BorderSide.none : borda,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(padding: padding.add(EdgeInsets.all(folga)), child: child),
      ),
    );
    if (!tracejada) return cartao;
    return CustomPaint(foregroundPainter: _Tracejado(borda, raio), child: cartao);
  }
}

class _Tracejado extends CustomPainter {
  const _Tracejado(this.borda, this.raio);

  final BorderSide borda;
  final double raio;

  @override
  void paint(Canvas canvas, Size size) {
    final contorno = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(raio)).deflate(borda.width / 2);
    final traco = borda.width * 2 + 2;
    for (final m in (Path()..addRRect(contorno)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += traco * 1.8) {
        canvas.drawPath(m.extractPath(d, math.min(d + traco, m.length)), borda.toPaint());
      }
    }
  }

  @override
  bool shouldRepaint(_Tracejado antes) => antes.borda != borda || antes.raio != raio;
}
