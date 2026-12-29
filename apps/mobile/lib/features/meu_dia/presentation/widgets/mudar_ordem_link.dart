import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';

/// "Mudar a ordem da noite": some quando o jogador faz a primeira missão do período.
class MudarOrdemLink extends StatelessWidget {
  const MudarOrdemLink({super.key, required this.texto, required this.aoTocar});

  final String texto;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return TextButton.icon(
      onPressed: aoTocar,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(LmTokens.a11yMinTouch),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: c.primariaSuave,
        foregroundColor: c.primariaEscura,
        disabledForegroundColor: c.primariaEscura,
        disabledBackgroundColor: c.primariaSuave,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LmTokens.radiusLg)),
        side: c.altoContraste ? BorderSide(color: c.borda, width: c.larguraBorda) : null,
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      icon: LmIcone(LmIcones.ordem, tamanho: 18, cor: c.primariaEscura),
      label: Text(texto, textAlign: TextAlign.center),
    );
  }
}
