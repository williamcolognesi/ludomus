import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';

/// Cartão grande que ocupa o lugar da missão atual em estados especiais:
/// esperando ajuda, dia livre, período sem missões.
class EstadoEspecialCard extends StatelessWidget {
  const EstadoEspecialCard({
    super.key,
    required this.icone,
    required this.titulo,
    required this.texto,
    this.acao,
    this.aoAgir,
  });

  final IconData icone;
  final String titulo;
  final String texto;
  final String? acao;
  final VoidCallback? aoAgir;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return LmCard(
      padding: const EdgeInsets.all(LmTokens.space8),
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: c.primariaSuave,
            child: Icon(icone, color: c.primariaEscura, size: 30),
          ),
          const SizedBox(height: LmTokens.space6),
          Text(titulo, style: t.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: LmTokens.space2),
          Text(texto, style: t.bodyMedium?.copyWith(fontWeight: LmTokens.weightRegular, color: c.textoSuave), textAlign: TextAlign.center),
          if (acao != null) ...[
            const SizedBox(height: LmTokens.space7),
            SizedBox(width: double.infinity, child: OutlinedButton(onPressed: aoAgir, child: Text(acao!))),
          ],
        ],
      ),
    );
  }
}
