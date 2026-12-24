import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/aparelho.dart';
import '../../../../core/sessao/passe.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/casos_de_uso/casos_de_uso_entrada.dart';
import '../../domain/entidades/figura.dart';
import '../../domain/entidades/jogador_do_aparelho.dart';
import '../entrada_providers.dart';
import '../widgets/aviso_de_erro.dart';
import '../widgets/pagina_de_entrada.dart';
import '../widgets/senha_de_figuras.dart';
import '../widgets/teclado_pin.dart';

/// Senha de figuras (até 10) ou PIN (11+), na mesma tela (US-E03).
class SegredoPage extends ConsumerStatefulWidget {
  const SegredoPage({super.key, required this.jogadorId});

  final String jogadorId;

  @override
  ConsumerState<SegredoPage> createState() => _SegredoPageState();
}

class _SegredoPageState extends ConsumerState<SegredoPage> {
  final List<Figura> _figuras = [];
  String _pin = '';
  bool _ocupado = false;
  String? _erro;

  static final _altura = ButtonStyle(minimumSize: WidgetStateProperty.all(const Size(0, 54)));

  Future<void> _entrar(JogadorDoAparelho jogador) async {
    final aparelho = ref.read(aparelhoProvider);
    if (_ocupado || aparelho == null) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final entrar = ref.read(entrarNoJogoProvider);
      final Passe passe = jogador.modo == ModoDeEntrada.figuras
          ? await entrar.comFiguras(aparelho, jogador, _figuras)
          : await entrar.comPin(aparelho, jogador, _pin);
      if (!mounted) return;
      // A rota muda sozinha para o Meu dia quando há jogador na sessão.
      await ref
          .read(sessaoJogadorProvider.notifier)
          .entrar(
            JogadorAtivo(id: jogador.id, nome: jogador.nome, faixa: jogador.faixa, preferencias: jogador.preferencias),
            passe,
            celularDaFamilia: ref.read(jogadoresProvider).value?.dono == null,
          );
    } on Falha catch (f) {
      if (f.aparelhoInvalido) await ref.read(aparelhoProvider.notifier).esquecer();
      if (!mounted) return;
      if (f.aparelhoInvalido) return context.go(Rotas.quemVaiJogar);
      setState(() {
        _erro = f.mensagem;
        // Sem internet, a pessoa não precisa digitar tudo de novo.
        if (f.chave != const Falha.semInternet().chave) {
          _figuras.clear();
          _pin = '';
        }
      });
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _mudar(VoidCallback mudanca) {
    if (_ocupado) return;
    setState(() {
      _erro = null;
      mudanca();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(jogadoresProvider);
    final jogador = lista.value?.where((j) => j.id == widget.jogadorId).firstOrNull;
    if (jogador == null) {
      return PaginaDeEntrada(
        voltarPara: Rotas.quemVaiJogar,
        filhos: [
          const SizedBox(height: LmTokens.spacePx48),
          if (lista.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            const AvisoDeErro('Não conseguimos abrir. Volte e escolha de novo.'),
        ],
      );
    }

    final figuras = jogador.modo == ModoDeEntrada.figuras;
    final completo = figuras
        ? _figuras.length == EntrarNoJogo.quantasFiguras
        : _pin.length == EntrarNoJogo.tamanhoDoPin;
    final entrar = FilledButton(
      onPressed: completo && !_ocupado ? () => _entrar(jogador) : null,
      style: _altura,
      child: Text(_ocupado ? 'Entrando...' : 'Entrar'),
    );
    return PaginaDeEntrada(
      faixa: jogador.faixa,
      preferencias: jogador.preferencias,
      voltarPara: Rotas.quemVaiJogar,
      rotuloVoltar: 'Voltar para escolher quem vai jogar',
      filhos: [
        const SizedBox(height: LmTokens.space2),
        Center(child: LmRostoHeroi(faixa: jogador.faixa, tamanho: 84)),
        const SizedBox(height: LmTokens.space6),
        _Saudacao(jogador),
        if (!jogador.temSegredo)
          const AvisoDeErro('Falta escolher o seu jeito de entrar. Chame seu Guardião: ele faz isso no painel web.')
        else ...[
          SizedBox(height: figuras ? LmTokens.spacePx18 : LmTokens.spacePx22),
          if (figuras)
            SenhaDeFiguras(
              escolhidas: _figuras,
              aoTocar: (f) => _mudar(() {
                if (_figuras.length < EntrarNoJogo.quantasFiguras) _figuras.add(f);
              }),
            )
          else
            _MargemDoPin(
              TecladoPin(
                digitados: _pin.length,
                aoDigitar: (n) => _mudar(() {
                  if (_pin.length < EntrarNoJogo.tamanhoDoPin) _pin += n;
                }),
                aoApagar: () => _mudar(() {
                  if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
                }),
              ),
            ),
          AvisoDeErro(_erro),
          const SizedBox(height: LmTokens.spacePx18),
          if (figuras)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: _ocupado ? null : () => _mudar(_figuras.clear),
                    style: _altura,
                    child: const Text('Apagar'),
                  ),
                ),
                const SizedBox(width: LmTokens.space5),
                Expanded(flex: 3, child: entrar),
              ],
            )
          else
            _MargemDoPin(entrar),
          SizedBox(height: figuras ? LmTokens.spacePx16 : LmTokens.space7),
          // O Builder pega as cores do jogador, que só existem dentro da página.
          Builder(
            builder: (context) => Text(
              figuras ? 'Esqueceu? Chame seu Guardião para trocar.' : 'Esqueceu o PIN? Seu Guardião troca pra você.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.cores.textoSuave),
            ),
          ),
        ],
      ],
    );
  }
}

/// No PIN, o teclado e o Entrar são mais estreitos que a tela.
class _MargemDoPin extends StatelessWidget {
  const _MargemDoPin(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16),
    child: child,
  );
}

class _Saudacao extends StatelessWidget {
  const _Saudacao(this.jogador);

  final JogadorDoAparelho jogador;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final figuras = jogador.modo == ModoDeEntrada.figuras;
    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            figuras ? 'Oi, ${jogador.nome}!' : 'E aí, ${jogador.nome}',
            textAlign: TextAlign.center,
            style: t.headlineSmall?.copyWith(height: 1.35),
          ),
        ),
        if (jogador.temSegredo) ...[
          const SizedBox(height: LmTokens.space2),
          Text(
            figuras ? 'Toque nas suas 3 figuras secretas.' : 'Digite seu PIN.',
            textAlign: TextAlign.center,
            // 16 no protótipo, contando com o tamanho de letra escolhido.
            style: t.bodyLarge
                ?.apply(fontSizeFactor: LmTokens.fontSizeXl / LmTokens.fontSizeLg)
                .copyWith(color: context.cores.textoSuave),
          ),
        ],
      ],
    );
  }
}
