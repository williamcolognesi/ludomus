import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';

/// Mensagem gentil que o leitor de tela anuncia sozinho.
class AvisoDeErro extends StatelessWidget {
  const AvisoDeErro(this.mensagem, {super.key});

  final String? mensagem;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      container: true,
      liveRegion: true,
      child: mensagem == null
          ? const SizedBox.shrink()
          : Container(
              margin: const EdgeInsets.only(top: LmTokens.space6),
              padding: const EdgeInsets.all(LmTokens.space6),
              decoration: BoxDecoration(
                color: c.ouroSuave,
                borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                border: c.bordaDeContraste,
              ),
              child: Text(mensagem!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
            ),
    );
  }
}
