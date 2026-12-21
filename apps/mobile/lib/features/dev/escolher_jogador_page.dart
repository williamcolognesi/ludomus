import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/sessao/faixa.dart';
import '../../core/sessao/sessao_jogador.dart';
import '../../core/ui/components/componentes.dart';

/// TELA PROVISÓRIA, só para desenvolvimento: escolhe a Lia ou o Theo dos dados
/// de exemplo. Some quando "Quem vai jogar?" (US-E02) e o login do jogador
/// (US-B07) estiverem prontos.
class EscolherJogadorPage extends ConsumerWidget {
  const EscolherJogadorPage({super.key});

  static const _jogadores = [
    JogadorAtivo(id: 'lia', nome: 'Lia', faixa: Faixa.kid),
    JogadorAtivo(id: 'theo', nome: 'Theo', faixa: Faixa.teen),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(LmTokens.space9),
          children: [
            Text('Quem vai jogar?', style: t.headlineSmall),
            const SizedBox(height: LmTokens.space2),
            Text('Tela provisória com os dados de exemplo da Guilda Souza.', style: t.bodySmall),
            const SizedBox(height: LmTokens.space9),
            for (final j in _jogadores) ...[
              LmCard(
                aoTocar: () {
                  ref.read(sessaoJogadorProvider.notifier).entrar(j);
                  context.go(Rotas.meuDia);
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: j.faixa == Faixa.kid ? LmCores.kid.primariaSuave : LmCores.teen.primariaSuave,
                      child: Text(j.nome[0]),
                    ),
                    const SizedBox(width: LmTokens.space6),
                    Expanded(child: Text(j.nome, style: t.titleMedium)),
                    Text(j.faixa == Faixa.kid ? 'até 10 anos' : '11 anos ou mais', style: t.bodySmall),
                  ],
                ),
              ),
              const SizedBox(height: LmTokens.space6),
            ],
          ],
        ),
      ),
    );
  }
}
