import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../ui/components/componentes.dart';
import 'barra_do_jogo.dart';
import 'rotas.dart';

/// Moldura das abas do jogador: carregando, "Tentar de novo", a barra de baixo e o voltar do celular.
class TelaDeAba<T> extends StatelessWidget {
  const TelaDeAba({
    super.key,
    required this.aba,
    required this.valor,
    required this.conteudo,
    required this.tituloDoErro,
    required this.aoTentar,
  });

  final AbaDoJogo aba;
  final AsyncValue<T> valor;
  final Widget Function(T dados) conteudo;
  final String tituloDoErro;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    // Voltar do celular leva ao Meu dia, não para fora do app.
    onPopInvokedWithResult: (saiu, _) {
      if (!saiu) context.go(Rotas.meuDia);
    },
    child: Scaffold(
      body: SafeArea(
        child: valor.when(
          // Se atualizar falhar, o que já estava continua na tela.
          skipError: true,
          data: conteudo,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(LmTokens.space9),
              child: EstadoEspecialCard(
                icone: const Icon(Icons.wifi_off_rounded),
                titulo: tituloDoErro,
                texto: 'Confira a internet e tente de novo.',
                acao: 'Tentar de novo',
                aoAgir: aoTentar,
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BarraDoJogo(atual: aba),
    ),
  );
}
