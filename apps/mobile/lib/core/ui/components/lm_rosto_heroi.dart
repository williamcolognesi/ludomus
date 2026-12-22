import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../sessao/faixa.dart';
import '../theme/lm_cores.dart';

/// Rosto do herói num círculo: Faísca (até 10 anos) ou Brasa (11+).
class LmRostoHeroi extends StatelessWidget {
  const LmRostoHeroi({super.key, required this.faixa, this.tamanho = 96});

  final Faixa faixa;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final kid = faixa == Faixa.kid;
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kid ? LmCores.kid.primariaSuave : LmCores.teen.primariaSuave,
        shape: BoxShape.circle,
      ),
      child: SvgPicture.asset(
        'assets/ilustracoes/${kid ? 'faisca' : 'brasa'}_rosto.svg',
        width: tamanho * 0.85,
        height: tamanho * 0.85,
        semanticsLabel: kid ? 'Faísca, o dragão verde' : 'Brasa, o dragão roxo',
      ),
    );
  }
}
