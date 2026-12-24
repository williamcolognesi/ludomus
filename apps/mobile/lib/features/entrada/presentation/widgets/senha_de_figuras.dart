import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/casos_de_uso/casos_de_uso_entrada.dart';
import '../../domain/entidades/figura.dart';

/// 3 espaços e as 9 figuras.
class SenhaDeFiguras extends StatelessWidget {
  const SenhaDeFiguras({super.key, required this.escolhidas, required this.aoTocar});

  final List<Figura> escolhidas;
  final ValueChanged<Figura> aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          label: '${escolhidas.length} de ${EntrarNoJogo.quantasFiguras} figuras escolhidas',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < EntrarNoJogo.quantasFiguras; i++)
                Container(
                  width: 62,
                  height: 62,
                  margin: const EdgeInsets.symmetric(horizontal: LmTokens.space3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.superficie,
                    borderRadius: BorderRadius.circular(LmTokens.radiusXl),
                    border: Border.all(color: i < escolhidas.length ? c.primaria : c.textoSuave, width: 2),
                  ),
                  child: i < escolhidas.length ? _Desenho(escolhidas[i], 34) : null,
                ),
            ],
          ),
        ),
        const SizedBox(height: LmTokens.space8),
        for (var linha = 0; linha < 3; linha++)
          Padding(
            padding: const EdgeInsets.only(bottom: LmTokens.space5),
            child: Row(
              children: [
                for (var coluna = 0; coluna < 3; coluna++) ...[
                  if (coluna > 0) const SizedBox(width: LmTokens.space5),
                  Expanded(child: _Botao(Figura.values[linha * 3 + coluna], aoTocar)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao(this.figura, this.aoTocar);

  final Figura figura;
  final ValueChanged<Figura> aoTocar;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: figura.rotulo,
    excludeSemantics: true,
    onTap: () => aoTocar(figura),
    child: LmCard(
      padding: const EdgeInsets.symmetric(vertical: LmTokens.space6),
      aoTocar: () => aoTocar(figura),
      child: Column(
        children: [
          _Desenho(figura, 40),
          const SizedBox(height: LmTokens.space2),
          Text(
            figura.rotulo,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.cores.textoSuave),
          ),
        ],
      ),
    ),
  );
}

class _Desenho extends StatelessWidget {
  const _Desenho(this.figura, this.tamanho);

  final Figura figura;
  final double tamanho;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/figuras/${figura.name}.svg', width: tamanho, height: tamanho);
}
