import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/conquistas.dart';
import '../textos_conquistas.dart';

/// Um chefe do rodízio: vencido, ou a sombra de um que ainda vem.
class ChefeVencidoCard extends StatelessWidget {
  const ChefeVencidoCard({super.key, required this.chefe, required this.faixa, required this.posicao});

  /// Nulo quando ainda não venceu.
  final ChefeVencido? chefe;
  final Faixa faixa;
  final int posicao;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final chefe = this.chefe;
    final kid = faixa == Faixa.kid;
    final (fundo, desenho) = switch (chefe?.codigo) {
      null => (
        !context.temaClaro
            ? c.superficie
            : kid
            ? LmTokens.kidTabsBackground
            : LmTokens.webSurfaceAlt,
        'chefe_misterio_${posicao.isEven ? 1 : 2}',
      ),
      'monstro' => (LmTokens.statusDangerSoft, 'chefe_monstro'),
      'sofa' => (LmTokens.teenPrimarySoft, 'chefe_sofa'),
      'nuvem' => (LmTokens.statusInfoSoftAlt, 'chefe_nuvem'),
      _ => (kid ? LmTokens.kidBossSoft : LmTokens.teenBossSoft, 'cogumelo_${kid ? 'laranja' : 'verde'}_derrotado'),
    };
    return Semantics(
      container: true,
      label: chefe == null ? 'Chefe ainda não vencido' : TextosConquistas.rotuloDoChefe(chefe),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(LmTokens.space1, LmTokens.space4, LmTokens.space1, LmTokens.space3),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(LmTokens.radiusXl),
          border: c.bordaDeContraste,
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SvgPicture.asset(
                  'assets/ilustracoes/$desenho.svg',
                  width: 48,
                  height: 48,
                  colorFilter: chefe == null ? ColorFilter.mode(c.bordaForte, BlendMode.srcIn) : null,
                ),
                if (chefe == null)
                  Text(
                    '?',
                    // Faz parte do desenho: não cresce com a letra.
                    textScaler: TextScaler.noScaling,
                    style: t.titleMedium?.copyWith(fontSize: LmTokens.fontSize2xl, color: c.superficie),
                  ),
              ],
            ),
            Text(
              chefe == null ? 'Em breve' : TextosConquistas.nomeCurto(chefe),
              textAlign: TextAlign.center,
              // O fundo do vencido é claro em todos os temas, porque os desenhos têm traço escuro.
              style: t.labelSmall?.copyWith(color: chefe == null ? c.textoSuave : LmTokens.kidText),
            ),
          ],
        ),
      ),
    );
  }
}
