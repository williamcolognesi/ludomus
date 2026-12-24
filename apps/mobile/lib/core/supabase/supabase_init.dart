import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// Liga o cliente do Supabase quando a URL e a chave pública foram passadas.
/// Sem elas, o app roda só com os dados de exemplo (repositórios fake).
Future<void> iniciarSupabase() async {
  if (!Env.temSupabase) return;
  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabasePublishableKey);
}

/// Atalho para a camada de dados. Só use depois de `iniciarSupabase`.
SupabaseClient get supabase => Supabase.instance.client;
