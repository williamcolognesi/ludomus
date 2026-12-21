import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

enum LmEtiquetaTipo { moeda, sucesso, espera, info }

/// Etiqueta pequena: "+10" moedas, "Esperando o Guardião", "Feita".
class LmEtiqueta extends StatelessWidget {
  const LmEtiqueta({super.key, required this.texto, this.tipo = LmEtiquetaTipo.sucesso, this.icone});

  final String texto;
  final LmEtiquetaTipo tipo;
  final IconData? icone;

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
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space4, vertical: LmTokens.space1),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(LmTokens.radiusPill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 14, color: tipo == LmEtiquetaTipo.moeda ? c.moedaEscura : frente),
            const SizedBox(width: LmTokens.space2),
          ],
          Text(
            texto,
            style: TextStyle(fontSize: LmTokens.fontSizeSm, fontWeight: LmTokens.weightExtrabold, color: frente),
          ),
        ],
      ),
    );
  }
}
