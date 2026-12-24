import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../supabase/funcoes.dart';
import 'passe.dart';
import 'preferencias.dart';

/// O lado do servidor da sessão do jogador.
abstract interface class SessaoRemota {
  /// Estende a sessão por mais 1 hora. Falha com `sessao_encerrada` se ela já acabou.
  Future<Passe> renovar({required String tokenDoAparelho, required Passe passe});

  Future<void> encerrar(Passe passe);

  /// Preferências salvas do jogador. Nulo quando não há nada novo a aplicar.
  Future<Preferencias?> preferencias(Passe passe);
}

class SessaoRemotaSupabase implements SessaoRemota {
  const SessaoRemotaSupabase();

  @override
  Future<Passe> renovar({required String tokenDoAparelho, required Passe passe}) async =>
      Passe.deJson(await chamarFuncao('renovar-jogador', {'token': tokenDoAparelho, 'sessao_id': passe.sessaoId}));

  @override
  Future<void> encerrar(Passe passe) => _comPasse(passe, (cliente) => cliente.rpc<void>('sair_jogador'));

  @override
  Future<Preferencias?> preferencias(Passe passe) async {
    final json = await _comPasse(passe, (cliente) => cliente.rpc<Object?>('minhas_preferencias'));
    return json == null ? null : Preferencias.deJson(json);
  }

  Future<T> _comPasse<T>(Passe passe, Future<T> Function(SupabaseClient cliente) fazer) async {
    final cliente = SupabaseClient(
      Env.supabaseUrl,
      Env.supabasePublishableKey,
      accessToken: () async => passe.accessToken,
    );
    try {
      return await fazer(cliente).timeout(const Duration(seconds: 15));
    } finally {
      await cliente.dispose();
    }
  }
}

/// Dados de exemplo: a sessão nunca acaba.
class SessaoRemotaFake implements SessaoRemota {
  const SessaoRemotaFake();

  @override
  Future<Passe> renovar({required String tokenDoAparelho, required Passe passe}) async => Passe(
    accessToken: passe.accessToken,
    sessaoId: passe.sessaoId,
    expiraEm: clock.now().toUtc().add(const Duration(hours: 1)),
  );

  @override
  Future<void> encerrar(Passe passe) async {}

  @override
  Future<Preferencias?> preferencias(Passe passe) async => null;
}

final sessaoRemotaProvider = Provider<SessaoRemota>(
  (ref) => Env.temSupabase ? const SessaoRemotaSupabase() : const SessaoRemotaFake(),
);
