import 'package:flutter/material.dart';

import 'componentes.dart';

/// Cartão grande no lugar do conteúdo: dia livre, loja vazia ou falha ao abrir.
class EstadoEspecialCard extends StatelessWidget {
  const EstadoEspecialCard({super.key, this.icone, required this.titulo, required this.texto, this.acao, this.aoAgir});

  /// Opcional. Aparece com 28 de tamanho, na cor de destaque.
  final Widget? icone;
  final String titulo;
  final String texto;
  final String? acao;
  final VoidCallback? aoAgir;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return LmCard(
      tracejada: true,
      cor: c.superficie,
      larguraDaBorda: 2,
      raio: LmTokens.radius3xl,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.spacePx18),
      child: Column(
        children: [
          if (icone case final icone?) ...[
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.primariaSuave, shape: BoxShape.circle, border: c.bordaDeContraste),
              child: IconTheme(
                data: IconThemeData(color: c.primariaEscura, size: 28),
                child: icone,
              ),
            ),
            const SizedBox(height: LmTokens.space5),
          ],
          Semantics(
            header: true,
            child: Text(titulo, style: t.titleMedium, textAlign: TextAlign.center),
          ),
          const SizedBox(height: LmTokens.space2),
          Text(
            texto,
            style: t.bodyMedium?.copyWith(fontWeight: LmTokens.weightRegular, color: c.textoSuave),
            textAlign: TextAlign.center,
          ),
          if (acao != null) ...[
            const SizedBox(height: LmTokens.space7),
            OutlinedButton(
              onPressed: aoAgir,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, LmTokens.a11yMinTouch),
                foregroundColor: c.primariaEscura,
                side: BorderSide(color: c.borda, width: c.larguraBorda),
              ),
              child: Text(acao!),
            ),
          ],
        ],
      ),
    );
  }
}
