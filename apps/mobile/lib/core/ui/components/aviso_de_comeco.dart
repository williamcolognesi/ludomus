import 'package:flutter/material.dart';

import 'componentes.dart';

/// Para o jogador novo: como ganhar a primeira estrela, moeda ou medalha, no lugar de uma tela vazia.
class AvisoDeComeco extends StatelessWidget {
  const AvisoDeComeco({super.key, required this.titulo, required this.texto});

  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return LmCard(
      cor: c.primariaMaisSuave,
      larguraDaBorda: 1,
      raio: LmTokens.radiusCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: LmTokens.space1,
        children: [
          Text(titulo, style: t.titleSmall?.copyWith(color: c.primariaEscura)),
          Text(texto, style: t.bodyMedium?.copyWith(color: c.textoSuave)),
        ],
      ),
    );
  }
}
