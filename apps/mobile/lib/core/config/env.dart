/// Configuração recebida na hora de rodar, nunca escrita no código:
///
/// flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///             --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
///
/// Só a chave publishable (pública) entra aqui. A chave secreta
/// (service_role) nunca vai para o app.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get temSupabase => supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
