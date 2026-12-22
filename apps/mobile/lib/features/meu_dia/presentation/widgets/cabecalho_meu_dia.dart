import 'package:flutter/material.dart';

import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';

/// Data, estrelas, moedas, sino de Novidades e sair.
class CabecalhoMeuDia extends StatelessWidget {
  const CabecalhoMeuDia({
    super.key,
    required this.data,
    required this.estrelas,
    required this.moedas,
    required this.novidades,
    required this.aoAbrirNovidades,
    required this.aoSair,
  });

  final DateTime data;
  final int estrelas;
  final int moedas;
  final int novidades;
  final VoidCallback aoAbrirNovidades;
  final VoidCallback aoSair;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final dia = Text(dataCurta(data), style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c.textoSuave));
    final acoes = [
      LmPill(icone: Icons.star_rounded, texto: '$estrelas', corDoIcone: c.estrela, rotulo: '$estrelas estrelas'),
      const SizedBox(width: LmTokens.space3),
      LmPill(
        icone: Icons.monetization_on_rounded,
        texto: '$moedas',
        corDoIcone: c.moedaEscura,
        rotulo: '$moedas moedas',
      ),
      const SizedBox(width: LmTokens.space2),
      IconButton(
        tooltip: 'Novidades',
        onPressed: aoAbrirNovidades,
        icon: Badge(
          isLabelVisible: novidades > 0,
          label: Text('$novidades'),
          backgroundColor: c.perigo,
          child: const Icon(Icons.notifications_none_rounded),
        ),
      ),
      IconButton(tooltip: 'Trocar de jogador', onPressed: aoSair, icon: const Icon(Icons.logout_rounded)),
    ];
    // Com letra grande, a data ganha uma linha só dela.
    if (MediaQuery.textScalerOf(context).scale(1) > 1.2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dia,
          Row(mainAxisAlignment: MainAxisAlignment.end, children: acoes),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: dia),
        ...acoes,
      ],
    );
  }
}
