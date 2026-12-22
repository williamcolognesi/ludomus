import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';

/// Primeira tela: o castelo, Jogar e Sou o Guardião (US-E02).
class CasteloPage extends StatelessWidget {
  const CasteloPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: LudomusTheme.para(Faixa.teen),
      child: Builder(
        builder: (context) {
          final t = Theme.of(context).textTheme;
          return Scaffold(
            backgroundColor: LmTokens.statusInfoSoft,
            body: Stack(
              children: [
                const Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: 0.42,
                    widthFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: LmTokens.kidPrimarySoft,
                        borderRadius: BorderRadius.vertical(top: Radius.elliptical(400, 90)),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: CustomScrollView(
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.all(LmTokens.space9),
                          child: Column(
                            children: [
                              const SizedBox(height: LmTokens.space8),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Ludomus',
                                  style: t.headlineSmall?.copyWith(fontSize: 34, fontWeight: LmTokens.weightBlack),
                                ),
                              ),
                              Text(
                                'Jogue junto, cresça do seu jeito',
                                textAlign: TextAlign.center,
                                style: t.titleSmall,
                              ),
                              const Spacer(),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: LmTokens.space9),
                                child: SvgPicture.asset(
                                  'assets/ilustracoes/castelo.svg',
                                  height: 340,
                                  semanticsLabel: 'Castelo com o dragão Brasa sentado no alto da torre do meio',
                                ),
                              ),
                              const Spacer(),
                              ConstrainedBox(
                                constraints: const BoxConstraints(minWidth: 260, minHeight: 64),
                                child: FilledButton.icon(
                                  onPressed: () => context.go(Rotas.quemVaiJogar),
                                  icon: const Icon(Icons.play_arrow_rounded, size: 30),
                                  label: const Text(
                                    'Jogar',
                                    style: TextStyle(fontSize: LmTokens.fontSize4xl, fontWeight: LmTokens.weightBlack),
                                  ),
                                ),
                              ),
                              const SizedBox(height: LmTokens.space6),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: context.cores.texto,
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: () => context.go(Rotas.areaGuardiao),
                                child: Text(
                                  'Sou o Guardião',
                                  style: t.titleSmall?.copyWith(decoration: TextDecoration.underline),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
