import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';

/// O recado da missão que voltou para revisar, ou a Dica do Guardião de outro dia.
class NotaDaMissao extends StatelessWidget {
  const NotaDaMissao({super.key, required this.missao, required this.faixa});

  final Missao missao;
  final Faixa faixa;

  static bool tem(Missao m) => m.recado != null || m.dica != null;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final textos = TextosMeuDia(faixa);
    final recado = missao.recado;
    final cor = recado == null ? c.textoOuro : c.info;
    final estilo = Theme.of(
      context,
    ).textTheme.bodyMedium?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase).copyWith(color: cor);
    final negrito = estilo?.copyWith(fontWeight: FontWeight.w800);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space4),
        decoration: BoxDecoration(
          color: recado == null ? c.ouroMaisSuave : c.infoSuave,
          borderRadius: BorderRadius.circular(LmTokens.radiusLg),
          border: c.bordaDeContraste,
        ),
        child: recado == null
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: LmTokens.space2,
                children: [
                  LmIcone(LmIcones.dica, tamanho: 18, cor: cor),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: estilo,
                        children: [
                          TextSpan(text: '${textos.deQuemEhADica(missao.dica!)}: ', style: negrito),
                          TextSpan(text: missao.dica!.texto),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: LmTokens.space1,
                children: [
                  Text.rich(
                    TextSpan(
                      style: estilo,
                      children: [
                        TextSpan(text: '${textos.deQuemEhORecado(recado)}: ', style: negrito),
                        TextSpan(text: '“${recado.texto}”'),
                      ],
                    ),
                  ),
                  Text(textos.nadaFoiTirado, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cor)),
                ],
              ),
      ),
    );
  }
}
