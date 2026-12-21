import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dev/escolher_jogador_page.dart';
import '../../features/meu_dia/presentation/paginas/meu_dia_page.dart';
import '../sessao/sessao_jogador.dart';

abstract final class Rotas {
  static const inicio = '/';
  static const meuDia = '/meu-dia';
}

/// Rotas do app. Sem jogador na sessão, tudo volta para o início.
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Rotas.inicio,
    redirect: (context, state) {
      final semJogador = ref.read(sessaoJogadorProvider) == null;
      if (semJogador && state.matchedLocation != Rotas.inicio) return Rotas.inicio;
      return null;
    },
    routes: [
      // TODO(US-E02): trocar pela tela "Quem vai jogar?" do Dev 3.
      GoRoute(path: Rotas.inicio, builder: (context, state) => const EscolherJogadorPage()),
      GoRoute(path: Rotas.meuDia, builder: (context, state) => const MeuDiaPage()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
