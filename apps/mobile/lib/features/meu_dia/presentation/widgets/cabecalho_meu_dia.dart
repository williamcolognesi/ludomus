import 'package:flutter/material.dart';

import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';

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
    final dia = Text(dataCurta(data), style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: c.textoSuave));
    final acoes = [
      LmPill(icone: const LmEstrela(), texto: '$estrelas', rotulo: '$estrelas estrelas'),
      const SizedBox(width: LmTokens.space3),
      LmPill(icone: const LmMoeda(), texto: '$moedas', rotulo: '$moedas moedas'),
      LmBotaoRedondo(
        icone: LmIcones.sino,
        rotulo: switch (novidades) {
          0 => 'Novidades',
          1 => 'Novidades: 1 nova',
          _ => 'Novidades: $novidades novas',
        },
        contador: novidades,
        aoTocar: aoAbrirNovidades,
      ),
      LmBotaoRedondo(icone: LmIcones.sair, rotulo: 'Trocar de jogador', aoTocar: aoSair),
    ];
    // Com letra grande, a data ganha uma linha só dela.
    if (context.letraGrande) {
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
