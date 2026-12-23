import 'dart:ui' show SemanticsActionEvent;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsBinding;
import 'package:flutter/services.dart';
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
    // Leitor de tela e teclado também são uso, mas não chegam como toque.
    SemanticsBinding.instance.addSemanticsActionListener(_usouLeitorDeTela);
    HardwareKeyboard.instance.addHandler(_usouTeclado);
  }

  void _tocou([_]) => ref.read(sessaoJogadorProvider.notifier).tocou();

  void _usouLeitorDeTela(SemanticsActionEvent _) => _tocou();

  bool _usouTeclado(KeyEvent _) {
    _tocou();
    return false;
  }

  @override
  void dispose() {
    SemanticsBinding.instance.removeSemanticsActionListener(_usouLeitorDeTela);
    HardwareKeyboard.instance.removeHandler(_usouTeclado);
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // O tema segue a faixa e as preferências do jogador ativo. As telas de entrada põem o seu.
    final prefs = ref.watch(preferenciasAtivasProvider);
    return MaterialApp.router(
      title: 'Ludomus',
      debugShowCheckedModeBanner: false,
      theme: LudomusTheme.para(ref.watch(faixaAtivaProvider), prefs: prefs),
      routerConfig: ref.watch(appRouterProvider),
      // As animações do app consultam MediaQuery.disableAnimations: vale o celular ou a preferência.
      builder: (context, filho) {
        final midia = MediaQuery.of(context);
        return MediaQuery(
          data: midia.copyWith(disableAnimations: midia.disableAnimations || prefs.menosMovimento),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _tocou,
            onPointerUp: _tocou,
            child: filho!,
          ),
        );
      },
    );
  }
}
