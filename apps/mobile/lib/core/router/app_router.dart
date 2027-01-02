import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/conquistas/presentation/paginas/conquistas_page.dart';
import '../../features/diario/presentation/paginas/diario_page.dart';
import '../../features/entrada/presentation/paginas/area_guardiao_page.dart';
import '../../features/entrada/presentation/paginas/castelo_page.dart';
import '../../features/entrada/presentation/paginas/celular_conectado_page.dart';
import '../../features/entrada/presentation/paginas/quem_vai_jogar_page.dart';
import '../../features/entrada/presentation/paginas/segredo_page.dart';
import '../../features/heroi/presentation/paginas/heroi_page.dart';
import '../../features/ideias/presentation/paginas/ideias_page.dart';
import '../../features/ideias/presentation/paginas/sugerir_quadro.dart';
import '../../features/loja/presentation/paginas/loja_page.dart';
import '../../features/loja/presentation/paginas/minhas_moedas_page.dart';
import '../../features/meu_dia/presentation/paginas/meu_dia_page.dart';
import '../../features/meu_dia/presentation/paginas/ordem_page.dart';
import '../sessao/sessao_jogador.dart';
import 'quadro_de_baixo.dart';
import 'rotas.dart';

export 'rotas.dart';

/// Rotas do app. Sem jogador, o jogo volta para "Quem vai jogar?";
/// com jogador, as telas de entrada levam ao Meu dia.
final appRouterProvider = Provider<GoRouter>((ref) {
  final mudou = ValueNotifier(0);
  ref.listen(sessaoJogadorProvider, (_, _) => mudou.value++);

  final router = GoRouter(
    initialLocation: Rotas.inicio,
    refreshListenable: mudou,
    redirect: (context, state) {
      final temJogador = ref.read(sessaoJogadorProvider) != null;
      final noJogo = const [
        Rotas.meuDia,
        Rotas.heroi,
        Rotas.loja,
        Rotas.conquistas,
      ].any(state.matchedLocation.startsWith);
      if (!temJogador && noJogo) return Rotas.quemVaiJogar;
      if (temJogador && !noJogo) return Rotas.meuDia;
      return null;
    },
    routes: [
      GoRoute(
        path: Rotas.inicio,
        builder: (context, state) => const CasteloPage(),
        routes: [
          GoRoute(
            path: 'jogar',
            builder: (context, state) => const QuemVaiJogarPage(),
            routes: [
              GoRoute(
                path: 'entrar/:id',
                builder: (context, state) => SegredoPage(jogadorId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(path: 'guardiao', builder: (context, state) => const AreaGuardiaoPage()),
          GoRoute(path: 'conectado', builder: (context, state) => const CelularConectadoPage()),
        ],
      ),
      GoRoute(
        path: Rotas.meuDia,
        // Trocar de aba não desliza a tela.
        pageBuilder: (context, state) => const NoTransitionPage(child: MeuDiaPage()),
        routes: [
          GoRoute(
            path: 'ordem/:periodo',
            builder: (context, state) => OrdemPage(periodo: state.pathParameters['periodo']!),
          ),
          GoRoute(path: 'diario', builder: (context, state) => const DiarioPage()),
          // O mesmo quadro, por cima do Meu dia ou de Minhas ideias.
          GoRoute(
            path: 'sugerir',
            pageBuilder: (context, state) => QuadroDeBaixo(key: state.pageKey, child: const SugerirQuadro()),
          ),
          GoRoute(
            path: 'ideias',
            builder: (context, state) => const IdeiasPage(),
            routes: [
              GoRoute(
                path: 'sugerir',
                pageBuilder: (context, state) => QuadroDeBaixo(key: state.pageKey, child: const SugerirQuadro()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Rotas.heroi,
        pageBuilder: (context, state) => const NoTransitionPage(child: HeroiPage()),
      ),
      GoRoute(
        path: Rotas.conquistas,
        pageBuilder: (context, state) => const NoTransitionPage(child: ConquistasPage()),
      ),
      GoRoute(
        path: Rotas.loja,
        pageBuilder: (context, state) => const NoTransitionPage(child: LojaPage()),
        routes: [GoRoute(path: 'moedas', builder: (context, state) => const MinhasMoedasPage())],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    mudou.dispose();
  });
  return router;
});
