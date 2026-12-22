import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../erros/falha.dart';
import 'supabase_init.dart';

/// Chama uma Edge Function e devolve o JSON. Todo erro vira uma [Falha] com a
/// mensagem que o servidor escreveu para a pessoa.
Future<Map<String, dynamic>> chamarFuncao(String nome, Map<String, dynamic> corpo) async {
  try {
    final resposta = await supabase.functions.invoke(nome, body: corpo).timeout(const Duration(seconds: 15));
    return resposta.data as Map<String, dynamic>;
  } on FunctionException catch (e) {
    throw falhaDaResposta(e.details);
  } catch (_) {
    // Sem rede, tempo esgotado ou resposta que não é da nossa função.
    throw const Falha.semInternet();
  }
}

/// Lê `{ "erro": "...", "mensagem": "..." }`.
Falha falhaDaResposta(Object? detalhes) => switch (detalhes) {
  {'erro': final String chave, 'mensagem': final String mensagem} => Falha(chave, mensagem),
  _ => const Falha.inesperada(),
};
