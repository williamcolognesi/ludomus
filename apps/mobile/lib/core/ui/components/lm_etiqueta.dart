import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

enum LmEtiquetaTipo { moeda, sucesso, espera, info }

/// Etiqueta pequena: "+10" moedas, "Esperando o Guardião", "Feita".
class LmEtiqueta extends StatelessWidget {
  const LmEtiqueta({super.key, required this.texto, this.tipo = LmEtiquetaTipo.sucesso, this.icone});

  final String texto;
  final LmEtiquetaTipo tipo;
  final Widget? icone;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final (fundo, frente) = switch (tipo) {
      LmEtiquetaTipo.moeda => (c.ouroSuave, c.textoOuro),
      LmEtiquetaTipo.sucesso => (c.primariaSuave, c.primariaEscura),
      LmEtiquetaTipo.espera => (c.ouroMaisSuave, c.textoOuro),
      LmEtiquetaTipo.info => (c.infoSuave, c.info),
    };
    return Container(
      padding: EdgeInsets.fromLTRB(
        icone == null ? LmTokens.space4 : LmTokens.spacePx5,
        LmTokens.spacePx2,
        LmTokens.space4,
        LmTokens.spacePx2,
      ),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(LmTokens.radiusPill),
        border: c.bordaDeContraste,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[icone!, const SizedBox(width: LmTokens.space1)],
          Flexible(
            child: Text(texto, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: frente)),
          ),
        ],
      ),
    );
  }
}
