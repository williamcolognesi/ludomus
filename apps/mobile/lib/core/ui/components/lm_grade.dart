import 'package:flutter/material.dart';

import '../tokens/ludomus_tokens.g.dart';

/// Linhas com cartões da mesma altura, que crescem com a letra.
class LmGrade extends StatelessWidget {
  const LmGrade({super.key, required this.colunas, required this.children, this.espaco = LmTokens.space5});

  final int colunas;
  final double espaco;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    spacing: espaco,
    children: [
      for (var i = 0; i < children.length; i += colunas)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: espaco,
            children: [
              for (var j = i; j < i + colunas; j++)
                Expanded(child: j < children.length ? children[j] : const SizedBox.shrink()),
            ],
          ),
        ),
    ],
  );
}
