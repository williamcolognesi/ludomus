import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/diario.dart';

class MissaoDoDiarioCard extends StatelessWidget {
  const MissaoDoDiarioCard({super.key, required this.missao, required this.situacao});

  final MissaoDoDiario missao;

  /// No jeito de falar da idade.
  final String situacao;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final feita = missao.feita;
    final corDaSituacao = switch (missao.situacao) {
      SituacaoNoDiario.feita => c.primariaEscura,
      SituacaoNoDiario.aguardando => c.textoOuro,
      SituacaoNoDiario.paraRevisar => c.info,
      SituacaoNoDiario.porFazer || SituacaoNoDiario.naoFeita => c.textoSuave,
    };
    // Cheio só quando não falta mais nada; feita e esperando fica com o contorno.
    final cheio = missao.situacao == SituacaoNoDiario.feita;
    final titulo = Text(missao.titulo, style: t.bodyMedium);
    final estado = Text(situacao, style: t.bodySmall?.copyWith(color: corDaSituacao));
    return MergeSemantics(
      child: LmCard(
        larguraDaBorda: 1,
        raio: LmTokens.radiusLg,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space2),
        child: Row(
          spacing: LmTokens.space5,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cheio ? c.primaria : c.superficie,
                shape: BoxShape.circle,
                border: Border.all(color: feita ? c.primaria : c.bordaForte, width: 2),
              ),
              child: feita ? LmIcone(LmIcones.feito, tamanho: 12, cor: cheio ? c.sobrePrimaria : c.primaria) : null,
            ),
            if (context.letraGrande)
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [titulo, estado]),
              )
            else ...[
              Expanded(child: titulo),
              estado,
            ],
          ],
        ),
      ),
    );
  }
}
