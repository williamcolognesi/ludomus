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
      padding: EdgeInsets.all(c.altoContraste ? 0 : LmTokens.space2),
      // No alto contraste não há faixa de fundo: cada aba tem a própria borda.
      decoration: c.altoContraste
          ? null
          : BoxDecoration(color: c.borda, borderRadius: BorderRadius.circular(LmTokens.radiusXl)),
      child: Row(
        spacing: c.altoContraste ? LmTokens.space3 : 0,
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
    final t = Theme.of(context).textTheme;
    final forte = c.altoContraste && selecionada;
    final frente = forte ? c.sobreAcao : null;
    return Semantics(
      selected: selecionada,
      button: true,
      label: '$titulo, $feitas de $total feitas',
      excludeSemantics: true,
      child: Material(
        color: forte ? c.acao : (selecionada ? c.superficie : Colors.transparent),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LmTokens.radiusLg),
          side: c.altoContraste ? BorderSide(color: c.borda, width: c.larguraBorda) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LmTokens.radiusLg),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LmTokens.space5),
            // Com letra grande, a contagem desce para baixo do nome.
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: LmTokens.space2,
              children: [
                Text(
                  titulo,
                  style: t.labelLarge
                      ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                      .copyWith(color: frente),
                ),
                Text('$feitas/$total', style: t.labelSmall?.copyWith(color: frente ?? c.textoSuave)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
