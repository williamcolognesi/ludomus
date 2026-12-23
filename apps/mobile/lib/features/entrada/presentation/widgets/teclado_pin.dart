import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/casos_de_uso/casos_de_uso_entrada.dart';

/// 4 bolinhas e o teclado de números.
class TecladoPin extends StatelessWidget {
  const TecladoPin({super.key, required this.digitados, required this.aoDigitar, required this.aoApagar});

  final int digitados;
  final ValueChanged<String> aoDigitar;
  final VoidCallback aoApagar;

  static const _linhas = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['', '0', _apagar],
  ];
  static const _apagar = 'apagar';

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          label: '$digitados de ${EntrarNoJogo.tamanhoDoPin} números digitados',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < EntrarNoJogo.tamanhoDoPin; i++)
                Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: LmTokens.space4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < digitados ? c.primaria : null,
                    border: Border.all(color: c.primaria, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: LmTokens.space9),
        for (final linha in _linhas)
          Padding(
            padding: const EdgeInsets.fromLTRB(LmTokens.space7, 0, LmTokens.space7, LmTokens.space5),
            child: Row(
              children: [
                for (final (i, tecla) in linha.indexed) ...[
                  if (i > 0) const SizedBox(width: LmTokens.space5),
                  Expanded(child: tecla.isEmpty ? const SizedBox.shrink() : _tecla(context, tecla)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _tecla(BuildContext context, String tecla) {
    final apagar = tecla == _apagar;
    return OutlinedButton(
      onPressed: apagar ? aoApagar : () => aoDigitar(tecla),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 66),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LmTokens.radius2xl)),
        side: apagar ? BorderSide.none : null,
        backgroundColor: apagar ? Colors.transparent : null,
      ),
      child: apagar
          ? const Icon(Icons.backspace_outlined, semanticLabel: 'Apagar')
          : Text(
              tecla,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: LmTokens.weightExtrabold),
            ),
    );
  }
}
