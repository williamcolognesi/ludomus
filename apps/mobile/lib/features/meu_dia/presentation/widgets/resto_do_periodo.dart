import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// As outras missões do período e a agenda da escola, numa linha do tempo.
/// Até 10 anos, fica fechada até a criança tocar; 11+, sempre aberta.
class RestoDoPeriodo extends StatefulWidget {
  const RestoDoPeriodo({
    super.key,
    required this.missoes,
    required this.periodo,
    required this.faixa,
    this.agenda = const [],
  });

  final List<Missao> missoes;

  /// Não é de um período: aparece em todos, depois das missões.
  final List<ItemDaAgenda> agenda;
  final Periodo periodo;
  final Faixa faixa;

  @override
  State<RestoDoPeriodo> createState() => _RestoDoPeriodoState();
}

class _RestoDoPeriodoState extends State<RestoDoPeriodo> {
  bool _aberto = false;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final kid = widget.faixa == Faixa.kid;
    if (kid && !_aberto) {
      return Semantics(
        button: true,
        expanded: false,
        child: LmCard(
          tracejada: true,
          raio: LmTokens.radiusLg,
          larguraDaBorda: 1,
          corDaBorda: c.bordaForte,
          padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space2),
          aoTocar: () => setState(() => _aberto = true),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: LmTokens.a11yMinTouch - 2 * LmTokens.space2 - 2),
            child: Center(
              child: Text(
                '${TextosMeuDia(widget.faixa).restoDoPeriodo(widget.periodo)} (${widget.missoes.length + widget.agenda.length})',
                textAlign: TextAlign.center,
                style: t.labelLarge,
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        _LinhaDoTempo([
          for (final m in widget.missoes) _Item.missao(m),
          for (final a in widget.agenda) _Item.agenda(a),
        ]),
        if (kid)
          TextButton(
            onPressed: () => setState(() => _aberto = false),
            style: TextButton.styleFrom(
              minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch),
              foregroundColor: c.primariaEscura,
              textStyle: t.labelLarge?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase),
            ),
            child: const Text('Esconder'),
          ),
      ],
    );
  }
}

/// Só a agenda, sem linha do tempo: no dia livre e no dia só com missões sem pressa.
class AgendaDaEscola extends StatelessWidget {
  const AgendaDaEscola({super.key, required this.agenda});

  final List<ItemDaAgenda> agenda;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: 'Da escola',
    child: Column(spacing: LmTokens.space4, children: [for (final a in agenda) _Item.agenda(a, naLinha: false)]),
  );
}

class _LinhaDoTempo extends StatelessWidget {
  const _LinhaDoTempo(this.itens);

  final List<Widget> itens;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: 2,
        child: CustomPaint(painter: _LinhaTracejada(context.cores.borda)),
      ),
      Padding(
        padding: const EdgeInsets.only(left: LmTokens.spacePx16),
        child: Column(spacing: LmTokens.space3, children: itens),
      ),
    ],
  );
}

class _Item extends StatelessWidget {
  _Item.missao(Missao m)
    : titulo = m.titulo,
      icone = iconeDaMissao(m.icone),
      nota = switch (m.status) {
        StatusMissao.aFazer => m.ficouDeAntes ? 'quando puder' : 'depois',
        StatusMissao.devolvida => 'para revisar',
        StatusMissao.esperandoGuardiao => 'enviada',
        StatusMissao.feita => 'feita',
      },
      feita = !m.pendente,
      escola = false,
      naLinha = true;

  _Item.agenda(ItemDaAgenda a, {this.naLinha = true})
    : titulo = a.titulo,
      icone = LmIcones.escola,
      nota = TextosMeuDia.quando(a),
      feita = false,
      escola = true;

  final String titulo;
  final LmIcones icone;
  final String nota;
  final bool feita;
  final bool escola;

  /// Com o ponto da linha do tempo.
  final bool naLinha;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: naLinha
                ? const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space2)
                : const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space5),
            decoration: BoxDecoration(
              color: escola
                  ? c.ouroMaisSuave
                  : feita
                  ? c.primariaMaisSuave
                  : c.superficie,
              borderRadius: BorderRadius.circular(naLinha ? LmTokens.radiusLg : LmTokens.radiusXl),
              border: naLinha ? Border.all(color: c.borda, width: c.larguraBorda) : c.bordaDeContraste,
            ),
            child: Row(
              spacing: LmTokens.space5,
              children: [
                LmIcone(
                  icone,
                  tamanho: 20,
                  cor: escola
                      ? c.textoOuro
                      : feita
                      ? c.primariaEscura
                      : c.textoSuave,
                ),
                Expanded(child: Text(titulo, style: naLinha ? t.labelLarge : t.titleSmall)),
                Text(nota, style: naLinha ? t.bodySmall : t.bodySmall!.copyWith(color: c.textoOuro)),
              ],
            ),
          ),
          if (naLinha)
            Positioned(
              left: -21,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: escola
                        ? c.moeda
                        : feita
                        ? c.primaria
                        : c.bordaForte,
                    border: Border.all(color: c.superficie, width: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LinhaTracejada extends CustomPainter {
  const _LinhaTracejada(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()..color = cor;
    for (var y = 0.0; y < size.height; y += 10) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, (size.height - y).clamp(0, 6)), tinta);
    }
  }

  @override
  bool shouldRepaint(_LinhaTracejada antes) => antes.cor != cor;
}
