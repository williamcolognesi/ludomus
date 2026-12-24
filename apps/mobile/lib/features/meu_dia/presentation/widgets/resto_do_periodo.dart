import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// As outras missões do período, numa linha do tempo.
/// Até 10 anos, fica fechada até a criança tocar; 11+, sempre aberta.
class RestoDoPeriodo extends StatefulWidget {
  const RestoDoPeriodo({super.key, required this.missoes, required this.periodo, required this.faixa});

  final List<Missao> missoes;
  final Periodo periodo;
  final Faixa faixa;

  @override
  State<RestoDoPeriodo> createState() => _RestoDoPeriodoState();
}

class _RestoDoPeriodoState extends State<RestoDoPeriodo> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final kid = widget.faixa == Faixa.kid;
    if (kid && !_aberto) {
      return Semantics(
        button: true,
        expanded: false,
        child: LmCard(
          tracejada: true,
          raio: LmTokens.radiusLg,
          larguraDaBorda: 1,
          corDaBorda: c.bordaForte,
          padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space2),
          aoTocar: () => setState(() => _aberto = true),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LmTokens.a11yMinTouch - 2 * LmTokens.space2 - 2),
            child: Center(
              child: Text(
                '${TextosMeuDia(widget.faixa).restoDoPeriodo(widget.periodo)} (${widget.missoes.length})',
                textAlign: TextAlign.center,
                style: t.labelLarge,
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        Stack(
          children: [
            Positioned(left: 0, top: 0, bottom: 0, width: 2, child: CustomPaint(painter: _LinhaTracejada(c.borda))),
            Padding(
              padding: const EdgeInsets.only(left: LmTokens.spacePx16),
              child: Column(spacing: LmTokens.space3, children: [for (final m in widget.missoes) _Item(m)]),
            ),
          ],
        ),
        if (kid)
          TextButton(
            onPressed: () => setState(() => _aberto = false),
            style: TextButton.styleFrom(
              minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch),
              foregroundColor: c.primariaEscura,
              textStyle: t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase),
            ),
            child: const Text('Esconder'),
          ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.missao);

  final Missao missao;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final feita = !missao.pendente;
    return MergeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space2),
            decoration: BoxDecoration(
              color: feita ? c.primariaMaisSuave : c.superficie,
              borderRadius: BorderRadius.circular(LmTokens.radiusLg),
              border: Border.all(color: c.borda, width: c.larguraBorda),
            ),
            child: Row(
              spacing: LmTokens.space5,
              children: [
                LmIcone(iconeDaMissao(missao.icone), tamanho: 20, cor: feita ? c.primariaEscura : c.textoSuave),
                Expanded(child: Text(missao.titulo, style: t.labelLarge)),
                Text(switch (missao.status) {
                  StatusMissao.aFazer => missao.ficouDeAntes ? 'quando puder' : 'depois',
                  StatusMissao.devolvida => 'para revisar',
                  StatusMissao.esperandoGuardiao => 'enviada',
                  StatusMissao.feita => 'feita',
                }, style: t.bodySmall),
              ],
            ),
          ),
          Positioned(
            left: -21,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: feita ? c.primaria : c.bordaForte,
                  border: Border.all(color: c.superficie, width: 2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinhaTracejada extends CustomPainter {
  const _LinhaTracejada(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = cor;
    for (var y = 0.0; y < size.height; y += 10) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, (size.height - y).clamp(0, 6)), tinta);
    }
  }

  @override
  bool shouldRepaint(_LinhaTracejada antes) => antes.cor != cor;
}
