import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// A missão da vez no período escolhido, com "Começar" e "Já fiz".
class MissaoAtualCard extends StatelessWidget {
  const MissaoAtualCard({
    super.key,
    required this.missao,
    required this.faixa,
    required this.periodo,
    required this.aoComecar,
    required this.aoJaFiz,
    this.ocupado = false,
  });

  final Missao missao;
  final Faixa faixa;
  final Periodo periodo;
  final VoidCallback aoComecar;
  final VoidCallback aoJaFiz;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    final esperando = missao.status == StatusMissao.esperandoGuardiao;

    return LmCard(
      corDaBorda: c.primaria,
      larguraDaBorda: 2,
      padding: const EdgeInsets.all(LmTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: c.primariaMaisSuave,
                  borderRadius: BorderRadius.circular(LmTokens.radiusXl),
                ),
                child: Icon(iconeDaMissao(missao.icone), size: 30, color: c.primariaEscura),
              ),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Agora · ${textos.periodo(periodo)}',
                      style: t.labelMedium?.copyWith(color: c.primariaEscura),
                    ),
                    Text(missao.titulo, style: t.titleMedium),
                    Text(textos.detalhes(missao), style: t.bodySmall),
                    if (missao.contaParaChefe)
                      Padding(
                        padding: const EdgeInsets.only(top: LmTokens.space2),
                        child: Text('Conta para o chefe', style: t.labelMedium?.copyWith(color: c.textoOuro)),
                      ),
                  ],
                ),
              ),
              LmEtiqueta(
                texto: '+${missao.moedas}',
                tipo: LmEtiquetaTipo.moeda,
                icone: Icons.monetization_on_rounded,
              ),
            ],
          ),
          const SizedBox(height: LmTokens.space6),
          if (esperando)
            const Align(
              alignment: Alignment.centerLeft,
              child: LmEtiqueta(texto: 'Esperando o Guardião', tipo: LmEtiquetaTipo.espera),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: ocupado ? null : aoComecar,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Começar'),
                  ),
                ),
                const SizedBox(width: LmTokens.space4),
                OutlinedButton(
                  onPressed: ocupado ? null : aoJaFiz,
                  style: OutlinedButton.styleFrom(
                    textStyle: t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase),
                  ),
                  child: const Text('Já fiz'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
