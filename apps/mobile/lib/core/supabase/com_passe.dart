import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../sessao/passe.dart';

/// Um cliente do Supabase só para esta chamada, com o passe do jogador no lugar da conta.
Future<T> comPasse<T>(
  Passe passe,
  Future<T> Function(SupabaseClient cliente) fazer, {
  Duration limite = const Duration(seconds: 15),
}) async {
  final cliente = SupabaseClient(
    Env.supabaseUrl,
    Env.supabasePublishableKey,
    accessToken: () async => passe.accessToken,
  );
  try {
    return await fazer(cliente).timeout(limite);
  } finally {
    await cliente.dispose();
  }
}
