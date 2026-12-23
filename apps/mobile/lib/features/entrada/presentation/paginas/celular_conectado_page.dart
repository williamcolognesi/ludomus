import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/aparelho.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../entrada_providers.dart';
import '../widgets/pagina_de_entrada.dart';

/// "Pronto!": o celular foi ligado à guilda (US-E04).
class CelularConectadoPage extends ConsumerWidget {
  const CelularConectadoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guilda = comPalavraGuilda(ref.watch(aparelhoProvider)?.guildaNome ?? '');
    final jogadores = ref.watch(jogadoresProvider).value ?? const [];
    // O código liga o celular à guilda; com um jogador só, o celular é dele.
    final dono = jogadores.length == 1 ? 'de ${jogadores.first.nome}' : 'da $guilda';
    return PaginaDeEntrada(
      faixa: jogadores.length == 1 ? jogadores.first.faixa : Faixa.kid,
      filhos: [
        const SizedBox(height: LmTokens.space9),
        const Center(child: LmRostoHeroi(faixa: Faixa.kid, tamanho: 140)),
        const SizedBox(height: LmTokens.space8),
        Builder(
          builder: (context) => Semantics(
            header: true,
            child: Text(
              'Pronto! Este celular agora é $dono',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: LmTokens.space9),
        const _Item(
          Icons.password_rounded,
          'Para jogar, basta a senha de figuras ou o PIN. O jogador não precisa de e-mail.',
        ),
        const _Item(Icons.lock_outline_rounded, 'Nenhum e-mail ou senha de adulto fica salvo aqui.'),
        const _Item(Icons.phonelink_erase_rounded, 'Para desconectar este celular, o Guardião usa o painel web.'),
      ],
      rodape: [FilledButton(onPressed: () => context.go(Rotas.quemVaiJogar), child: const Text('Começar'))],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icone, this.texto);

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: LmTokens.space5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, color: context.cores.primariaEscura),
        const SizedBox(width: LmTokens.space6),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyLarge)),
      ],
    ),
  );
}
