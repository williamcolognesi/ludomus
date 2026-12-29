import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/loja_do_jogador.dart';
import '../textos_loja.dart';

/// "Minhas moedas ›"
class MinhasMoedasLink extends StatelessWidget {
  const MinhasMoedasLink({super.key, required this.aoTocar});

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: aoTocar,
    style: TextButton.styleFrom(
      minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
      foregroundColor: context.cores.primariaEscura,
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: LmTokens.weightBlack),
    ),
    child: const Text('Minhas moedas ›', semanticsLabel: 'Minhas moedas'),
  );
}

/// Os que esperam o Guardião e os resolvidos hoje.
class SeusPedidosCard extends StatelessWidget {
  const SeusPedidosCard({
    super.key,
    required this.pedidos,
    required this.textos,
    required this.aoCancelar,
    required this.aoVerMoedas,
  });

  final List<PedidoDaLoja> pedidos;
  final TextosLoja textos;
  final ValueChanged<PedidoDaLoja> aoCancelar;
  final VoidCallback aoVerMoedas;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return LmCard(
      larguraDaBorda: 1,
      raio: LmTokens.radiusCard,
      padding: const EdgeInsets.fromLTRB(LmTokens.space7, 0, LmTokens.space7, LmTokens.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: LmTokens.space6,
            children: [
              Semantics(
                header: true,
                child: Text('Seus pedidos', style: t.labelLarge?.copyWith(color: c.textoSuave)),
              ),
              MinhasMoedasLink(aoTocar: aoVerMoedas),
            ],
          ),
          for (final (i, p) in pedidos.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : LmTokens.space4),
              child: _pedido(context, p),
            ),
          if (pedidos.any((p) => p.status != StatusDoPedido.aguardando))
            Padding(
              padding: const EdgeInsets.only(top: LmTokens.space4),
              child: Text(TextosLoja.pedidosSaem, style: t.bodySmall),
            ),
        ],
      ),
    );
  }

  Widget _pedido(BuildContext context, PedidoDaLoja p) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final etiqueta = LmEtiqueta(
      texto: textos.status(p.status),
      tipo: switch (p.status) {
        StatusDoPedido.entregue => LmEtiquetaTipo.sucesso,
        StatusDoPedido.recusado => LmEtiquetaTipo.info,
        _ => LmEtiquetaTipo.espera,
      },
    );
    final titulo = Text(p.titulo, style: t.bodyMedium);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (context.letraGrande) ...[
          titulo,
          const SizedBox(height: LmTokens.space1),
          etiqueta,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: LmTokens.space4,
            children: [
              Expanded(child: titulo),
              etiqueta,
            ],
          ),
        if (p.recado case final recado?)
          Padding(
            padding: const EdgeInsets.only(top: LmTokens.spacePx2),
            child: Text(TextosLoja.recadoDaRecusa(recado), style: t.bodyMedium?.copyWith(color: c.textoSuave)),
          ),
        if (p.status == StatusDoPedido.aguardando)
          TextButton(
            onPressed: () => aoCancelar(p),
            style: TextButton.styleFrom(
              minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              foregroundColor: c.textoPerigo,
              textStyle: t.labelLarge?.copyWith(decoration: TextDecoration.underline),
            ),
            child: Text('Cancelar pedido', semanticsLabel: 'Cancelar o pedido ${p.titulo}'),
          ),
      ],
    );
  }
}
