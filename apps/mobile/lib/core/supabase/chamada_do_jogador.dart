import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../erros/falha.dart';
import '../sessao/sessao_jogador.dart';
import 'com_passe.dart';

/// Chama uma função do banco como o jogador que está no app e devolve o JSON dela.
typedef ChamarComoJogador = Future<Object?> Function(String funcao, [Map<String, dynamic> parametros]);

/// Todo erro vira uma [Falha] com a mensagem que o servidor escreveu para a pessoa.
final chamarComoJogadorProvider = Provider<ChamarComoJogador>(
  (ref) => (funcao, [parametros = const {}]) async {
    final passe = ref.read(sessaoJogadorProvider.notifier).passe;
    if (passe == null) throw const Falha.sessaoEncerrada();
    try {
      return await comPasse(passe, (cliente) => cliente.rpc<Object?>(funcao, params: parametros));
    } on PostgrestException catch (e) {
      throw falhaDoBanco(e);
    } catch (_) {
      throw const Falha.semInternet();
    }
  },
);

/// As funções do banco mandam a chave na mensagem e o texto para a pessoa no `hint`.
Falha falhaDoBanco(PostgrestException e) {
  // PGRST301 a 303: o passe venceu ou não vale mais. `nao_e_jogador`: a sessão foi encerrada no servidor.
  if ((e.code ?? '').startsWith('PGRST30') || e.message == 'nao_e_jogador') return const Falha.sessaoEncerrada();
  final texto = e.hint;
  if (e.code == 'P0001' && texto != null && texto.isNotEmpty) return Falha(e.message, texto);
  return const Falha.inesperada();
}
