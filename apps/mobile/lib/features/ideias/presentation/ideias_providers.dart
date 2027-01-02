import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../data/ideias_repository_fake.dart';
import '../data/ideias_repository_supabase.dart';
import '../domain/casos_de_uso/casos_de_uso_ideias.dart';
import '../domain/entidades/ideias.dart';
import '../domain/repositorios/ideias_repository.dart';

/// O banco, ou as ideias de exemplo quando o app roda sem Supabase.
/// Para ver sem nenhuma ideia: `--dart-define=IDEIAS_DE_EXEMPLO=novo`.
final ideiasRepositoryProvider = Provider<IdeiasRepository>((ref) {
  if (Env.temSupabase) return IdeiasRepositorySupabase(ref.watch(chamarComoJogadorProvider));
  // Cada jogador de exemplo tem as suas.
  ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  return IdeiasRepositoryFake(
    faixa: ref.watch(faixaAtivaProvider),
    novo: const String.fromEnvironment('IDEIAS_DE_EXEMPLO') == 'novo',
  );
});

final carregarIdeiasProvider = Provider((ref) => CarregarIdeias(ref.watch(ideiasRepositoryProvider)));
final sugerirMissaoProvider = Provider((ref) => SugerirMissao(ref.watch(ideiasRepositoryProvider)));

/// Do jogador ativo. Sai da memória ao fechar a tela: a resposta do Guardião chega a qualquer hora.
class IdeiasNotifier extends AsyncNotifier<MinhasIdeias> {
  @override
  Future<MinhasIdeias> build() async {
    final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    if (id == null) throw const Falha.sessaoEncerrada();
    try {
      return await ref.watch(carregarIdeiasProvider).call();
    } on Falha catch (f) {
      if (f.acabouASessao && ref.mounted && _jogadorId == id) _sair();
      rethrow;
    }
  }

  void _sair() => unawaited(ref.read(sessaoJogadorProvider.notifier).sair());

  String? get _jogadorId => ref.read(sessaoJogadorProvider)?.id;

  Future<void> sugerir(NovaIdeia ideia) async {
    final id = _jogadorId;
    try {
      await ref.read(sugerirMissaoProvider).call(ideia);
      if (ref.mounted && _jogadorId == id) ref.invalidateSelf();
    } on Falha catch (f) {
      if (ref.mounted && _jogadorId == id) {
        if (f.acabouASessao) _sair();
        // Outro celular já mandou a terceira: a contagem da tela está velha.
        if (f.chave == 'muitas_ideias') ref.invalidateSelf();
      }
      rethrow;
    }
  }
}

final ideiasProvider = AsyncNotifierProvider.autoDispose<IdeiasNotifier, MinhasIdeias>(
  IdeiasNotifier.new,
  // A tela já tem "Tentar de novo".
  retry: (_, _) => null,
);
