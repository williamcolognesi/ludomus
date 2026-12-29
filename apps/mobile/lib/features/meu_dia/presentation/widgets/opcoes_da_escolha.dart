import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// Eu escolho: a pergunta e as 3 opções, dentro do card da missão.
class OpcoesDaEscolha extends StatelessWidget {
  const OpcoesDaEscolha({
    super.key,
    required this.missao,
    required this.faixa,
    required this.aoEscolher,
    this.ocupado = false,
  });

  final Missao missao;
  final Faixa faixa;

  /// Recebe o número da opção, de 1 a 3.
  final ValueChanged<int> aoEscolher;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final opcoes = [
      for (final (i, opcao) in missao.opcoes.indexed)
        _Opcao(
          numero: i + 1,
          opcao: opcao,
          escolhida: missao.escolha == i + 1,
          aoTocar: ocupado ? null : () => aoEscolher(i + 1),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            TextosMeuDia(faixa).qualVoceEscolhe,
            style: t.titleMedium?.apply(fontSizeFactor: LmTokens.fontSizeXlPlus / LmTokens.fontSize2xl),
          ),
        ),
        const SizedBox(height: LmTokens.space5),
        // Com letra grande, uma embaixo da outra: em 3 colunas as palavras quebrariam no meio.
        if (context.letraGrande)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: LmTokens.space3, children: opcoes)
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: LmTokens.space3,
              children: [for (final o in opcoes) Expanded(child: o)],
            ),
          ),
      ],
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({required this.numero, required this.opcao, required this.escolhida, required this.aoTocar});

  final int numero;
  final OpcaoDeMissao opcao;

  /// A opção de agora, quando o jogador tocou em "Escolher outra".
  final bool escolhida;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      button: true,
      enabled: aoTocar != null,
      selected: escolhida,
      label: 'Opção $numero: ${opcao.titulo}',
      onTap: aoTocar,
      excludeSemantics: true,
      child: LmCard(
        cor: c.primariaMaisSuave,
        corDaBorda: escolhida ? c.primariaEscura : null,
        larguraDaBorda: escolhida ? 2 : 1,
        raio: LmTokens.radiusXl,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space2, vertical: LmTokens.space4),
        aoTocar: aoTocar,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: context.letraGrande ? LmTokens.a11yMinTouch : 74),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: LmTokens.space3,
            children: [
              LmIcone(iconeDaMissao(opcao.icone), tamanho: 28, cor: c.primariaEscura),
              Text(
                opcao.titulo,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
