/// Configuração recebida na hora de rodar, nunca escrita no código:
///
/// flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///             --dart-define=SUPABASE_ANON_KEY=chave_publica
///
/// Só a chave pública (anon / publishable) entra aqui. A chave secreta
/// (service_role) nunca vai para o app.
abstract final class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get temSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
