import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/aparelho.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/jogador_do_aparelho.dart';
import '../entrada_providers.dart';
import '../widgets/pagina_de_entrada.dart';

/// "Quem vai jogar?" (US-E02): uma tela com os estados celular sem guilda,
/// guilda sem jogadores, um jogador (centralizado) e vários (2 colunas).
class QuemVaiJogarPage extends ConsumerWidget {
  const QuemVaiJogarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aparelho = ref.watch(aparelhoProvider);
    if (aparelho == null) return const _CelularSemGuilda();

    final jogadores = ref.watch(jogadoresProvider);
    return PaginaDeEntrada(
      voltarPara: Rotas.inicio,
      rotuloVoltar: 'Voltar para o início',
      filhos: [
        const SizedBox(height: LmTokens.space8),
        const _Titulo('Quem vai jogar?'),
        ...jogadores.when(
          skipLoadingOnRefresh: true,
          data: (lista) => lista.isEmpty ? const [_SemJogadores()] : [_Lista(lista)],
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(LmTokens.spacePx48),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            _NaoAbriu(
              mensagem: e is Falha ? e.mensagem : const Falha.inesperada().mensagem,
              aoTentar: () => ref.invalidate(jogadoresProvider),
            ),
          ],
        ),
      ],
      rodape: [_Rodape(aparelho, jogadores.value ?? const [])],
    );
  }
}

/// Trecho em destaque no meio de um texto.
const _forte = TextStyle(fontWeight: LmTokens.weightBlack);

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto, {this.centro = false});

  final String texto;
  final bool centro;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      texto,
      textAlign: centro ? TextAlign.center : TextAlign.start,
      style: centro
          ? Theme.of(context).textTheme.headlineMedium
          : Theme.of(context).textTheme.headlineLarge?.copyWith(height: 1.35),
    ),
  );
}

class _Lista extends StatelessWidget {
  const _Lista(this.jogadores);

  final List<JogadorDoAparelho> jogadores;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LmTokens.space2),
        Text(
          'Toque no seu nome.',
          style: t.bodyLarge?.copyWith(fontWeight: LmTokens.weightRegular, color: context.cores.textoSuave),
        ),
        const SizedBox(height: LmTokens.spacePx22),
        // Um jogador só fica no centro, no mesmo tamanho; dois ou mais, em 2 colunas.
        for (var i = 0; i < jogadores.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: LmTokens.space6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (jogadores.length == 1) const Spacer(),
                Expanded(flex: 2, child: _CartaoDoJogador(jogadores[i])),
                if (jogadores.length == 1)
                  const Spacer()
                else ...[
                  const SizedBox(width: LmTokens.space6),
                  Expanded(
                    flex: 2,
                    child: i + 1 < jogadores.length ? _CartaoDoJogador(jogadores[i + 1]) : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: LmTokens.space2),
        Text(
          'Falta alguém? Um Guardião adiciona pelo painel web.',
          textAlign: TextAlign.center,
          style: t.bodyMedium?.copyWith(color: context.cores.textoSuave),
        ),
        // 26 no protótipo.
        const SizedBox(height: LmTokens.space9 + LmTokens.spacePx2),
        LmCard(
          raio: LmTokens.radiusCard,
          padding: const EdgeInsets.symmetric(vertical: LmTokens.space7, horizontal: LmTokens.spacePx16),
          child: Text.rich(
            TextSpan(
              children: jogadores.length == 1
                  ? [
                      TextSpan(text: '${jogadores.first.nome} entra com ${_artigo(jogadores.first.modo)} '),
                      TextSpan(text: _segredo(jogadores.first.modo), style: _forte),
                      const TextSpan(text: '.'),
                    ]
                  : const [
                      TextSpan(text: 'Cada jogador entra com a sua '),
                      TextSpan(text: 'senha de figuras', style: _forte),
                      TextSpan(text: ' ou '),
                      TextSpan(text: 'PIN', style: _forte),
                      TextSpan(text: '. Assim ninguém marca missão no lugar do irmão.'),
                    ],
            ),
            style: t.bodyMedium?.copyWith(
              fontWeight: LmTokens.weightRegular,
              height: 1.45,
              color: LmTokens.webTextSecondary,
            ),
          ),
        ),
      ],
    );
  }

  static String _artigo(ModoDeEntrada modo) => modo == ModoDeEntrada.figuras ? 'a' : 'o';

  static String _segredo(ModoDeEntrada modo) => modo == ModoDeEntrada.figuras ? 'senha de figuras' : 'PIN de 4 números';
}

class _CartaoDoJogador extends StatelessWidget {
  const _CartaoDoJogador(this.jogador);

