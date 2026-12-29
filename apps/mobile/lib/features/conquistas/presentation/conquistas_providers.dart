import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../data/conquistas_repository_fake.dart';
import '../data/conquistas_repository_supabase.dart';
import '../domain/casos_de_uso/carregar_conquistas.dart';
import '../domain/entidades/conquistas.dart';
import '../domain/repositorios/conquistas_repository.dart';

/// O banco, ou as conquistas de exemplo quando o app roda sem Supabase.
/// Para ver o jogador novo: `--dart-define=CONQUISTAS_DE_EXEMPLO=novo`.
final conquistasRepositoryProvider = Provider<ConquistasRepository>(
  (ref) => Env.temSupabase
      ? ConquistasRepositorySupabase(ref.watch(chamarComoJogadorProvider))
      : ConquistasRepositoryFake(
          faixa: ref.watch(faixaAtivaProvider),
          novo: const String.fromEnvironment('CONQUISTAS_DE_EXEMPLO') == 'novo',
        ),
);

final carregarConquistasProvider = Provider((ref) => CarregarConquistas(ref.watch(conquistasRepositoryProvider)));

/// Do jogador ativo. Sai da memória ao fechar a tela: tudo aqui muda com as missões.
final conquistasProvider = FutureProvider.autoDispose<Conquistas>((ref) async {
  final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  if (id == null) throw const Falha.sessaoEncerrada();
  try {
    return await ref.watch(carregarConquistasProvider).call();
  } on Falha catch (f) {
    if (f.acabouASessao && ref.mounted && ref.read(sessaoJogadorProvider)?.id == id) {
      unawaited(ref.read(sessaoJogadorProvider.notifier).sair());
    }
    rethrow;
  }
  // A tela já tem "Tentar de novo".
}, retry: (_, _) => null);
