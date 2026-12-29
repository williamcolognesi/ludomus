import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/heroi/visual_do_heroi.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/heroi_do_jogador.dart';
import '../textos_heroi.dart';

/// Um acessório: figura, nome e o botão que troca estrelas, coloca ou tira.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.visual,
    required this.faixa,
    required this.estrelas,
    required this.aoTocar,
  });

  final ItemDoHeroi item;
  final VisualDoHeroi visual;
  final Faixa faixa;
  final int estrelas;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final usando = item.temNoHeroi;
    final bloqueado = item.estado == EstadoDoItem.bloqueado;
    return LmCard(
      larguraDaBorda: 1,
      corDaBorda: usando ? c.primaria : c.borda,
      raio: LmTokens.radiusCard,
      padding: const EdgeInsets.fromLTRB(LmTokens.space3, LmTokens.space5, LmTokens.space3, LmTokens.space2),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            children: [
              Center(
                // Só a figura fica apagada: o nome e o nível continuam fáceis de ler.
                child: Opacity(
                  opacity: bloqueado ? 0.55 : 1,
                  child: FiguraDoItem(codigo: item.codigo, visual: visual, faixa: faixa),
                ),
              ),
              const SizedBox(height: LmTokens.space3),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 32),
                  alignment: Alignment.center,
                  child: ExcludeSemantics(
                    child: Text(item.nome, style: t.labelLarge, textAlign: TextAlign.center),
                  ),
                ),
              ),
              _Botao(item: item, rotulo: TextosHeroi.rotulo(item, estrelas), aoTocar: bloqueado ? null : aoTocar),
            ],
          ),
          if (item.raro)
            Positioned(
              top: -LmTokens.space2,
              right: 0,
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: LmTokens.space3, vertical: LmTokens.spacePx1),
                  decoration: BoxDecoration(
                    color: c.ouroSuave,
                    borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                    border: c.bordaDeContraste,
                  ),
                  child: Text('Raro', style: t.labelSmall?.copyWith(color: c.textoOuro)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A figura do item num círculo.
class FiguraDoItem extends StatelessWidget {
  const FiguraDoItem({super.key, required this.codigo, required this.visual, required this.faixa, this.tamanho = 48});

  final String codigo;
  final VisualDoHeroi visual;

  /// A cor do círculo segue a idade.
  final Faixa faixa;
  final double tamanho;

  @override
  Widget build(BuildContext context) => Container(
    width: tamanho,
    height: tamanho,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      // Claro em todos os temas: as figuras têm traço escuro.
      color: (faixa == Faixa.kid ? LmCores.kid : LmCores.teen).primariaMaisSuave,
      shape: BoxShape.circle,
    ),
    child: SvgPicture.asset(
      'assets/heroi/${visual.name}/figura_$codigo.svg',
      width: tamanho * 0.58,
      height: tamanho * 0.58,
      excludeFromSemantics: true,
      // Item novo no servidor que esta versão ainda não tem.
      errorBuilder: (_, _, _) => LmEstrela(tamanho: tamanho * 0.58),
    ),
  );
}

class _Botao extends StatelessWidget {
  const _Botao({required this.item, required this.rotulo, required this.aoTocar});

  final ItemDoHeroi item;
  final String rotulo;

  /// Nulo quando o item ainda não liberou.
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final (fundo, frente, borda) = switch (item.estado) {
      EstadoDoItem.usando => (c.acao, c.sobreAcao, c.acao),
      EstadoDoItem.guardado => (c.superficie, c.texto, c.bordaForte),
      EstadoDoItem.bloqueado => (c.fundo, c.textoSuave, c.borda),
      _ => (c.ouroMaisSuave, c.texto, c.altoContraste ? c.borda : c.moeda),
    };
    final texto = TextosHeroi.botao(item);
    final estilo = Theme.of(
      context,
    ).textTheme.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase).copyWith(color: frente);
    // A estrela e o preço nunca se separam; com letra grande, descem juntos.
    final conteudo = Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: LmTokens.space1,
      children: [
        if (texto.isNotEmpty) Text(texto, textAlign: TextAlign.center, style: estilo),
        if (TextosHeroi.mostraPreco(item))
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: LmTokens.spacePx2,
            children: [
              const LmEstrela(tamanho: 14),
              Text('${item.preco}', style: estilo),
            ],
          ),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      enabled: aoTocar != null,
      label: rotulo,
      onTap: aoTocar,
      excludeSemantics: true,
      // 44 de toque; o que aparece tem 32, como no protótipo.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: Container(
          constraints: const BoxConstraints(minHeight: LmTokens.a11yMinTouch),
          alignment: Alignment.center,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: LmTokens.space2, vertical: LmTokens.spacePx2),
            decoration: BoxDecoration(
              color: fundo,
              borderRadius: BorderRadius.circular(LmTokens.radiusPill),
              border: Border.all(color: borda, width: c.larguraBorda),
            ),
            child: Center(
              heightFactor: 1,
              child: context.letraGrande ? conteudo : FittedBox(fit: BoxFit.scaleDown, child: conteudo),
            ),
          ),
        ),
      ),
    );
  }
}
