import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/diario.dart';
import '../textos_diario.dart';

/// O mês, com um pontinho por missão feita. Dia sem nada fica só com o número.
class CalendarioDoMes extends StatelessWidget {
  const CalendarioDoMes({super.key, required this.diario, required this.escolhido, required this.aoEscolher});

  final Diario diario;
  final int escolhido;
  final ValueChanged<int> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final cabecalho = Theme.of(context).textTheme.labelMedium?.copyWith(color: c.textoSuave);
    return LayoutBuilder(
      builder: (context, espaco) {
        // Sete dias de 44 vêm antes da margem: em tela estreita, é ela que encolhe.
        final sobra = math.max(0.0, (espaco.maxWidth - 7 * LmTokens.a11yMinTouch) / 2 - c.larguraBorda);
        final margem = math.min(LmTokens.space8, sobra);
        final dentro = math.min(LmTokens.space4, sobra - margem);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: margem),
          child: LmCard(
            larguraDaBorda: 1,
            raio: LmTokens.radius3xl,
            padding: EdgeInsets.fromLTRB(dentro, LmTokens.space6, dentro, LmTokens.space4),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (final s in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
                        Expanded(
                          child: Text(s, textAlign: TextAlign.center, style: cabecalho),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: LmTokens.spacePx2),
                LmGrade(
                  colunas: 7,
                  espaco: 0,
                  children: [
                    for (var i = 0; i < diario.vaziosNoComeco; i++) const SizedBox.shrink(),
                    for (var dia = 1; dia <= diario.totalDeDias; dia++)
                      _Dia(
                        key: ValueKey(dia),
                        diario: diario,
                        dia: dia,
                        escolhido: dia == escolhido,
                        aoTocar: diario.jaChegou(dia) ? () => aoEscolher(dia) : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({super.key, required this.diario, required this.dia, required this.escolhido, this.aoTocar});

  final Diario diario;
  final int dia;
  final bool escolhido;

  /// Nulo no dia que ainda não chegou.
  final VoidCallback? aoTocar;

  static const _ponto = LmTokens.spacePx5;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final corDoPonto = escolhido ? c.sobreAcao : c.primaria;
    final borda = escolhido
        ? c.acao
        : diario.ehHoje(dia)
        ? c.primaria
        : Colors.transparent;
    return Semantics(
      container: true,
      button: true,
      enabled: aoTocar != null,
      selected: escolhido,
      label: TextosDiario.rotuloDoDia(diario, dia),
      onTap: aoTocar,
      excludeSemantics: true,
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(LmTokens.radiusLg),
        child: Padding(
          // O vão entre os dias também recebe o toque.
          padding: const EdgeInsets.all(LmTokens.spacePx2),
          child: Container(
            constraints: const BoxConstraints(minHeight: LmTokens.a11yMinTouch),
            padding: const EdgeInsets.symmetric(vertical: LmTokens.spacePx2),
            decoration: BoxDecoration(
              color: escolhido ? c.acao : null,
              borderRadius: BorderRadius.circular(LmTokens.radiusLg),
              border: Border.all(color: borda, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: LmTokens.spacePx2,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$dia',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      height: 1.1,
                      // No alto contraste a cor é a mesma: o peso separa o dia que ainda não chegou.
                      fontWeight: aoTocar == null ? LmTokens.weightRegular : null,
                      color: escolhido
                          ? c.sobreAcao
                          : aoTocar == null
                          ? (context.temaClaro ? c.bordaForte : c.textoSuave)
                          : c.texto,
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _ponto),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: LmTokens.spacePx2,
                    runSpacing: LmTokens.spacePx2,
                    children: [
                      for (var i = 0; i < diario.doDia(dia).feitas; i++)
                        Container(
                          width: _ponto,
                          height: _ponto,
                          decoration: BoxDecoration(color: corDoPonto, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
