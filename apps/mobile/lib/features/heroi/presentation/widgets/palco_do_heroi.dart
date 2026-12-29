import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/heroi_do_jogador.dart';
import '../textos_heroi.dart';

/// O herói grande, com o nome e as estrelas do jogador.
class PalcoDoHeroi extends StatelessWidget {
  const PalcoDoHeroi({super.key, required this.heroi});

  final HeroiDoJogador heroi;

  static const _altura = 176.0;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final estilo = Theme.of(context).textTheme.titleSmall;
    final nome = ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space3),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(LmTokens.radiusPill),
          border: Border.all(color: c.borda, width: c.larguraBorda),
        ),
        child: Text(heroi.visual.nome, style: estilo),
      ),
    );
    final estrelas = LmPill(icone: const LmEstrela(tamanho: 18), texto: TextosHeroi.estrelas(heroi.estrelas));
    final placas = Padding(
      padding: const EdgeInsets.all(LmTokens.space6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: LmTokens.space4,
        runSpacing: LmTokens.space4,
        children: [nome, estrelas],
      ),
    );
    final desenho = SizedBox(
      height: _altura,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: -20,
            right: -20,
            bottom: -46,
            height: 84,
            child: DecoratedBox(
              decoration: ShapeDecoration(color: c.sombraHeroi, shape: const OvalBorder()),
            ),
          ),
          Positioned(
            top: LmTokens.space5,
            child: Semantics(
              container: true,
              image: true,
              label: LmHeroi.descricao(heroi.visual, heroi.usando),
              child: LmBalanco(
                child: LmHeroi(visual: heroi.visual, itens: heroi.usando, tamanho: 146),
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.primariaSuave, borderRadius: BorderRadius.circular(LmTokens.radiusPanel)),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LmTokens.radiusPanel),
        border: c.bordaDeContraste,
      ),
      // Com letra grande, as placas não cabem ao lado do herói.
      child: context.letraGrande
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [placas, desenho])
          : Stack(
              children: [
                desenho,
                Positioned(left: 0, right: 0, top: 0, child: placas),
              ],
            ),
    );
  }
}
