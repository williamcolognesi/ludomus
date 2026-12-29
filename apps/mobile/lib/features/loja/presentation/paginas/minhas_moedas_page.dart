import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/semana_de_moedas.dart';
import '../loja_providers.dart';
import '../textos_loja.dart';
import '../widgets/linha_do_extrato.dart';

enum _Filtro {
  tudo('Tudo'),
  ganhos('Ganhos'),
  trocas('Trocas');

  const _Filtro(this.nome);

  final String nome;

  /// O que voltou de um pedido fica com as trocas: não é moeda ganha.
  bool mostra(Lancamento l) => switch (this) {
    tudo => true,
    ganhos => l.valor > 0 && l.tipo != TipoDoLancamento.trocaDevolvida,
    trocas => l.tipo == TipoDoLancamento.troca || l.tipo == TipoDoLancamento.trocaDevolvida,
  };
}

/// Minhas moedas (US-J07): ganhos e trocas, uma semana por vez.
class MinhasMoedasPage extends ConsumerStatefulWidget {
  const MinhasMoedasPage({super.key});

  @override
  ConsumerState<MinhasMoedasPage> createState() => _MinhasMoedasPageState();
}

class _MinhasMoedasPageState extends ConsumerState<MinhasMoedasPage> {
  int _semanasAtras = 0;
  _Filtro _filtro = _Filtro.tudo;

  /// O saldo é o mesmo em todas as semanas: não some enquanto a outra carrega.
  int? _saldo;

  void _voltar() => context.canPop() ? context.pop() : context.go(Rotas.loja);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.cores;
    final semana = ref.watch(semanaDeMoedasProvider(_semanasAtras));
    final dados = semana.value;
    _saldo = dados?.saldo ?? _saldo;
    final textos = TextosLoja(ref.watch(faixaAtivaProvider));

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(semanaDeMoedasProvider);
            // Se falhar, a própria tela mostra "Tentar de novo".
            await ref.read(semanaDeMoedasProvider(_semanasAtras).future).then((_) {}, onError: (_) {});
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.space7, LmTokens.space8, LmTokens.space8),
            children: [
              Row(
                spacing: LmTokens.space5,
                children: [
                  LmBotaoRedondo(
                    icone: LmIcones.voltar,
                    rotulo: 'Voltar para a loja',
                    aoTocar: _voltar,
                    tamanho: LmTokens.a11yMinTouch,
                    tamanhoDoIcone: 20,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('Minhas moedas', style: t.titleLarge?.copyWith(fontWeight: LmTokens.weightBlack)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LmTokens.space4),
              _resumo(dados),
              const SizedBox(height: LmTokens.space5),
              Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Filtrar',
                child: Wrap(
                  spacing: LmTokens.space3,
                  children: [
                    for (final f in _Filtro.values)
                      LmEscolha(
                        texto: f.nome,
                        escolhida: f == _filtro,
                        aoTocar: () => setState(() => _filtro = f),
                        fundo: c.texto,
                        frente: c.superficie,
                        comBorda: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: LmTokens.space3),
              ...switch (semana) {
                AsyncValue(:final value?) => _linhas(value, textos),
                AsyncError() => [
                  EstadoEspecialCard(
                    icone: const Icon(Icons.wifi_off_rounded),
                    titulo: 'Não conseguimos abrir esta semana',
                    texto: 'Confira a internet e tente de novo.',
                    acao: 'Tentar de novo',
                    aoAgir: () => ref.invalidate(semanaDeMoedasProvider(_semanasAtras)),
                  ),
                ],
                _ => const [
                  Padding(
                    padding: EdgeInsets.all(LmTokens.space9),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
              const SizedBox(height: LmTokens.space4),
              Text(textos.explicacao, style: t.bodySmall?.copyWith(height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumo(SemanaDeMoedas? dados) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final saldo = _saldo;
    final ganhou = _total('Ganhou', dados?.ganhou, c.primariaSuave, c.primariaEscura);
    final (fundoDaTroca, textoDaTroca) = coresDaTroca(context);
    final trocou = _total('Trocou', dados == null ? null : -dados.trocou, fundoDaTroca, textoDaTroca);
    return LmCard(
      larguraDaBorda: 1,
      raio: LmTokens.radiusPanel,
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx18, vertical: LmTokens.spacePx16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              spacing: LmTokens.space5,
              children: [
                const LmMoeda(tamanho: 40),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Você tem agora', style: t.labelLarge?.copyWith(color: c.textoSuave)),
                      Text(
                        saldo == null ? '…' : TextosLoja.moedas(saldo),
                        style: t.headlineLarge?.copyWith(height: 1.1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: LmTokens.space6),
          Row(
            children: [
              _seta('Semana anterior', LmIcones.voltar, _semanasAtras < SemanaDeMoedas.maisAntiga, 1),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Column(
                    children: [
                      Text(
                        TextosLoja.semana(_semanasAtras),
                        style: t.titleSmall?.copyWith(fontWeight: LmTokens.weightBlack),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        dados == null ? '' : periodoCurto(dados.de, dados.ate),
                        style: t.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              _seta('Semana seguinte', LmIcones.voltar, _semanasAtras > 0, -1),
            ],
          ),
          const SizedBox(height: LmTokens.space5),
          if (context.letraGrande) ...[
            ganhou,
            const SizedBox(height: LmTokens.space4),
            trocou,
          ] else
            Row(
              spacing: LmTokens.space4,
              children: [
                Expanded(child: ganhou),
                Expanded(child: trocou),
              ],
            ),
        ],
      ),
    );
  }

  Widget _seta(String rotulo, LmIcones icone, bool ligada, int passo) {
    final c = context.cores;
    return IconButton(
      tooltip: rotulo,
      onPressed: ligada ? () => setState(() => _semanasAtras += passo) : null,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(LmTokens.a11yMinTouch),
        backgroundColor: c.superficie,
        side: BorderSide(color: c.borda, width: c.larguraBorda),
      ),
      icon: Transform.flip(
        flipX: passo < 0,
        child: LmIcone(icone, tamanho: 18, cor: ligada ? c.texto : c.desabilitado),
      ),
    );
  }

  Widget _total(String nome, int? valor, Color fundo, Color frente) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: valor == null ? nome : '$nome ${TextosLoja.moedas(valor.abs())}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(LmTokens.radiusLg),
          border: c.bordaDeContraste,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nome, style: t.labelMedium?.copyWith(color: c.textoSuave)),
            Text(
              valor == null ? '…' : TextosLoja.comSinal(valor),
              style: t.titleLarge?.copyWith(color: frente, fontWeight: LmTokens.weightBlack),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _linhas(SemanaDeMoedas s, TextosLoja textos) {
    final linhas = s.lancamentos.where(_filtro.mostra).toList();
    if (linhas.isEmpty) {
      final nadaAinda = s.lancamentos.isEmpty && s.saldo == 0 && _semanasAtras == 0;
      return [
        LmCard(
          larguraDaBorda: 1,
          raio: LmTokens.radiusXl,
          child: Text(
            nadaAinda
                ? textos.nadaAinda
                : (_filtro == _Filtro.tudo ? 'Nada nesta semana.' : 'Nada nesta semana com este filtro.'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.cores.textoSuave),
          ),
        ),
      ];
    }
    final agora = agoraEmBrasilia();
    return [
      for (final l in linhas)
        Padding(
          key: ValueKey(l.id),
          padding: const EdgeInsets.only(bottom: LmTokens.space3),
          child: LinhaDoExtrato(lancamento: l, agora: agora),
        ),
    ];
  }
}
