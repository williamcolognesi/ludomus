import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../textos_meu_dia.dart';
import 'estrela_do_dia.dart';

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
      corDaBorda: Colors.transparent,
      padding: const EdgeInsets.all(LmTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(textos.saudacao(dia.jogadorNome), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: LmTokens.space6),
          Row(
            children: [
              _HeroiProvisorio(faixa: dia.faixa),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(LmTokens.space6),
                  decoration: BoxDecoration(
                    color: c.superficie,
                    borderRadius: BorderRadius.circular(LmTokens.radiusXl),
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

/// TODO(herói): trocar pela arte do Faísca e do Brasa (SVG ou Rive) com as poses.
class _HeroiProvisorio extends StatelessWidget {
  const _HeroiProvisorio({required this.faixa});

  final Faixa faixa;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      label: faixa == Faixa.kid ? 'Faísca, seu herói' : 'Brasa, seu herói',
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: c.destaque,
          shape: BoxShape.circle,
          border: Border.all(color: c.contornoHeroi, width: 2.5),
        ),
        child: Icon(Icons.local_fire_department_rounded, size: 48, color: c.primariaEscura),
      ),
    );
  }
}
