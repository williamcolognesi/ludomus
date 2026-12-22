import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/sessao/sessao_jogador.dart';
import 'core/ui/theme/ludomus_theme.dart';

class LudomusApp extends ConsumerStatefulWidget {
  const LudomusApp({super.key});

  @override
  ConsumerState<LudomusApp> createState() => _LudomusAppState();
}

class _LudomusAppState extends ConsumerState<LudomusApp> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(
      onPause: () => ref.read(sessaoJogadorProvider.notifier).pausar(),
      onResume: () => ref.read(sessaoJogadorProvider.notifier).voltar(),
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
