import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'faixa.dart';

/// Jogador que está usando o app agora.
class JogadorAtivo {
  const JogadorAtivo({required this.id, required this.nome, required this.faixa});

  final String id;
  final String nome;
  final Faixa faixa;
}

/// Sessão do jogador. Por enquanto é só memória; quando a US-B07 (login do
/// jogador) existir, `entrar` passa a receber a sessão devolvida pela Edge Function.
class SessaoJogadorNotifier extends Notifier<JogadorAtivo?> {
  @override
  JogadorAtivo? build() => null;

  void entrar(JogadorAtivo jogador) => state = jogador;

  void sair() => state = null;
}

final sessaoJogadorProvider =
    NotifierProvider<SessaoJogadorNotifier, JogadorAtivo?>(SessaoJogadorNotifier.new);

/// Faixa do jogador ativo. Sem jogador, o app usa o tema de até 10 anos.
final faixaAtivaProvider = Provider<Faixa>(
  (ref) => ref.watch(sessaoJogadorProvider)?.faixa ?? Faixa.kid,
);
