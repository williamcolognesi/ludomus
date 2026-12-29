import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/heroi/visual_do_heroi.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../data/heroi_repository_fake.dart';
import '../data/heroi_repository_supabase.dart';
import '../domain/casos_de_uso/casos_de_uso_heroi.dart';
import '../domain/entidades/heroi_do_jogador.dart';
import '../domain/repositorios/heroi_repository.dart';

/// O banco, ou o herói de exemplo quando o app roda sem Supabase.
/// Para ver o jogador novo: `--dart-define=HEROI_DE_EXEMPLO=novo`.
final heroiRepositoryProvider = Provider<HeroiRepository>((ref) {
  if (Env.temSupabase) return HeroiRepositorySupabase(ref.watch(chamarComoJogadorProvider));
  // Cada jogador de exemplo tem o seu herói.
  ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  return HeroiRepositoryFake(
    faixa: ref.watch(faixaAtivaProvider),
    novo: const String.fromEnvironment('HEROI_DE_EXEMPLO') == 'novo',
  );
});

final carregarHeroiProvider = Provider((ref) => CarregarHeroi(ref.watch(heroiRepositoryProvider)));
final tocarNoItemProvider = Provider((ref) => TocarNoItem(ref.watch(heroiRepositoryProvider)));
final trocarVisualProvider = Provider((ref) => TrocarVisual(ref.watch(heroiRepositoryProvider)));

/// O herói do jogador ativo. Sai da memória ao fechar a tela: as estrelas mudam no Meu dia.
class HeroiNotifier extends AsyncNotifier<HeroiDoJogador> {
  @override
  Future<HeroiDoJogador> build() async {
    final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    if (id == null) throw const Falha.sessaoEncerrada();
    try {
      return await ref.watch(carregarHeroiProvider).call();
    } on Falha catch (f) {
      if (f.acabouASessao && ref.mounted && _jogadorId == id) _sair();
      rethrow;
    }
  }

  void _sair() => unawaited(ref.read(sessaoJogadorProvider.notifier).sair());

  String? get _jogadorId => ref.read(sessaoJogadorProvider)?.id;

  /// Devolve o herói como ficou, ou nulo se a tela já não é deste jogador.
  Future<HeroiDoJogador?> tocar(ItemDoHeroi item) => _acao((h) => ref.read(tocarNoItemProvider).call(h, item));

  Future<HeroiDoJogador?> trocarVisual(VisualDoHeroi visual) =>
      _acao((h) => ref.read(trocarVisualProvider).call(h, visual));

  /// O que estava na tela ficou velho (em outro celular, por exemplo): vale buscar de novo.
  static const _mudouNoServidor = {'item_bloqueado', 'item_nao_encontrado'};

  Future<HeroiDoJogador?> _acao(Future<HeroiDoJogador> Function(HeroiDoJogador heroi) fazer) async {
    final id = _jogadorId;
    final atual = state.value;
    if (id == null || atual == null) return null;
    try {
      final novo = await fazer(atual);
      if (!ref.mounted || _jogadorId != id) return null;
      state = AsyncData(novo);
      return novo;
    } on Falha catch (f) {
      if (ref.mounted && _jogadorId == id) {
        if (f.acabouASessao) _sair();
        if (_mudouNoServidor.contains(f.chave)) ref.invalidateSelf();
      }
      rethrow;
    }
  }
}

final heroiProvider = AsyncNotifierProvider.autoDispose<HeroiNotifier, HeroiDoJogador>(
  HeroiNotifier.new,
  // A tela já tem "Tentar de novo".
  retry: (_, _) => null,
);