  final JogadorDoAparelho jogador;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final kid = jogador.faixa == Faixa.kid;
    final heroi = kid ? 'com o Faísca' : 'com o Brasa';
    return Semantics(
      button: true,
      label: '${jogador.nome}, $heroi',
      excludeSemantics: true,
      onTap: () => _abrir(context),
      child: LmCard(
        raio: LmTokens.radiusPanel,
        padding: const EdgeInsets.fromLTRB(LmTokens.space5, LmTokens.space8, LmTokens.space5, LmTokens.spacePx16),
        aoTocar: () => _abrir(context),
        child: Column(
          children: [
            LmRostoHeroi(faixa: jogador.faixa),
            const SizedBox(height: LmTokens.space5),
            Text(
              jogador.nome,
              textAlign: TextAlign.center,
              style: t.titleLarge?.copyWith(
                fontSize: LmTokens.fontSize3xl,
                fontWeight: LmTokens.weightBlack,
                height: 1.35,
              ),
            ),
            const SizedBox(height: LmTokens.spacePx2),
            Text(
              heroi,
              textAlign: TextAlign.center,
              style: t.bodyMedium?.copyWith(
                fontSize: LmTokens.fontSizeMd,
                color: kid ? LmCores.kid.primariaEscura : LmCores.teen.primariaEscura,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _abrir(BuildContext context) => context.go(Rotas.entrar(jogador.id));
}

class _SemJogadores extends StatelessWidget {
  const _SemJogadores();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: LmTokens.space8),
      child: LmCard(
        tracejada: true,
        child: Column(
          children: [
            SvgPicture.asset('assets/ilustracoes/heroi_pensando.svg', height: 150, semanticsLabel: 'Faísca pensando'),
            const _Titulo('Ainda não tem ninguém aqui', centro: true),
            const SizedBox(height: LmTokens.space4),
            Text(
              'Um Guardião adiciona os jogadores pelo painel web, em Jogadores › Adicionar jogador.\n\n'
              'Quando o jogador for criado, ele aparece aqui sozinho. Não precisa configurar o celular de novo.',
              textAlign: TextAlign.center,
              style: t.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _NaoAbriu extends StatelessWidget {
  const _NaoAbriu({required this.mensagem, required this.aoTentar});

  final String mensagem;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: LmTokens.space8),
    child: LmCard(
      child: Column(
        children: [
          Text(mensagem, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: LmTokens.space6),
          FilledButton(onPressed: aoTentar, child: const Text('Tentar de novo')),
        ],
      ),
    ),
  );
}

class _Rodape extends StatelessWidget {
  const _Rodape(this.aparelho, this.jogadores);

  final Aparelho aparelho;
  final List<JogadorDoAparelho> jogadores;

  /// Diz de quem é o celular. Sem jogador na lista, só a guilda.
  String get _texto {
    final guilda = comPalavraGuilda(aparelho.guildaNome);
    if (jogadores.isEmpty) return 'Celular da $guilda';
    final dono = jogadores.dono;
    if (dono != null) return 'Celular de ${dono.nome} · $guilda';
    return 'Celular da $guilda · sai sozinho após ${SessaoJogadorNotifier.limiteParado.inMinutes} min parado';
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LmIcone(LmIcones.casa, tamanho: 16, cor: context.cores.textoSuave),
          const SizedBox(width: LmTokens.space3),
          Flexible(
            child: Text(
              _texto,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontSize: LmTokens.fontSizeMd, color: context.cores.textoSuave),
            ),
          ),
        ],
      ),
      const SizedBox(height: LmTokens.space5),
      OutlinedButton.icon(
        onPressed: () => context.go(Rotas.areaGuardiao),
        style: OutlinedButton.styleFrom(foregroundColor: LmTokens.webPrimaryStrong),
        icon: const Icon(Icons.lock_outline_rounded),
        label: const Text(
          'Área do Guardião',
          style: TextStyle(fontSize: LmTokens.fontSizeLg, fontWeight: LmTokens.weightBlack),
        ),
      ),
    ],
  );
}

class _CelularSemGuilda extends StatelessWidget {
  const _CelularSemGuilda();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PaginaDeEntrada(
      voltarPara: Rotas.inicio,
      rotuloVoltar: 'Voltar para o início',
      filhos: [
        const SizedBox(height: LmTokens.space8),
        SvgPicture.asset(
          'assets/ilustracoes/faisca_duvida.svg',
          height: 150,
          semanticsLabel: 'Faísca com cara de dúvida',
        ),
        const SizedBox(height: LmTokens.space7),
        const _Titulo('Este celular ainda não está pronto para jogar', centro: true),
        const SizedBox(height: LmTokens.space5),
        Text(
          'Chame seu Guardião para configurar. Leva 1 minuto.',
          textAlign: TextAlign.center,
          style: t.bodyLarge?.copyWith(fontSize: LmTokens.fontSizeXl, color: context.cores.textoSuave),
        ),
        const SizedBox(height: LmTokens.space8),
        LmCard(
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Para o Guardião: ', style: _forte),
                TextSpan(text: 'gere um código no painel web, em Conectar celular, e digite neste celular.'),
              ],
            ),
            style: t.bodyMedium,
          ),
        ),
      ],
      rodape: [
        FilledButton.icon(
          onPressed: () => context.go(Rotas.areaGuardiao),
          icon: const Icon(Icons.lock_outline_rounded),
          label: const Text('Sou o Guardião: configurar'),
        ),
        const SizedBox(height: LmTokens.space6),
        Text(
          'Enquanto isso, nada é perdido: as missões ficam guardadas no painel.',
          textAlign: TextAlign.center,
          style: t.bodyMedium?.copyWith(fontSize: LmTokens.fontSizeMd, color: context.cores.textoSuave),
        ),
      ],
    );
  }
}
