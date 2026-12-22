import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';

/// Abas Manhã / Tarde / Noite com quantas missões já foram feitas.
class PeriodosTabs extends StatelessWidget {
  const PeriodosTabs({super.key, required this.dia, required this.selecionado, required this.aoSelecionar});

  final Dia dia;
  final Periodo selecionado;
  final ValueChanged<Periodo> aoSelecionar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final textos = TextosMeuDia(dia.faixa);
    return Container(
      padding: const EdgeInsets.all(LmTokens.space2),
      decoration: BoxDecoration(color: c.borda, borderRadius: BorderRadius.circular(LmTokens.radiusXl)),
      child: Row(
        children: [
          for (final p in Periodo.values)
            Expanded(
              child: _Aba(
                titulo: textos.periodo(p),
                feitas: dia.doPeriodo(p).where((m) => !m.pendente).length,
                total: dia.doPeriodo(p).length,
                selecionada: p == selecionado,
                aoTocar: () => aoSelecionar(p),
              ),
            ),
        ],
      ),
    );
  }
}

class _Aba extends StatelessWidget {
  const _Aba({
    required this.titulo,
    required this.feitas,
    required this.total,
    required this.selecionada,
    required this.aoTocar,
  });

  final String titulo;
  final int feitas;
  final int total;
  final bool selecionada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      selected: selecionada,
      button: true,
      label: '$titulo, $feitas de $total feitas',
      excludeSemantics: true,
      child: Material(
        color: selecionada ? c.superficie : Colors.transparent,
        borderRadius: BorderRadius.circular(LmTokens.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(LmTokens.radiusLg),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LmTokens.space5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(titulo, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(width: LmTokens.space2),
                Text('$feitas/$total', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
