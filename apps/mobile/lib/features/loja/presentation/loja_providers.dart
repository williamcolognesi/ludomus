import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../data/loja_repository_fake.dart';
import '../data/loja_repository_supabase.dart';
import '../domain/casos_de_uso/casos_de_uso_loja.dart';
import '../domain/entidades/loja_do_jogador.dart';
import '../domain/entidades/semana_de_moedas.dart';
import '../domain/repositorios/loja_repository.dart';

/// O banco, ou a loja de exemplo quando o app roda sem Supabase.
/// Para ver outros estados: `--dart-define=LOJA_DE_EXEMPLO=novo` (sem moedas) ou `vazia` (sem recompensas).
final lojaRepositoryProvider = Provider<LojaRepository>((ref) {
  if (Env.temSupabase) return LojaRepositorySupabase(ref.watch(chamarComoJogadorProvider));
  // Cada jogador de exemplo tem a sua loja.
  ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  const exemplo = String.fromEnvironment('LOJA_DE_EXEMPLO');
  return LojaRepositoryFake(faixa: ref.watch(faixaAtivaProvider), novo: exemplo == 'novo', vazia: exemplo == 'vazia');
});

final carregarLojaProvider = Provider((ref) => CarregarLoja(ref.watch(lojaRepositoryProvider)));
final trocarRecompensaProvider = Provider((ref) => TrocarRecompensa(ref.watch(lojaRepositoryProvider)));
final cancelarPedidoProvider = Provider((ref) => CancelarPedido(ref.watch(lojaRepositoryProvider)));
final carregarSemanaDeMoedasProvider = Provider((ref) => CarregarSemanaDeMoedas(ref.watch(lojaRepositoryProvider)));

/// A loja do jogador ativo. Sai da memória ao fechar a tela: as moedas mudam no Meu dia.
class LojaNotifier extends AsyncNotifier<LojaDoJogador> {
  @override
  Future<LojaDoJogador> build() async {
    final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    if (id == null) throw const Falha.sessaoEncerrada();
    try {
      return await ref.watch(carregarLojaProvider).call();
    } on Falha catch (f) {
      if (f.acabouASessao && ref.mounted && _jogadorId == id) _sair();
      rethrow;
    }
  }

  void _sair() => unawaited(ref.read(sessaoJogadorProvider.notifier).sair());

  String? get _jogadorId => ref.read(sessaoJogadorProvider)?.id;

  /// Verdadeiro quando deu certo e a tela ainda é deste jogador.
  Future<bool> trocar(Recompensa r) => _acao(() => ref.read(trocarRecompensaProvider).call(r));

  Future<bool> cancelar(PedidoDaLoja p) => _acao(() => ref.read(cancelarPedidoProvider).call(p));

  Future<bool> _acao(Future<LojaDoJogador> Function() fazer) async {
    final id = _jogadorId;
    if (id == null) return false;
    try {
      final nova = await fazer();
      if (!ref.mounted || _jogadorId != id) return false;
      state = AsyncData(nova);
      return true;
    } on Falha catch (f) {
      if (ref.mounted && _jogadorId == id) {
        // O Guardião mudou algo, ou a resposta se perdeu no caminho: a loja da tela pode estar velha.
        f.acabouASessao ? _sair() : ref.invalidateSelf();
      }
      rethrow;
    }
  }
}

final lojaProvider = AsyncNotifierProvider.autoDispose<LojaNotifier, LojaDoJogador>(
  LojaNotifier.new,
  // A tela já tem "Tentar de novo".
  retry: (_, _) => null,
);

/// Uma semana de Minhas moedas: 0 é esta, até 3 atrás.
final semanaDeMoedasProvider = FutureProvider.autoDispose.family<SemanaDeMoedas, int>((ref, semanasAtras) async {
  final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  if (id == null) throw const Falha.sessaoEncerrada();
  try {
    return await ref.watch(carregarSemanaDeMoedasProvider).call(semanasAtras);
  } on Falha catch (f) {
    if (f.acabouASessao && ref.mounted && ref.read(sessaoJogadorProvider)?.id == id) {
      unawaited(ref.read(sessaoJogadorProvider.notifier).sair());
    }
    rethrow;
  }
}, retry: (_, _) => null);
