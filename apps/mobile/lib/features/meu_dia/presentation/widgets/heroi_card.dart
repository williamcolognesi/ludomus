import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../textos_meu_dia.dart';
import 'estrela_do_dia.dart';

/// TODO(herói): trocar o rosto pelo herói de corpo inteiro, com as poses.
/// Saudação, herói com balão de fala e a barra da estrela do dia.
class HeroiCard extends StatelessWidget {
  const HeroiCard({super.key, required this.dia});

  final Dia dia;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final textos = TextosMeuDia(dia.faixa);
    return LmCard(
      cor: c.primariaSuave,
      corDaBorda: c.altoContraste ? null : Colors.transparent,
      padding: const EdgeInsets.all(LmTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(textos.saudacao(dia.jogadorNome), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: LmTokens.space6),
          Row(
            children: [
              LmRostoHeroi(faixa: dia.faixa, rotulo: dia.faixa == Faixa.kid ? 'Faísca, seu herói' : 'Brasa, seu herói'),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(LmTokens.space6),
                  decoration: BoxDecoration(
                    color: c.superficie,
                    borderRadius: BorderRadius.circular(LmTokens.radiusXl),
                    border: c.bordaDeContraste,
                  ),
                  child: Text(textos.balao(dia.estrela), style: Theme.of(context).textTheme.titleSmall),
                ),
              ),
            ],
          ),
          const SizedBox(height: LmTokens.space6),
          EstrelaDoDiaBarra(estrela: dia.estrela),
        ],
      ),
    );
  }
}
