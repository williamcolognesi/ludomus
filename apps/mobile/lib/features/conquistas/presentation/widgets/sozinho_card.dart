import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/conquistas.dart';
import '../textos_conquistas.dart';

/// "Já sei fazer sozinho": as missões que viraram autonomia e a que está mais perto.
class SozinhoCard extends StatelessWidget {
  const SozinhoCard({
    super.key,
    required this.missoes,
    required this.quaseLa,
    required this.textos,
    required this.agora,
  });

  final List<MissaoSozinho> missoes;
  final QuaseLa? quaseLa;
  final TextosConquistas textos;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final apoio = t.bodyMedium?.copyWith(color: c.primariaEscura);
    return LmCard(
      cor: c.primariaSuave,
      larguraDaBorda: 0,
      corDaBorda: c.altoContraste ? c.borda : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Já sei fazer sozinho', style: t.titleMedium)),
          const SizedBox(height: LmTokens.spacePx2),
          Text(TextosConquistas.seiFazer, style: apoio),
          if (missoes.isNotEmpty) ...[
            const SizedBox(height: LmTokens.space4),
            LmGrade(
              colunas: context.letraGrande ? 1 : 2,
              espaco: LmTokens.space4,
              children: [for (final m in missoes) _missao(context, m)],
            ),
          ],
          if (quaseLa case final q?) ...[
            const SizedBox(height: LmTokens.space4),
            Text(textos.quaseLa(q), style: t.bodySmall?.copyWith(color: c.primariaEscura)),
          ],
        ],
      ),
    );
  }

  Widget _missao(BuildContext context, MissaoSozinho m) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(LmTokens.space5),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(LmTokens.radiusXl),
          border: c.bordaDeContraste,
        ),
        child: Row(
          spacing: LmTokens.space4,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.acao, shape: BoxShape.circle),
              child: LmIcone(LmIcones.feito, tamanho: 18, cor: c.sobreAcao),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.titulo, style: t.labelLarge),
                  Text(TextosConquistas.desde(m, agora), style: t.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
