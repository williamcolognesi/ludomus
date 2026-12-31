import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/ideias.dart';
import '../textos_ideias.dart';

class IdeiaCard extends StatelessWidget {
  const IdeiaCard({
    super.key,
    required this.ideia,
    required this.textos,
    required this.agora,
    required this.aoVerNoMeuDia,
  });

  final Ideia ideia;
  final TextosIdeias textos;
  final DateTime agora;
  final VoidCallback aoVerNoMeuDia;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final apoio = t.bodyMedium?.copyWith(color: c.textoSuave);
    final missao = ideia.missao;
    final nome = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: LmTokens.spacePx2,
      children: [
        Text(ideia.titulo, style: t.titleSmall),
        Text(
          '${textos.habilidade(ideia.habilidade)} · ${TextosIdeias.enviada(ideia.enviadaEm, agora)}',
          style: t.bodySmall,
        ),
      ],
    );
    return LmCard(
      larguraDaBorda: 1,
      raio: LmTokens.radiusCard,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: context.letraGrande
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: LmTokens.space4,
                    children: [nome, _status(context)],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: LmTokens.space5,
                    children: [
                      Expanded(child: nome),
                      _status(context),
                    ],
                  ),
          ),
          if (ideia.status == StatusDaIdeia.esperando) ...[
            const SizedBox(height: LmTokens.space4),
            Text(textos.esperando, style: apoio),
          ],
          if (ideia.status == StatusDaIdeia.virouMissao) ...[
            const SizedBox(height: LmTokens.space5),
            MergeSemantics(
              child: Wrap(
                spacing: LmTokens.space4,
                runSpacing: LmTokens.space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(TextosIdeias.missao(ideia, agora), style: apoio),
                  if (missao != null) _premio(context, missao),
                ],
              ),
            ),
          ],
          if (ideia.recado case final recado?) ...[const SizedBox(height: LmTokens.space5), _recado(context, recado)],
          if (missao?.situacao == SituacaoDaMissao.noMeuDia) ...[
            const SizedBox(height: LmTokens.space4),
            OutlinedButton(
              onPressed: aoVerNoMeuDia,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, LmTokens.a11yMinTouch),
                padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6),
                foregroundColor: c.primariaEscura,
                side: BorderSide(color: c.primaria, width: c.larguraBorda),
              ),
              child: const Text('Ver no Meu dia ›', semanticsLabel: 'Ver no Meu dia'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final c = context.cores;
    final kid = textos.faixa == Faixa.kid;
    final (fundo, frente, icone) = switch (ideia.status) {
      StatusDaIdeia.esperando => (c.altoContraste ? c.superficie : c.faixaAbas, c.textoSuave, LmIcones.esperando),
      StatusDaIdeia.virouMissao => (kid ? c.sucessoSuave : c.primariaSuave, c.primariaEscura, LmIcones.feito),
      StatusDaIdeia.paraDepois when kid && context.temaClaro => (
        LmTokens.teenPrimarySofter,
        LmTokens.teenPrimaryDark,
        LmIcones.paraDepois,
      ),
      StatusDaIdeia.paraDepois when kid => (c.infoSuave, c.info, LmIcones.paraDepois),
      StatusDaIdeia.paraDepois => (context.laranja.$1, context.laranja.$2, LmIcones.paraDepois),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space2),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(LmTokens.radiusPill),
        border: c.bordaDeContraste,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: LmTokens.space2,
        children: [
          LmIcone(icone, tamanho: 14, cor: frente),
          Flexible(
            child: Text(
              TextosIdeias.status(ideia.status),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: frente, fontWeight: LmTokens.weightBlack),
            ),
          ),
        ],
      ),
    );
  }

  Widget _premio(BuildContext context, MissaoDaIdeia m) {
    final estilo = Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: LmTokens.weightBlack);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: LmTokens.space4,
      children: [
        Text('+${m.xp} XP', style: estilo),
        // Missão que não vale moedas não mostra zero.
        if (m.moedas > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: LmTokens.space1,
            children: [
              const LmMoeda(tamanho: 15),
              Text('${m.moedas}', semanticsLabel: m.moedas == 1 ? '1 moeda' : '${m.moedas} moedas', style: estilo),
            ],
          ),
      ],
    );
  }

  Widget _recado(BuildContext context, String recado) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
      decoration: BoxDecoration(
        color: c.fundo,
        borderRadius: BorderRadius.circular(LmTokens.radiusLg),
        border: c.bordaDeContraste,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: LmTokens.space4,
        children: [
          LmIcone(LmIcones.recado, tamanho: 16, cor: c.textoSuave),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (ideia.de case final de?)
                    TextSpan(
                      text: '$de: ',
                      style: const TextStyle(fontWeight: LmTokens.weightBlack),
                    ),
                  TextSpan(text: recado),
                ],
              ),
              style: t.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
