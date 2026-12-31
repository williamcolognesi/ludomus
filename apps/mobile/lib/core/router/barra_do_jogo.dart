import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/components/componentes.dart';
import 'rotas.dart';

enum AbaDoJogo {
  hoje('Hoje', LmIcones.hoje, Rotas.meuDia),
  heroi('Herói', LmIcones.heroi, Rotas.heroi),
  loja('Loja', LmIcones.loja, Rotas.loja),
  conquistas('Conquistas', LmIcones.conquistas, Rotas.conquistas);

  const AbaDoJogo(this.nome, this.icone, this.rota);

  final String nome;
  final LmIcones icone;
  final String rota;
}

/// As abas de baixo, iguais em todas as telas do jogador.
class BarraDoJogo extends StatelessWidget {
  const BarraDoJogo({super.key, required this.atual});

  final AbaDoJogo atual;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final tema = NavigationBarTheme.of(context);
    final estreita = math.min(1.0, MediaQuery.sizeOf(context).width / 360);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: c.borda, width: c.larguraBorda),
        ),
      ),
      child: NavigationBar(
        selectedIndex: atual.index,
        // Em tela mais estreita que 360, a letra grande encolhe até "Conquistas" caber na linha.
        labelTextStyle: WidgetStateProperty.resolveWith((estados) {
          final estilo = tema.labelTextStyle?.resolve(estados);
          final tamanho = estilo?.fontSize;
          return tamanho == null
              ? estilo
              : estilo!.copyWith(fontSize: math.max(LmTokens.fontSizeSm, tamanho * estreita));
        }),
        // Vale também para a aba atual: do Meu diário, "Hoje" volta ao Meu dia.
        onDestinationSelected: (i) => context.go(AbaDoJogo.values[i].rota),
        destinations: [for (final a in AbaDoJogo.values) NavigationDestination(icon: LmIcone(a.icone), label: a.nome)],
      ),
    );
  }
}
