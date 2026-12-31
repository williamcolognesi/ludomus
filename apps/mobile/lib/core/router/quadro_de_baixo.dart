import 'package:flutter/material.dart';

/// Quadro que sobe de baixo, com rota própria: qualquer tela abre pelo caminho, sem conhecer o módulo dele.
/// A tela de trás continua onde estava.
class QuadroDeBaixo<T> extends Page<T> {
  const QuadroDeBaixo({super.key, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => ModalBottomSheetRoute<T>(
    settings: this,
    isScrollControlled: true,
    useSafeArea: true,
    barrierLabel: MaterialLocalizations.of(context).scrimLabel,
    builder: (_) => child,
  );
}
