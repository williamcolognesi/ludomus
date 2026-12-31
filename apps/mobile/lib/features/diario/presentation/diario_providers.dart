import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/sessao_jogador.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../data/diario_repository_fake.dart';
import '../data/diario_repository_supabase.dart';
import '../domain/casos_de_uso/carregar_diario.dart';
import '../domain/entidades/diario.dart';
import '../domain/repositorios/diario_repository.dart';

/// O banco, ou o diário de exemplo quando o app roda sem Supabase.
final diarioRepositoryProvider = Provider<DiarioRepository>(
  (ref) => Env.temSupabase
      ? DiarioRepositorySupabase(ref.watch(chamarComoJogadorProvider))
      : DiarioRepositoryFake(faixa: ref.watch(faixaAtivaProvider)),
);

final carregarDiarioProvider = Provider((ref) => CarregarDiario(ref.watch(diarioRepositoryProvider)));

/// Um mês do jogador ativo; nulo é o atual. Sai da memória ao fechar a tela: o dia de hoje muda com as missões.
final diarioProvider = FutureProvider.autoDispose.family<Diario, DateTime?>((ref, mes) async {
  final id = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
  if (id == null) throw const Falha.sessaoEncerrada();
  try {
    return await ref.watch(carregarDiarioProvider).call(mes);
  } on Falha catch (f) {
    if (f.acabouASessao && ref.mounted && ref.read(sessaoJogadorProvider)?.id == id) {
      unawaited(ref.read(sessaoJogadorProvider.notifier).sair());
    }
    rethrow;
  }
  // A tela já tem "Tentar de novo".
}, retry: (_, _) => null);
