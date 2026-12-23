import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// Moldura do destaque: a missão da vez ou o "tudo feito" do período.
class _Destaque extends StatelessWidget {
  const _Destaque({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LmCard(
    corDaBorda: context.cores.primaria,
    larguraDaBorda: 2,
    raio: LmTokens.radius3xl,
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
    child: child,
  );
}

/// A missão da vez no período escolhido, com "Começar" e "Já fiz".
class MissaoAtualCard extends StatelessWidget {
  const MissaoAtualCard({
    super.key,
    required this.missao,
    required this.faixa,
    required this.periodo,
    required this.aoComecar,
    required this.aoJaFiz,
    this.ajuda,
    this.ocupado = false,
  });

  final Missao missao;
  final Faixa faixa;
  final Periodo periodo;

  /// Pedido de ajuda aberto nesta missão. Não muda pontos.
  final PedidoDeAjuda? ajuda;
  final VoidCallback aoComecar;
  final VoidCallback aoJaFiz;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    final ajuda = this.ajuda;
    final recompensas = [
      if (faixa == Faixa.teen && missao.xp != null) LmEtiqueta(texto: '+${missao.xp} XP', tipo: LmEtiquetaTipo.info),
      Semantics(
        label: '${missao.moedas} moedas',
        excludeSemantics: true,
        child: LmEtiqueta(texto: '+${missao.moedas}', tipo: LmEtiquetaTipo.moeda, icone: const LmMoeda(tamanho: 13)),
      ),
    ];

    return _Destaque(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primariaSuave,
                  borderRadius: BorderRadius.circular(LmTokens.radiusCard),
                  border: c.bordaDeContraste,
                ),
                child: LmIcone(iconeDaMissao(missao.icone), tamanho: 38, cor: c.primariaEscura),
              ),
              const SizedBox(width: LmTokens.space6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ajuda != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: LmTokens.space1),
                        child: LmEtiqueta(
                          texto: 'Esperando ajuda · parou na etapa ${ajuda.etapa}',
                          tipo: LmEtiquetaTipo.espera,
                        ),
                      ),
                    Text(
                      'Agora · ${textos.periodo(periodo)}${missao.contaParaChefe ? ' · conta para o chefe' : ''}',
                      style: t.labelMedium?.copyWith(color: c.primariaEscura),
                    ),
                    Text(missao.titulo, style: t.titleMedium),
                    const SizedBox(height: LmTokens.spacePx2),
                    Text(textos.detalhes(missao), style: t.bodySmall),
                  ],
                ),
              ),
              if (!context.letraGrande) ...[
                const SizedBox(width: LmTokens.space4),
                Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: LmTokens.space1, children: recompensas),
              ],
            ],
          ),
          // Com letra grande, a recompensa desce para o título não ficar espremido.
          if (context.letraGrande) ...[
            const SizedBox(height: LmTokens.space4),
            Wrap(spacing: LmTokens.space3, runSpacing: LmTokens.space1, children: recompensas),
          ],
          const SizedBox(height: LmTokens.space5),
          if (missao.etapas == 0)
            FilledButton(
              onPressed: ocupado ? null : aoJaFiz,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
              child: Text(textos.terminar(missao.prova), textAlign: TextAlign.center),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: ocupado ? null : aoComecar,
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: LmTokens.space3,
                      children: [
                        const LmIcone(LmIcones.comecar, tamanho: 16),
                        Flexible(
                          child: Text(ajuda == null ? 'Começar' : textos.continuar, textAlign: TextAlign.center),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: LmTokens.space4),
                OutlinedButton(
                  onPressed: ocupado ? null : aoJaFiz,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7),
                    side: BorderSide(color: c.borda, width: c.larguraBorda),
                    textStyle: t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase),
                  ),
                  child: Text('Já fiz', semanticsLabel: 'Já fiz: ${missao.titulo}'),
                ),
              ],
            ),
          if (ajuda != null) ...[
            const SizedBox(height: LmTokens.space4),
            Text(
              textos.enquantoEspera,
              style: t.bodyMedium
                  ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                  .copyWith(color: c.textoSuave),
            ),
          ],
        ],
      ),
    );
  }
}

/// O período não tem mais nada para fazer.
class PeriodoSemMissaoCard extends StatelessWidget {
  const PeriodoSemMissaoCard({super.key, required this.texto, required this.feito});

  final String texto;

  /// Falso quando o período não tinha missões.
  final bool feito;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return _Destaque(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: feito ? c.acao : c.primariaSuave,
                shape: BoxShape.circle,
                border: c.bordaDeContraste,
              ),
              child: LmIcone(
                feito ? LmIcones.feito : LmIcones.descanso,
                tamanho: 20,
                cor: feito ? c.sobreAcao : c.primariaEscura,
              ),
            ),
            const SizedBox(width: LmTokens.space5),
            Expanded(
              child: Text(
                texto,
                style: Theme.of(context).textTheme.titleSmall
                    ?.apply(fontSizeFactor: LmTokens.fontSizeXl / LmTokens.fontSizeLg)
                    .copyWith(color: c.primariaEscura),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
