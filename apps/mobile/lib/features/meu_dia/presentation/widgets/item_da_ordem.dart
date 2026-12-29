import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/missao.dart';
import 'icone_missao.dart';

/// Uma missão da lista "Em que ordem você quer fazer?", com as setas de subir e descer.
class ItemDaOrdem extends StatelessWidget {
  const ItemDaOrdem({
    super.key,
    required this.missao,
    required this.numero,
    required this.aoSubir,
    required this.aoDescer,
  });

  final Missao missao;

  /// Começa em 1. A primeira vira a missão em destaque.
  final int numero;

  /// Nulo na primeira.
  final VoidCallback? aoSubir;

  /// Nulo na última.
  final VoidCallback? aoDescer;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final primeira = numero == 1;
    final titulo = t.titleMedium
        ?.apply(fontSizeFactor: LmTokens.fontSizeXlPlus / LmTokens.fontSize2xl)
        .copyWith(fontWeight: LmTokens.weightBlack);
    final setas = [
      _Seta(icone: LmIcones.subir, rotulo: 'Subir ${missao.titulo}', aoTocar: aoSubir),
      _Seta(icone: LmIcones.descer, rotulo: 'Descer ${missao.titulo}', aoTocar: aoDescer),
    ];
    final nome = Semantics(
      label: '$numero. ${missao.titulo}',
      excludeSemantics: true,
      child: Row(
        spacing: LmTokens.space6,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            alignment: Alignment.center,
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: primeira ? c.acao : c.faixaAbas,
              shape: BoxShape.circle,
              border: primeira ? null : c.bordaDeContraste,
            ),
            child: Text(
              '$numero',
              // O número não cresce: ele está inteiro no rótulo e na ordem da lista.
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: LmTokens.fontSizeXlPlus,
                height: 1.1,
                fontWeight: LmTokens.weightBlack,
                color: primeira ? c.sobreAcao : c.texto,
              ),
            ),
          ),
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primariaSuave,
              borderRadius: BorderRadius.circular(LmTokens.radiusXl),
              border: c.bordaDeContraste,
            ),
            child: LmIcone(iconeDaMissao(missao.icone), tamanho: 30, cor: c.primariaEscura),
          ),
          Expanded(child: Text(missao.titulo, style: titulo)),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(LmTokens.space7, LmTokens.space6, LmTokens.space6, LmTokens.space6),
      decoration: BoxDecoration(
        color: c.superficie,
        borderRadius: BorderRadius.circular(LmTokens.radius3xl),
        border: Border.all(color: primeira ? c.primaria : c.borda, width: 2),
      ),
      // Com letra grande, as setas descem para o título não ficar espremido.
      child: context.letraGrande
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: LmTokens.space4,
              children: [
                nome,
                Row(mainAxisSize: MainAxisSize.min, spacing: LmTokens.space4, children: setas),
              ],
            )
          : Row(
              spacing: LmTokens.space6,
              children: [
                Expanded(child: nome),
                Column(spacing: LmTokens.space2, children: setas),
              ],
            ),
    );
  }
}

class _Seta extends StatelessWidget {
  const _Seta({required this.icone, required this.rotulo, required this.aoTocar});

  final LmIcones icone;
  final String rotulo;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final ligada = aoTocar != null;
    return IconButton(
      tooltip: rotulo,
      onPressed: aoTocar,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: LmTokens.a11yMinTouch, height: LmTokens.a11yMinTouch),
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: c.superficie,
        disabledBackgroundColor: c.faixaAbas,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(LmTokens.radiusField)),
        // No alto contraste, a seta desligada fica sem contorno.
        side: !ligada && c.altoContraste ? BorderSide.none : BorderSide(color: c.borda, width: c.larguraBorda),
      ),
      icon: LmIcone(icone, tamanho: 18, cor: ligada ? c.texto : c.bordaForte),
    );
  }
}
