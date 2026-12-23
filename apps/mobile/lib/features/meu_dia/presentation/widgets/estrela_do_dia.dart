import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/dia.dart';

/// Quanto falta para a estrela do dia: bolinhas até 10 anos, barrinhas para 11+.
/// O contador nunca passa da meta (ex.: nunca "4 de 3").
class EstrelaDoDiaBarra extends StatelessWidget {
  const EstrelaDoDiaBarra({super.key, required this.estrela, required this.faixa});

  final EstrelaDoDia estrela;
  final Faixa faixa;

  @override
  Widget build(BuildContext context) {
    final feitas = estrela.feitas.clamp(0, estrela.meta);
    return Semantics(
      label: 'Estrela do dia: $feitas de ${estrela.meta}${estrela.ganhou ? ', ganhou' : ''}',
      excludeSemantics: true,
      child: faixa == Faixa.kid ? _bolinhas(context, feitas) : _barrinhas(context, feitas),
    );
  }

  Widget _bolinhas(BuildContext context, int feitas) {
    final c = context.cores;
    // Quebra a linha quando a letra é grande ou a meta é alta.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: LmTokens.space3,
      runSpacing: LmTokens.space3,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: LmTokens.space2),
          child: Text(
            'Estrela do dia',
            style: Theme.of(context).textTheme.labelLarge
                ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                .copyWith(color: c.primariaEscura),
          ),
        ),
        for (var i = 0; i < estrela.meta; i++)
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < feitas ? c.moeda : c.superficie,
              border: Border.all(color: c.contornoBolinha, width: 2),
            ),
          ),
        LmEstrela(cheia: estrela.ganhou, tamanho: 22),
      ],
    );
  }

  Widget _barrinhas(BuildContext context, int feitas) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final titulo = Text('Estrela do dia', style: t.labelMedium?.copyWith(color: c.textoSuave));
    final barra = Row(
      spacing: LmTokens.space3,
      children: [
        if (!context.letraGrande) SizedBox(width: 84, child: titulo),
        for (var i = 0; i < estrela.meta; i++)
          Expanded(
            child: Container(
              height: 8,
              decoration: BoxDecoration(
                color: i < feitas ? c.moeda : c.superficie,
                borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                border: c.altoContraste ? Border.all(color: c.borda) : null,
              ),
            ),
          ),
        LmEstrela(cheia: estrela.ganhou, tamanho: 22),
        Text('$feitas/${estrela.meta}', style: t.labelMedium),
      ],
    );
    if (!context.letraGrande) return barra;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [titulo, barra]);
  }
}
