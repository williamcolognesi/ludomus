import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../textos_meu_dia.dart';
import 'estrela_do_dia.dart';

/// Saudação, herói de corpo inteiro com balão de fala e a estrela do dia.
/// Até 10 anos, o nível só aparece ao tocar no herói; 11+, fica sempre à vista.
class HeroiCard extends StatefulWidget {
  const HeroiCard({super.key, required this.dia});

  final Dia dia;

  @override
  State<HeroiCard> createState() => _HeroiCardState();
}

class _HeroiCardState extends State<HeroiCard> {
  bool _mostraNivel = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final dia = widget.dia;
    final textos = TextosMeuDia(dia.faixa);
    final kid = dia.faixa == Faixa.kid;
    final nivel = dia.nivel;
    final livre = dia.missoes.isEmpty;
    final semPressa = dia.soFicouDeAntes && !dia.estrela.ganhou;
    final balao = livre
        ? textos.balaoDiaLivre
        : semPressa
        ? textos.balaoSemPressa(dia.missoes.length)
        : textos.balao(dia.estrela);
    return LmCard(
      cor: c.primariaSuave,
      corDaBorda: c.altoContraste ? null : Colors.transparent,
      raio: LmTokens.radiusSheet,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.space7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(header: true, child: Text(textos.saudacao(dia.jogadorNome), style: t.titleLarge)),
                    if (!kid && nivel != null)
                      Text(
                        '${nivel.titulo} · Nível ${nivel.numero}',
                        style: t.labelLarge
                            ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                            .copyWith(color: c.primariaEscura),
                      ),
                  ],
                ),
              ),
              if (!kid && nivel != null) ExcludeSemantics(child: _SeloDeNivel(nivel.numero)),
            ],
          ),
          const SizedBox(height: LmTokens.spacePx2),
          Row(
            children: [
              _Heroi(
                faixa: dia.faixa,
                festa: dia.estrela.ganhou && !livre,
                aoTocar: kid && nivel != null ? () => setState(() => _mostraNivel = !_mostraNivel) : null,
              ),
              const SizedBox(width: LmTokens.space3),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
                    decoration: BoxDecoration(
                      color: c.superficie,
                      // O canto pequeno aponta para o herói.
                      borderRadius: const BorderRadius.all(
                        Radius.circular(LmTokens.radiusCard),
                      ).copyWith(bottomLeft: const Radius.circular(LmTokens.space3)),
                      border: c.bordaDeContraste,
                    ),
                    child: Text(balao, style: t.bodyMedium),
                  ),
                ),
              ),
            ],
          ),
          if (_mostraNivel && nivel != null) _NivelDoFaisca(nivel),
          if (!kid && nivel != null) _Experiencia(nivel),
          const SizedBox(height: LmTokens.space5),
          if (livre || semPressa)
            Text(
              livre ? 'Sem missões hoje, sem estrela para correr atrás.' : textos.semPressa(dia.missoes.length),
              style: t.labelLarge
                  ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                  .copyWith(color: c.primariaEscura),
            )
          else
            EstrelaDoDiaBarra(estrela: dia.estrela, faixa: dia.faixa),
        ],
      ),
    );
  }
}

/// O herói em pé, com a sombra no chão. Comemora quando a estrela do dia é ganha.
class _Heroi extends StatelessWidget {
  const _Heroi({required this.faixa, required this.festa, this.aoTocar});

  static const _tamanho = 112.0;

