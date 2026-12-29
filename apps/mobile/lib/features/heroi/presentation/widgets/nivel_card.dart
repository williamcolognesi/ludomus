import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/heroi_do_jogador.dart';
import '../textos_heroi.dart';

/// Nível, experiência e o que o próximo nível libera.
class NivelCard extends StatelessWidget {
  const NivelCard({super.key, required this.heroi, required this.textos});

  final HeroiDoJogador heroi;
  final TextosHeroi textos;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final classes = textos.classificacoes;
    final atual = classes.indexWhere((x) => x.$1 == heroi.titulo);
    final cartoes = [
      for (final (i, (nome, niveis)) in classes.indexed)
        _Classificacao(
          nome: nome,
          niveis: niveis,
          fase: i == atual
              ? _Fase.agora
              : i < atual
              ? _Fase.passou
              : _Fase.depois,
        ),
    ];
    return LmCard(
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.space7),
      larguraDaBorda: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: 'Nível ${heroi.nivel}, ${heroi.titulo}. ${heroi.xp} de ${heroi.xpDoProximo} XP',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: LmTokens.space4,
                  runSpacing: LmTokens.space2,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: LmTokens.space4,
                      children: [
                        Text('Nível ${heroi.nivel}', style: t.titleSmall),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: LmTokens.space4, vertical: LmTokens.spacePx2),
                          decoration: BoxDecoration(
                            color: c.acao,
                            borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                          ),
                          child: Text(heroi.titulo, style: t.labelMedium?.copyWith(color: c.sobreAcao)),
                        ),
                      ],
                    ),
                    Text('${heroi.xp}/${heroi.xpDoProximo} XP', style: t.bodySmall),
                  ],
                ),
                const SizedBox(height: LmTokens.space4),
                LmBarraProgresso(valor: heroi.xp / heroi.xpDoProximo, corDoFundo: c.primariaSuave, altura: 10),
              ],
            ),
          ),
          const SizedBox(height: LmTokens.space5),
          if (context.letraGrande)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: LmTokens.space3, children: cartoes)
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: LmTokens.space3,
                children: [for (final x in cartoes) Expanded(child: x)],
              ),
            ),
          const SizedBox(height: LmTokens.space4),
          Text(TextosHeroi.proximoNivel(heroi), style: t.bodySmall),
        ],
      ),
    );
  }
}

enum _Fase { passou, agora, depois }

class _Classificacao extends StatelessWidget {
  const _Classificacao({required this.nome, required this.niveis, required this.fase});

  final String nome;
  final String niveis;
  final _Fase fase;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final (fundo, frente) = switch (fase) {
      _Fase.passou => (c.primariaSuave, c.primariaEscura),
      _Fase.agora => (c.acao, c.sobreAcao),
      _Fase.depois => (c.superficie, c.textoSuave),
    };
    return Semantics(
      container: true,
      label: 'Classificação $nome, níveis $niveis${fase == _Fase.agora ? ', a sua agora' : ''}',
      excludeSemantics: true,
      child: LmCard(
        tracejada: fase == _Fase.depois,
        cor: fundo,
        corDaBorda: fase == _Fase.depois || (c.altoContraste && fase == _Fase.passou) ? c.borda : fundo,
        larguraDaBorda: 1,
        raio: LmTokens.radiusField,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx2, vertical: LmTokens.space1),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // "Aventureiro" cabe inteiro na coluna estreita.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(nome, style: t.labelMedium?.copyWith(color: frente)),
            ),
            Text('nív. $niveis', style: t.labelSmall?.copyWith(color: frente)),
          ],
        ),
      ),
    );
  }
}
