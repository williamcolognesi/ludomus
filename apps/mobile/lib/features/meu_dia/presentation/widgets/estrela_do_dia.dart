import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';

/// Bolinhas da estrela do dia: uma por missão da meta, e a estrela no fim.
/// O contador nunca passa da meta (ex.: nunca "4 de 3").
class EstrelaDoDiaBarra extends StatelessWidget {
  const EstrelaDoDiaBarra({super.key, required this.estrela});

  final EstrelaDoDia estrela;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final feitas = estrela.feitas.clamp(0, estrela.meta);
    return Semantics(
      label: 'Estrela do dia: $feitas de ${estrela.meta}${estrela.ganhou ? ', ganhou' : ''}',
      excludeSemantics: true,
      // Quebra a linha quando a letra é grande ou a meta é alta.
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: LmTokens.space3,
        children: [
          Text(
            'Estrela do dia',
            style: Theme.of(context).textTheme.labelLarge
                ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                .copyWith(color: c.primariaEscura),
          ),
          const SizedBox(width: LmTokens.space5),
          for (var i = 0; i < estrela.meta; i++)
            Padding(
              padding: const EdgeInsets.only(right: LmTokens.space3),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < feitas ? c.estrela : c.superficie,
                  border: Border.all(color: i < feitas ? c.moedaEscura : c.borda, width: 2),
                ),
              ),
            ),
          Icon(
            estrela.ganhou ? Icons.star_rounded : Icons.star_outline_rounded,
            color: estrela.ganhou ? c.estrela : c.textoSuave,
            size: 26,
          ),
        ],
      ),
    );
  }
}
