import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';

/// Chefe da semana: vida, derrotado ou semana de descanso.
class ChefeCard extends StatelessWidget {
  const ChefeCard({super.key, required this.chefe});

  /// `null` = semana de descanso.
  final Chefe? chefe;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final chefe = this.chefe;

    final Widget conteudo;
    if (chefe == null) {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Semana de descanso', style: t.titleSmall),
          Text('O chefe volta segunda', style: t.bodySmall),
        ],
      );
    } else if (chefe.derrotado) {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chefe da semana', style: t.bodySmall),
          Text('${chefe.nome} derrotado!', style: t.titleSmall?.copyWith(color: c.primariaEscura)),
        ],
      );
    } else {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chefe da semana · ${chefe.habilidade}', style: t.bodySmall),
          Text(chefe.nome, style: t.titleMedium),
          const SizedBox(height: LmTokens.space3),
          Semantics(
            label: 'Vida do chefe: ${chefe.vida} de ${chefe.vidaTotal}',
            excludeSemantics: true,
            child: LmBarraProgresso(valor: chefe.vida / chefe.vidaTotal, cor: c.moedaEscura),
          ),
        ],
      );
    }

    return LmCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.ouroSuave,
              borderRadius: BorderRadius.circular(LmTokens.radiusLg),
              border: c.bordaDeContraste,
            ),
            child: Icon(chefe == null ? Icons.bedtime_outlined : Icons.shield_outlined, color: c.textoOuro),
          ),
          const SizedBox(width: LmTokens.space6),
          Expanded(child: conteudo),
        ],
      ),
    );
  }
}
