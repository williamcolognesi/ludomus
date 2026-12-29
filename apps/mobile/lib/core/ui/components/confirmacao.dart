import 'package:flutter/material.dart';

import '../theme/ludomus_theme.dart';
import 'componentes.dart';

/// "Trocar por Coroa?": pergunta antes de gastar estrelas ou moedas. Verdadeiro só em "Confirmar troca".
Future<bool> confirmarTroca(
  BuildContext context, {
  required Widget figura,
  required String nome,
  required String texto,
}) => confirmar(
  context,
  figura: figura,
  titulo: 'Trocar por $nome?',
  texto: texto,
  nao: 'Agora não',
  sim: 'Confirmar troca',
);

/// Pergunta com dois botões. Fechar sem escolher conta como não.
Future<bool> confirmar(
  BuildContext context, {
  required Widget figura,
  required String titulo,
  required String texto,
  required String nao,
  required String sim,
  bool perigo = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) =>
          _Confirmacao(figura: figura, titulo: titulo, texto: texto, nao: nao, sim: sim, perigo: perigo),
    ) ??
    false;

class _Confirmacao extends StatelessWidget {
  const _Confirmacao({
    required this.figura,
    required this.titulo,
    required this.texto,
    required this.nao,
    required this.sim,
    required this.perigo,
  });

  final Widget figura;
  final String titulo;
  final String texto;
  final String nao;
  final String sim;

  /// O "sim" em vermelho.
  final bool perigo;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final botaoNao = OutlinedButton(
      onPressed: () => Navigator.pop(context, false),
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48), padding: _folga),
      child: Text(nao, textAlign: TextAlign.center),
    );
    final botaoSim = FilledButton(
      onPressed: () => Navigator.pop(context, true),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, LmTokens.spacePx48),
        padding: _folga,
        backgroundColor: perigo ? c.perigoAcao : null,
        foregroundColor: perigo ? c.sobrePerigoAcao : null,
      ),
      child: Text(sim, textAlign: TextAlign.center),
    );
    return Dialog(
      backgroundColor: c.superficie,
      insetPadding: const EdgeInsets.all(LmTokens.space9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LmTokens.radiusSheet),
        side: c.altoContraste ? BorderSide(color: c.borda, width: c.larguraBorda) : BorderSide.none,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LmTokens.spacePx22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: figura),
            const SizedBox(height: LmTokens.space7),
            Semantics(
              header: true,
              child: Text(titulo, textAlign: TextAlign.center, style: t.titleLarge),
            ),
            const SizedBox(height: LmTokens.space4),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: c.textoSuave),
            ),
            const SizedBox(height: LmTokens.spacePx18),
            if (context.letraGrande) ...[
              botaoSim,
              const SizedBox(height: LmTokens.space4),
              botaoNao,
            ] else
              Row(
                spacing: LmTokens.space4,
                children: [
                  Expanded(flex: 5, child: botaoNao),
                  Expanded(flex: 7, child: botaoSim),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static const _folga = EdgeInsets.symmetric(horizontal: LmTokens.space4, vertical: LmTokens.space4);
}
