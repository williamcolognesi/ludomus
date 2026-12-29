import 'package:flutter/material.dart';

import '../theme/ludomus_theme.dart';
import 'componentes.dart';

/// "Trocar por Coroa?": pergunta antes de gastar estrelas ou moedas. Verdadeiro só em "Confirmar troca".
Future<bool> confirmarTroca(
  BuildContext context, {
  required Widget figura,
  required String nome,
  required String texto,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmarTroca(figura: figura, nome: nome, texto: texto),
    ) ??
    false;

class _ConfirmarTroca extends StatelessWidget {
  const _ConfirmarTroca({required this.figura, required this.nome, required this.texto});

  final Widget figura;
  final String nome;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final nao = OutlinedButton(
      onPressed: () => Navigator.pop(context, false),
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48), padding: _folga),
      child: const Text('Agora não', textAlign: TextAlign.center),
    );
    final sim = FilledButton(
      onPressed: () => Navigator.pop(context, true),
      style: FilledButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48), padding: _folga),
      child: const Text('Confirmar troca', textAlign: TextAlign.center),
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
              child: Text('Trocar por $nome?', textAlign: TextAlign.center, style: t.titleLarge),
            ),
            const SizedBox(height: LmTokens.space4),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(color: c.textoSuave),
            ),
            const SizedBox(height: LmTokens.spacePx18),
            if (context.letraGrande) ...[
              sim,
              const SizedBox(height: LmTokens.space4),
              nao,
            ] else
              Row(
                spacing: LmTokens.space4,
                children: [
                  Expanded(flex: 5, child: nao),
                  Expanded(flex: 7, child: sim),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static const _folga = EdgeInsets.symmetric(horizontal: LmTokens.space4, vertical: LmTokens.space4);
}
