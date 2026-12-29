import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/conquistas.dart';
import '../textos_conquistas.dart';

/// Uma das 8 medalhas. Tocar mostra embaixo o que ela conta.
class MedalhaCard extends StatelessWidget {
  const MedalhaCard({super.key, required this.medalha, required this.escolhida, required this.aoTocar});

  final Medalha medalha;
  final bool escolhida;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      container: true,
      button: true,
      selected: escolhida,
      label: TextosConquistas.rotuloDaMedalha(medalha),
      onTap: aoTocar,
      excludeSemantics: true,
      child: LmCard(
        aoTocar: aoTocar,
        raio: LmTokens.radiusXl,
        corDaBorda: escolhida ? c.primaria : c.borda,
        larguraDaBorda: escolhida ? 2 : 1.5,
        padding: const EdgeInsets.fromLTRB(LmTokens.spacePx2, LmTokens.space4, LmTokens.spacePx2, LmTokens.space3),
        child: Column(
          children: [
            _Desenho(medalha: medalha),
            const SizedBox(height: LmTokens.space1),
            Text(
              medalha.nome,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(height: 1.2, color: medalha.ganha ? c.texto : c.textoSuave),
            ),
          ],
        ),
      ),
    );
  }
}

class _Desenho extends StatelessWidget {
  const _Desenho({required this.medalha});

  final Medalha medalha;

  static String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final (cor, traco) = switch (medalha.codigo) {
      CodigoDaMedalha.primeiraMissao => (LmTokens.kidPrimary, 'M6 21V4M6 4h10l-2 4 2 4H6'),
      CodigoDaMedalha.seteEstrelas => (
        LmTokens.rewardCoinDark,
        'M12 3l2.6 5.4 5.9.8-4.3 4.1 1 5.8L12 16.4l-5.2 2.7 1-5.8-4.3-4.1 5.9-.8z',
      ),
      CodigoDaMedalha.primeiroChefe => (LmTokens.achievementOrange, 'M14 4l6 0 0 6-9 9-3-3zM5 15l4 4M3 21l3-3'),
      CodigoDaMedalha.ideiaAprovada => (
        LmTokens.achievementBlue,
        'M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z',
      ),
      CodigoDaMedalha.semanaCheia => (
        LmTokens.achievementPurple,
        'M3.5 5h17v15h-17zM8 3v4M16 3v4M3.5 10h17M8 14l2.5 2.5L16 12',
      ),
      CodigoDaMedalha.dezEstudos => (LmTokens.teenAccent, 'M4 19V5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2'),
      CodigoDaMedalha.cinquenta => (LmTokens.rewardCoinDark, 'M7 4h10v5a5 5 0 0 1-10 0zM12 14v4M8 20h8'),
      CodigoDaMedalha.cacadorChefes => (LmTokens.achievementOrange, 'M6 3h12l3 6-9 12L3 9zM3 9h18'),
    };
    final ganha = medalha.ganha;
    final fita = ganha ? LmTokens.achievementRed : c.borda;
    final aro = ganha ? LmTokens.heroFaiscaOutline : c.bordaForte;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-22 -20 44 46">'
      '<path d="M-9,6 L-13,22 L-7,19 L-4,24 L-1,9 Z M9,6 L13,22 L7,19 L4,24 L1,9 Z" fill="${_hex(fita)}"/>'
      '<circle r="15" fill="${_hex(ganha ? cor : c.fundo)}" stroke="${_hex(aro)}" stroke-width="2.4"/>'
      '<g transform="translate(-9,-9) scale(.75)"><path d="$traco" fill="none" '
      'stroke="${_hex(ganha ? LmTokens.kidOnAction : c.bordaForte)}" stroke-width="2.4" stroke-linecap="round" '
      'stroke-linejoin="round"/></g></svg>',
      width: 44,
      height: 46,
      excludeFromSemantics: true,
    );
  }
}
