import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/erros/falha.dart';
import '../../../core/sessao/aparelho.dart';
import '../data/entrada_repository_fake.dart';
import '../data/entrada_repository_supabase.dart';
import '../domain/casos_de_uso/casos_de_uso_entrada.dart';
import '../domain/entidades/jogador_do_aparelho.dart';
import '../domain/repositorios/entrada_repository.dart';

final entradaRepositoryProvider = Provider<EntradaRepository>(
  (ref) => Env.temSupabase ? const EntradaRepositorySupabase() : EntradaRepositoryFake(),
);

final conectarCelularProvider = Provider((ref) => ConectarCelular(ref.watch(entradaRepositoryProvider)));
final listarJogadoresProvider = Provider((ref) => ListarJogadores(ref.watch(entradaRepositoryProvider)));
final entrarNoJogoProvider = Provider((ref) => EntrarNoJogo(ref.watch(entradaRepositoryProvider)));

/// Jogadores da guilda deste celular. Com a guilda vazia, procura de novo sozinho:
/// o jogador aparece assim que o Guardião adiciona no painel.
final jogadoresProvider = FutureProvider.autoDispose<List<JogadorDoAparelho>>((ref) async {
  final aparelho = ref.watch(aparelhoProvider);
  if (aparelho == null) return const [];
  try {
    final jogadores = await ref.watch(listarJogadoresProvider).call(aparelho);
    if (jogadores.isEmpty && ref.mounted) {
      final espera = Timer(const Duration(seconds: 20), ref.invalidateSelf);
      ref.onDispose(espera.cancel);
    }
    return jogadores;
  } on Falha catch (f) {
    if (f.aparelhoInvalido && ref.mounted) await ref.read(aparelhoProvider.notifier).esquecer();
    rethrow;
  }
}, retry: (_, _) => null);
