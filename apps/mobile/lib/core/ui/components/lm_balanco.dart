import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tokens/ludomus_tokens.g.dart';

/// Balanço suave ao abrir a tela. Para sozinho em menos de 5 segundos (WCAG 2.2.2)
/// e não acontece com movimento reduzido.
class LmBalanco extends StatefulWidget {
  const LmBalanco({super.key, required this.child});

  final Widget child;

  @override
  State<LmBalanco> createState() => _LmBalancoState();
}

class _LmBalancoState extends State<LmBalanco> with SingleTickerProviderStateMixin {
  late final _volta = AnimationController(vsync: this, duration: LmTokens.motionBob);
  bool _comecou = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _volta.value = 0;
    } else if (!_comecou) {
      _comecou = true;
      _volta.repeat(count: LmTokens.motionBobRepeat);
    }
  }

  @override
  void dispose() {
    _volta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _volta,
    child: widget.child,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, -2 * math.sin(math.pi * _volta.value)), child: child),
  );
}
