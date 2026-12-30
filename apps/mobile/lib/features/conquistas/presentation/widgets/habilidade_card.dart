import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/conquistas.dart';

/// Nome, nível e barra de XP. Sem título.
class HabilidadeCard extends StatelessWidget {
  const HabilidadeCard({super.key, required this.habilidade, required this.faixa});

  final Habilidade habilidade;
  final Faixa faixa;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final h = habilidade;
    final (icone, fundoClaro, frenteClara, barra) = switch (h.codigo) {
      CodigoDaHabilidade.estudos => (
        LmIcones.habilidadeEstudos,
        LmTokens.teenPrimarySoft,
        LmTokens.teenPrimaryDark,
        LmTokens.teenAccent,
      ),
      CodigoDaHabilidade.organizacao => (
        LmIcones.habilidadeOrganizacao,
        LmTokens.kidPrimarySoft,
        LmTokens.kidPrimaryDark,
        LmTokens.kidPrimary,
      ),
      // No 11+ é o Vigor.
      CodigoDaHabilidade.cuidado when faixa == Faixa.teen => (
        LmIcones.habilidadeVigor,
        LmTokens.statusOrangeSoft,
        LmTokens.statusOrangeText,
        LmTokens.achievementOrange,
      ),
      CodigoDaHabilidade.cuidado => (
        LmIcones.habilidadeCuidado,
        LmTokens.statusDangerSoft,
        LmTokens.achievementPinkText,
        LmTokens.achievementPink,
      ),
    };
    final (fundo, frente) = !context.temaEscuro
        ? (fundoClaro, frenteClara)
        : switch (icone) {
            LmIcones.habilidadeOrganizacao => (c.sucessoSuave, c.textoSucesso),
            LmIcones.habilidadeVigor => (LmTokens.darkKidBossSoft, LmTokens.darkKidOrangeText),
            LmIcones.habilidadeCuidado => (c.perigoSuave, LmTokens.darkKidPinkText),
            _ => (LmTokens.darkKidPurpleSoft, LmTokens.darkTeenAccentText),
          };
    return Semantics(
      container: true,
      label: '${h.nome}, nível ${h.nivel}. ${h.xp} de ${h.xpDoProximo} XP para o próximo nível',
      excludeSemantics: true,
      child: LmCard(
        larguraDaBorda: 1,
        raio: LmTokens.radiusCard,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
        child: Row(
          spacing: LmTokens.space6,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fundo,
                borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                border: c.bordaDeContraste,
              ),
              child: LmIcone(icone, tamanho: 22, cor: frente),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: LmTokens.spacePx5,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: LmTokens.space4,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: h.nome,
                          children: [
                            TextSpan(
                              text: ' · nível ${h.nivel}',
                              style: t.labelLarge?.copyWith(color: c.altoContraste ? c.textoSuave : frente),
                            ),
                          ],
                        ),
                        style: t.titleSmall,
                      ),
                      Text('${h.xp}/${h.xpDoProximo} XP', style: t.bodySmall),
                    ],
                  ),
                  LmBarraProgresso(valor: h.xp / h.xpDoProximo, cor: barra, altura: 7),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
