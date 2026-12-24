import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';
import 'icone_missao.dart';

/// O que os três quadros de prova têm em comum: a missão, o pedido e os botões (US-J03).
class MolduraDaProva extends StatelessWidget {
  const MolduraDaProva({
    super.key,
    required this.missao,
    required this.tipo,
    required this.pedido,
    required this.corpo,
    required this.aoEnviar,
  });

  final Missao missao;

  /// "Mande uma foto", "Grave um áudio", "Escreva uma frase".
  final String tipo;
  final String pedido;
  final List<Widget> corpo;

  /// Nulo enquanto não há o que enviar.
  final VoidCallback? aoEnviar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(LmTokens.space8, 0, LmTokens.space8, LmTokens.space8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: LmTokens.spacePx40,
                    height: LmTokens.spacePx40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primariaSuave,
                      borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                      border: c.bordaDeContraste,
                    ),
                    child: LmIcone(iconeDaMissao(missao.icone), tamanho: 22, cor: c.primariaEscura),
                  ),
                  const SizedBox(width: LmTokens.space5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tipo, style: t.bodySmall),
                        Semantics(header: true, child: Text(missao.titulo, style: t.titleMedium)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LmTokens.space6),
              Text(pedido, style: t.labelLarge),
              const SizedBox(height: LmTokens.space6),
              ...corpo,
              const SizedBox(height: LmTokens.space7),
              FilledButton(
                onPressed: aoEnviar,
                style: FilledButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
                child: const Text('Enviar ao Guardião', textAlign: TextAlign.center),
              ),
              const SizedBox(height: LmTokens.space4),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
