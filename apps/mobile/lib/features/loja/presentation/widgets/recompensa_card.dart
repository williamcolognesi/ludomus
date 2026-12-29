import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/loja_do_jogador.dart';
import '../textos_loja.dart';
import 'figura_da_recompensa.dart';

/// Uma recompensa da Loja: preço, quanto falta e o botão de trocar.
class RecompensaCard extends StatelessWidget {
  const RecompensaCard({super.key, required this.recompensa, required this.moedas, required this.aoTrocar});

  final Recompensa recompensa;
  final int moedas;
  final VoidCallback aoTrocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final r = recompensa;
    final preco = t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase);
    final motivo = TextosLoja.motivo(r);
    final pode = r.situacao == SituacaoDaRecompensa.disponivel;

    final texto = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: LmTokens.space1,
      children: [
        Text(r.titulo, style: t.bodyLarge?.copyWith(height: 1.25)),
        Semantics(
          label: [TextosLoja.moedas(r.preco), ?motivo].join(', '),
          excludeSemantics: true,
          child: Row(
            spacing: LmTokens.space2,
            children: [
              const LmMoeda(tamanho: 14),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: '${r.preco}',
                    style: preco?.copyWith(color: c.textoOuro),
                    children: [
                      if (motivo != null)
                        TextSpan(
                          text: ' · $motivo',
                          style: TextStyle(color: c.textoSuave, fontWeight: LmTokens.weightBold),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (r.situacao == SituacaoDaRecompensa.semSaldo)
          Semantics(
            container: true,
            label: 'Moedas juntadas para ${r.titulo}',
            value: '$moedas de ${r.preco}',
            excludeSemantics: true,
            child: LmBarraProgresso(valor: moedas / r.preco, cor: c.moeda, altura: 5),
          ),
      ],
    );
    final botao = Semantics(
      container: true,
      button: true,
      enabled: pode,
      label: TextosLoja.rotulo(r),
      onTap: pode ? aoTrocar : null,
      excludeSemantics: true,
      child: FilledButton(
        onPressed: pode ? aoTrocar : null,
        // O que aparece tem 36 de altura; o toque em volta tem 48.
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space2),
          tapTargetSize: MaterialTapTargetSize.padded,
          textStyle: preco,
          disabledBackgroundColor: c.fundo,
          side: pode ? null : BorderSide(color: c.borda, width: c.larguraBorda),
        ),
        child: Text(TextosLoja.botao(r)),
      ),
    );

    return LmCard(
      larguraDaBorda: 1,
      raio: LmTokens.radiusCard,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space4),
      child: context.letraGrande
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: LmTokens.space3,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: LmTokens.space6,
                  children: [
                    FiguraDaRecompensa(categoria: r.categoria),
                    Expanded(child: texto),
                  ],
                ),
                botao,
              ],
            )
          : Row(
              spacing: LmTokens.space6,
              children: [
                FiguraDaRecompensa(categoria: r.categoria),
                Expanded(child: texto),
                botao,
              ],
            ),
    );
  }
}
