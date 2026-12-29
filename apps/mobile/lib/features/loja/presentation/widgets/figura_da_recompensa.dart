import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/loja_do_jogador.dart';

/// O ícone da categoria num quadrado colorido, igual em todos os temas.
class FiguraDaRecompensa extends StatelessWidget {
  const FiguraDaRecompensa({super.key, required this.categoria, this.grande = false});

  final CategoriaDaRecompensa categoria;

  /// Na janela de confirmação.
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final (icone, fundo, frente) = switch (categoria) {
      CategoriaDaRecompensa.tela => (LmIcones.recompensaTela, LmTokens.teenPrimarySoft, LmTokens.teenPrimaryDark),
      CategoriaDaRecompensa.diversao => (
        LmIcones.recompensaDiversao,
        LmTokens.teenPrimarySoft,
        LmTokens.teenPrimaryDark,
      ),
      CategoriaDaRecompensa.comida => (LmIcones.recompensaComida, LmTokens.statusOrangeSoft, LmTokens.statusOrangeText),
      CategoriaDaRecompensa.amigos => (LmIcones.recompensaAmigos, LmTokens.statusInfoSoftAlt, LmTokens.statusInfoText),
      CategoriaDaRecompensa.passeio => (LmIcones.recompensaPasseio, LmTokens.kidPrimarySoft, LmTokens.kidPrimaryDark),
    };
    return QuadroDoIcone(icone: icone, fundo: fundo, frente: frente, grande: grande);
  }
}

class QuadroDoIcone extends StatelessWidget {
  const QuadroDoIcone({super.key, required this.icone, required this.fundo, required this.frente, this.grande = false});

  final LmIcones icone;
  final Color fundo;
  final Color frente;
  final bool grande;

  @override
  Widget build(BuildContext context) => Container(
    width: grande ? 64 : 44,
    height: grande ? 64 : 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(grande ? LmTokens.radius2xl : LmTokens.radiusLg),
      border: context.cores.bordaDeContraste,
    ),
    child: LmIcone(icone, tamanho: grande ? 30 : 22, cor: frente),
  );
}
