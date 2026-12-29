import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/semana_de_moedas.dart';
import '../textos_loja.dart';

/// Fundo e texto do que saiu numa troca: laranja no tema claro; nos outros, as cores de aviso do tema.
(Color, Color) coresDaTroca(BuildContext context) {
  final c = context.cores;
  return c.altoContraste || Theme.of(context).brightness == Brightness.dark
      ? (c.avisoSuave, c.textoAviso)
      : (LmTokens.statusOrangeSoft, LmTokens.statusOrangeText);
}

/// Uma linha de Minhas moedas: quanto entrou ou saiu, de onde e quando.
class LinhaDoExtrato extends StatelessWidget {
  const LinhaDoExtrato({super.key, required this.lancamento, required this.agora});

  final Lancamento lancamento;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final l = lancamento;
    final (fundo, frente) = switch (l.tipo) {
      TipoDoLancamento.trocaDevolvida => (c.infoSuave, c.info),
      TipoDoLancamento.troca => coresDaTroca(context),
      _ => (c.primariaSuave, c.primariaEscura),
    };
    return Semantics(
      label: TextosLoja.linha(l, agora),
      excludeSemantics: true,
      child: LmCard(
        larguraDaBorda: 1,
        raio: LmTokens.radiusXl,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
        child: Row(
          spacing: LmTokens.space6,
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 58, minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: LmTokens.space3),
              decoration: BoxDecoration(
                color: fundo,
                borderRadius: BorderRadius.circular(LmTokens.radiusMd),
                border: c.bordaDeContraste,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  TextosLoja.comSinal(l.valor),
                  style: t.titleSmall?.copyWith(color: frente, fontWeight: LmTokens.weightBlack),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(TextosLoja.titulo(l), style: t.titleSmall?.copyWith(height: 1.2)),
                  Text(TextosLoja.detalhe(l, agora), style: t.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
