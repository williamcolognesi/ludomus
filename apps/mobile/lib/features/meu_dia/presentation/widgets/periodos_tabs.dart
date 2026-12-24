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
      padding: EdgeInsets.symmetric(horizontal: c.altoContraste ? 0 : LmTokens.spacePx2),
      // No alto contraste não há faixa de fundo: cada aba tem a própria borda.
      decoration: c.altoContraste
          ? null
          : BoxDecoration(color: c.faixaAbas, borderRadius: BorderRadius.circular(LmTokens.radiusLg)),
      child: Row(
        children: [
          for (final p in Periodo.values)
            Expanded(
              child: _Aba(
                icone: switch (p) {
                  Periodo.manha => LmIcones.manha,
                  Periodo.tarde => LmIcones.tarde,
                  Periodo.noite => LmIcones.noite,
                },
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
    required this.icone,
    required this.titulo,
    required this.feitas,
    required this.total,
    required this.selecionada,
    required this.aoTocar,
  });

  final LmIcones icone;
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
    final frente = forte ? c.sobreAcao : c.texto;
    return Semantics(
      selected: selecionada,
      button: true,
      label: '$titulo, $feitas de $total feitas',
      onTap: aoTocar,
      excludeSemantics: true,
      // O toque pega a altura toda (44); o que aparece tem 36, como no protótipo.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx2, vertical: LmTokens.space2),
          child: Material(
            color: forte ? c.acao : (selecionada ? c.superficie : Colors.transparent),
            elevation: selecionada && !c.altoContraste ? 1 : 0,
            shadowColor: Colors.black38,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(LmTokens.radiusMd),
              side: c.altoContraste ? BorderSide(color: c.borda, width: c.larguraBorda) : BorderSide.none,
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              alignment: Alignment.center,
              // Com letra grande, a contagem desce para baixo do nome.
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: LmTokens.space2,
                children: [
                  LmIcone(icone, tamanho: 15, cor: frente),
                  Text(
                    titulo,
                    style: t.labelLarge
                        ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                        .copyWith(color: frente),
                  ),
                  Text('$feitas/$total', style: t.labelSmall?.copyWith(color: forte ? frente : c.textoSuave)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
