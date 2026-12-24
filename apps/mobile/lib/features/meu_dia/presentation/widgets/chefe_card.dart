import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../textos_meu_dia.dart';

/// Chefe da semana: vida, derrotado ou semana de descanso.
class ChefeCard extends StatelessWidget {
  const ChefeCard({super.key, required this.chefe, required this.faixa});

  /// `null` = semana de descanso.
  final Chefe? chefe;
  final Faixa faixa;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final teen = faixa == Faixa.teen;
    final textos = TextosMeuDia(faixa);
    final chefe = this.chefe;

    final Widget conteudo;
    if (chefe == null) {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Semana de descanso', style: t.bodySmall),
          const SizedBox(height: LmTokens.spacePx1),
          Text('Sem chefe por enquanto', style: t.titleSmall),
          const SizedBox(height: LmTokens.spacePx2),
          Text(textos.descanso, style: t.bodySmall),
        ],
      );
    } else {
      conteudo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(textos.etiquetaDoChefe(chefe), style: t.bodySmall)),
              if (teen) ExcludeSemantics(child: Text('${chefe.vida}/${chefe.vidaTotal}', style: t.labelMedium)),
            ],
          ),
          const SizedBox(height: LmTokens.spacePx1),
          Text(textos.nomeDoChefe(chefe), style: t.titleSmall),
          const SizedBox(height: LmTokens.spacePx5),
          Semantics(
            label: 'Vida do chefe: ${chefe.vida} de ${chefe.vidaTotal}',
            excludeSemantics: true,
            child: LmBarraProgresso(valor: chefe.vida / chefe.vidaTotal, cor: c.chefe, corDoFundo: c.chefeSuave),
          ),
          if (chefe.missoesNovas > 0) ...[
            const SizedBox(height: LmTokens.space1),
            Text(textos.chefeMaisForte(chefe), style: t.labelMedium?.copyWith(color: c.textoChefe)),
          ],
          if (teen) ...[
            const SizedBox(height: LmTokens.space1),
            Text('Prêmio: baú com 5 estrelas', style: t.labelSmall?.copyWith(color: c.textoChefe)),
          ],
        ],
      );
    }

    return LmCard(
      larguraDaBorda: 1,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space5),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: chefe == null ? c.primariaSuave : c.chefeSuave,
              borderRadius: BorderRadius.circular(LmTokens.radiusLg),
              border: c.bordaDeContraste,
            ),
            child: chefe == null
                ? LmIcone(LmIcones.descanso, tamanho: 26, cor: c.primariaEscura)
                : SvgPicture.asset(
                    desenhoDoChefe(chefe, faixa),
                    width: 42,
                    height: 42,
                    semanticsLabel: '${chefe.nome}, ${chefe.humor.name}',
                  ),
          ),
          const SizedBox(width: LmTokens.space6),
          Expanded(child: conteudo),
        ],
      ),
    );
  }
}

/// No protótipo, só o Cogumelo muda de cara conforme a vida.
String desenhoDoChefe(Chefe chefe, Faixa faixa) => switch (chefe.nome) {
  'Monstro da Bagunça' => 'assets/ilustracoes/chefe_monstro.svg',
  'Sofá Gigante' => 'assets/ilustracoes/chefe_sofa.svg',
  'Nuvem da Distração' => 'assets/ilustracoes/chefe_nuvem.svg',
  _ => 'assets/ilustracoes/cogumelo_${faixa == Faixa.kid ? 'laranja' : 'verde'}_${chefe.humor.name}.svg',
};
