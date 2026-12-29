import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/components/componentes.dart';
import 'rotas.dart';

enum AbaDoJogo {
  hoje('Hoje', LmIcones.hoje, Rotas.meuDia),
  heroi('Herói', LmIcones.heroi, Rotas.heroi),
  loja('Loja', LmIcones.loja, Rotas.loja),
  conquistas('Conquistas', LmIcones.conquistas, null);

  const AbaDoJogo(this.nome, this.icone, this.rota);

  final String nome;
  final LmIcones icone;

  /// Nula enquanto a tela não existe.
  final String? rota;
}

/// As abas de baixo, iguais em todas as telas do jogador.
class BarraDoJogo extends StatelessWidget {
  const BarraDoJogo({super.key, required this.atual});

  final AbaDoJogo atual;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: c.borda, width: c.larguraBorda),
        ),
      ),
      child: NavigationBar(
        selectedIndex: atual.index,
        onDestinationSelected: (i) {
          final aba = AbaDoJogo.values[i];
          if (aba == atual) return;
          if (aba.rota case final rota?) return context.go(rota);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${aba.nome} chega em breve.')));
        },
        destinations: [for (final a in AbaDoJogo.values) NavigationDestination(icon: LmIcone(a.icone), label: a.nome)],
      ),
    );
  }
}
