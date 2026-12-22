import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/sessao/sessao_jogador.dart';
import 'core/ui/theme/ludomus_theme.dart';

class LudomusApp extends ConsumerWidget {
  const LudomusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // O tema segue a faixa do jogador ativo: até 10 anos ou 11+.
    final faixa = ref.watch(faixaAtivaProvider);
    return MaterialApp.router(
      title: 'Ludomus',
      debugShowCheckedModeBanner: false,
      theme: LudomusTheme.para(faixa),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
