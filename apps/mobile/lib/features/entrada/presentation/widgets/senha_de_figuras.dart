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
            spacing: LmTokens.space6,
            children: [
              for (var i = 0; i < EntrarNoJogo.quantasFiguras; i++)
                // 62, mais a borda. Vazio é tracejado; com figura, borda inteira.
                LmCard(
                  cor: c.superficie,
                  corDaBorda: c.bordaForte,
                  larguraDaBorda: 2,
                  raio: LmTokens.radiusCard,
                  tracejada: i >= escolhidas.length,
                  padding: EdgeInsets.zero,
                  child: SizedBox.square(
                    dimension: 62,
                    child: i < escolhidas.length ? Center(child: _Desenho(escolhidas[i], 34)) : null,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: LmTokens.spacePx22),
        for (var linha = 0; linha < 3; linha++) ...[
          if (linha > 0) const SizedBox(height: LmTokens.space5),
          Row(
            children: [
              for (var coluna = 0; coluna < 3; coluna++) ...[
                if (coluna > 0) const SizedBox(width: LmTokens.space5),
                Expanded(child: _Botao(Figura.values[linha * 3 + coluna], aoTocar)),
              ],
            ],
          ),
        ],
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
      raio: LmTokens.radius3xl,
      larguraDaBorda: 1,
      padding: EdgeInsets.zero,
      aoTocar: () => aoTocar(figura),
      child: ConstrainedBox(
        // 86 com a borda; cresce com a letra.
        constraints: const BoxConstraints(minHeight: 84),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
