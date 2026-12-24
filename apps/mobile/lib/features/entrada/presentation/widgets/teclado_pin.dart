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
            spacing: LmTokens.spacePx16,
            children: [
              for (var i = 0; i < EntrarNoJogo.tamanhoDoPin; i++)
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < digitados ? c.primaria : null,
                    border: Border.all(color: c.primaria, width: 2),
                  ),
                ),
            ],
          ),
        ),
        // 26 no protótipo.
        const SizedBox(height: LmTokens.space9 + LmTokens.spacePx2),
        for (final (n, linha) in _linhas.indexed) ...[
          if (n > 0) const SizedBox(height: LmTokens.space5),
          Row(
            children: [
              for (final (i, tecla) in linha.indexed) ...[
                if (i > 0) const SizedBox(width: LmTokens.space5),
                Expanded(child: tecla.isEmpty ? const SizedBox.shrink() : _tecla(context, tecla)),
              ],
            ],
          ),
        ],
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
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