  final Faixa faixa;
  final bool festa;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final kid = faixa == Faixa.kid;
    final desenho = Stack(
      children: [
        Positioned(
          left: 4,
          bottom: 2,
          child: Container(
            width: 104,
            height: 16,
            decoration: BoxDecoration(
              color: context.cores.sombraHeroi,
              borderRadius: const BorderRadius.all(Radius.elliptical(52, 8)),
            ),
          ),
        ),
        _Balanco(
          child: SvgPicture.asset(
            'assets/ilustracoes/${kid ? 'faisca' : 'brasa'}_${festa ? 'festa' : 'corpo'}.svg',
            width: _tamanho,
            height: _tamanho,
            excludeFromSemantics: true,
          ),
        ),
      ],
    );
    return Semantics(
      image: true,
      button: aoTocar != null,
      label: kid
          ? 'Faísca, o dragãozinho${aoTocar == null ? '' : '. Toque para ver o seu nível'}'
          : 'Brasa, o dragão de moletom e tênis neon',
      onTap: aoTocar,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: aoTocar,
        child: SizedBox.square(dimension: _tamanho, child: desenho),
      ),
    );
  }
}

/// Balanço suave ao abrir a tela. Para sozinho em menos de 5 segundos (WCAG 2.2.2)
/// e não acontece com movimento reduzido.
class _Balanco extends StatefulWidget {
  const _Balanco({required this.child});

  final Widget child;

  @override
  State<_Balanco> createState() => _BalancoState();
}

class _BalancoState extends State<_Balanco> with SingleTickerProviderStateMixin {
  late final _volta = AnimationController(
    vsync: this,
    duration: LmTokens.motionBob,
  );
  bool _comecou = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _volta.value = 0;
    } else if (!_comecou) {
      _comecou = true;
      _volta.repeat(count: LmTokens.motionBobRepeat);
    }
  }

  @override
  void dispose() {
    _volta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _volta,
    child: widget.child,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, -2 * math.sin(math.pi * _volta.value)), child: child),
  );
}

class _SeloDeNivel extends StatelessWidget {
  const _SeloDeNivel(this.numero);

  final int numero;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space1),
    decoration: BoxDecoration(
      color: LmTokens.teenMint,
      borderRadius: BorderRadius.circular(LmTokens.radiusPill),
      border: context.cores.bordaDeContraste,
    ),
    // Texto escuro em todos os temas: o fundo menta não muda.
    child: Text('Nv. $numero', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: LmTokens.teenText)),
  );
}

/// 11+: a barra de experiência fica sempre à vista.
class _Experiencia extends StatelessWidget {
  const _Experiencia(this.nivel);

  final NivelDoHeroi nivel;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final estilo = Theme.of(context).textTheme.bodySmall;
    return Semantics(
      label: 'Experiência: ${nivel.xp} de ${nivel.xpDoProximo} XP até o nível ${nivel.numero + 1}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: LmTokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text('Experiência', style: estilo),
                Text('${nivel.xp}/${nivel.xpDoProximo} XP', style: estilo),
              ],
            ),
            const SizedBox(height: LmTokens.space2),
            LmBarraProgresso(valor: nivel.xp / nivel.xpDoProximo, corDoFundo: c.superficie),
          ],
        ),
      ),
    );
  }
}

/// Até 10 anos: aparece ao tocar no Faísca.
class _NivelDoFaisca extends StatelessWidget {
  const _NivelDoFaisca(this.nivel);

  final NivelDoHeroi nivel;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(top: LmTokens.space4),
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
      decoration: BoxDecoration(
        color: c.superficie,
        borderRadius: BorderRadius.circular(LmTokens.radiusXl),
        border: c.bordaDeContraste,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('${nivel.titulo} · Nível ${nivel.numero}', style: t.labelLarge),
              Text('${nivel.xp}/${nivel.xpDoProximo} XP', style: t.labelMedium?.copyWith(color: c.textoSuave)),
            ],
          ),
          const SizedBox(height: LmTokens.space3),
          ExcludeSemantics(
            child: LmBarraProgresso(valor: nivel.xp / nivel.xpDoProximo, corDoFundo: c.primariaSuave),
          ),
          const SizedBox(height: LmTokens.space2),
          Text(
            'Faltam ${nivel.xpDoProximo - nivel.xp} XP para o nível ${nivel.numero + 1}. Toque no Faísca para fechar.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}
