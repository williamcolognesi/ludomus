import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../sessao/faixa.dart';
import '../theme/lm_cores.dart';

/// Rosto do herói num círculo: Faísca (até 10 anos) ou Brasa (11+).
class LmRostoHeroi extends StatelessWidget {
  const LmRostoHeroi({super.key, required this.faixa, this.tamanho = 96, this.rotulo});

  final Faixa faixa;
  final double tamanho;

  /// Texto do leitor de tela, quando for diferente da descrição do herói.
  final String? rotulo;

  @override
  Widget build(BuildContext context) {
    final kid = faixa == Faixa.kid;
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      // Fundo claro em todos os temas: o contorno do herói é escuro.
      decoration: BoxDecoration(
        color: kid ? LmCores.kid.primariaSuave : LmCores.teen.primariaSuave,
        shape: BoxShape.circle,
      ),
      child: SvgPicture.asset(
        'assets/ilustracoes/${kid ? 'faisca' : 'brasa'}_rosto.svg',
        width: tamanho * 0.85,
        height: tamanho * 0.85,
        semanticsLabel: rotulo ?? (kid ? 'Faísca, o dragão verde' : 'Brasa, o dragão roxo'),
      ),
    );
  }
}
