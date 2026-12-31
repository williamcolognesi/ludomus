import 'package:flutter/material.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';
import 'lm_icone.dart';

/// Setas dos dois lados do período que está na tela: a semana, o mês.
class LmSetas extends StatelessWidget {
  const LmSetas({
    super.key,
    required this.periodo,
    required this.anterior,
    required this.seguinte,
    this.aoVoltar,
    this.aoAvancar,
  });

  /// O nome do período, lido em voz alta quando muda.
  final Widget periodo;

  /// "Semana anterior", para o leitor de tela.
  final String anterior;
  final String seguinte;

  /// Nulo desativa a seta.
  final VoidCallback? aoVoltar;
  final VoidCallback? aoAvancar;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      _seta(context, anterior, aoVoltar, virada: false),
      Expanded(
        child: Semantics(liveRegion: true, container: true, child: Center(child: periodo)),
      ),
      _seta(context, seguinte, aoAvancar, virada: true),
    ],
  );

  Widget _seta(BuildContext context, String rotulo, VoidCallback? aoTocar, {required bool virada}) {
    final c = context.cores;
    return IconButton(
      tooltip: rotulo,
      onPressed: aoTocar,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(LmTokens.a11yMinTouch),
        backgroundColor: c.superficie,
        // No alto contraste não há cor apagada: a seta desativada perde o contorno.
        side: c.altoContraste && aoTocar == null ? BorderSide.none : BorderSide(color: c.borda, width: c.larguraBorda),
      ),
      icon: Transform.flip(
        flipX: virada,
        child: LmIcone(
          LmIcones.voltar,
          tamanho: 18,
          cor: aoTocar == null ? (c.altoContraste ? c.bordaForte : c.desabilitado) : c.texto,
        ),
      ),
    );
  }
}
