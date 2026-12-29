import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../meu_dia_providers.dart';
import '../textos_meu_dia.dart';
import '../widgets/item_da_ordem.dart';

/// "Em que ordem você quer fazer?" (US-J10). Vale só para hoje, até fazer a primeira do período.
class OrdemPage extends ConsumerStatefulWidget {
  const OrdemPage({super.key, required this.periodo});

  /// Nome do [Periodo], como vem na rota.
  final String periodo;

  @override
  ConsumerState<OrdemPage> createState() => _OrdemPageState();
}

class _OrdemPageState extends ConsumerState<OrdemPage> {
  /// Os ids, na ordem que o jogador está montando.
  List<String> _ordem = const [];
  String _aviso = '';
  bool _ocupado = false;
  bool _salva = false;

  Periodo? get _periodo => Periodo.values.asNameMap()[widget.periodo];

  void _voltar() => context.go(Rotas.meuDia);

  /// O dia pode mudar com a tela aberta: o que saiu some, o que entrou vai para o fim.
  List<Missao> _naOrdem(List<Missao> missoes) {
    final porId = {for (final m in missoes) m.id: m};
    return [for (final id in _ordem) ?porId.remove(id), ...porId.values];
  }

  void _mover(List<Missao> lista, int de, int para, TextosMeuDia textos) {
    final ids = [for (final m in lista) m.id];
    ids.insert(para, ids.removeAt(de));
    setState(() {
      _ordem = ids;
      _salva = false;
      _aviso = textos.agoraEhANumero(lista[de], para + 1);
    });
  }

  Future<void> _salvar(Periodo periodo, List<Missao> lista) async {
    setState(() => _ocupado = true);
    try {
      final ids = [for (final m in lista) m.id];
      await ref.read(meuDiaProvider.notifier).mudarOrdem(periodo, ids);
      if (!mounted) return;
      setState(() {
        _ordem = ids;
        _salva = true;
        _aviso = '';
      });
    } catch (e) {
      if (!mounted) return;
      // Mudou enquanto a tela estava aberta: o dia de agora mostra que não dá mais.
      if (e is Falha && const {'periodo_comecou', 'ordem_nao_liberada', 'ordem_invalida'}.contains(e.chave)) {
        ref.invalidate(meuDiaProvider);
      }
      final texto = e is Falha ? e.mensagem : 'Não deu certo agora. Tente de novo.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dia = ref.watch(meuDiaProvider).value;
    final periodo = _periodo;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: dia == null
                      ? const Center(child: CircularProgressIndicator())
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(
                            LmTokens.space8,
                            LmTokens.space7,
                            LmTokens.space8,
                            LmTokens.space9,
                          ),
                          child: periodo != null && dia.podeMudarOrdem(periodo)
                              ? _conteudo(dia, periodo)
                              : _naoDaMais(dia, periodo),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecalho(Dia dia, Periodo? periodo) {
    final c = context.cores;
    return Row(
      spacing: LmTokens.space5,
      children: [
        LmBotaoRedondo(
          icone: LmIcones.voltar,
          rotulo: 'Voltar para o Meu dia',
          aoTocar: _voltar,
          tamanho: LmTokens.a11yMinTouch,
          tamanhoDoIcone: 20,
        ),
        if (periodo != null)
          Expanded(
            child: Text(
              'Eu escolho · ${TextosMeuDia(dia.faixa).periodo(periodo)}',
              style: Theme.of(context).textTheme.labelLarge
                  ?.apply(fontSizeFactor: LmTokens.fontSizeMd / LmTokens.fontSizeBase)
                  .copyWith(color: c.primariaEscura),
            ),
          ),
      ],
    );
  }

  Widget _titulo() =>
      Semantics(header: true, child: Text(TextosMeuDia.emQueOrdem, style: Theme.of(context).textTheme.headlineMedium));

  ButtonStyle _estiloDoBotao({required double altura, required double letra}) => FilledButton.styleFrom(
    minimumSize: Size.fromHeight(altura),
    textStyle: Theme.of(context).textTheme.titleMedium
        ?.apply(fontSizeFactor: letra / LmTokens.fontSize2xl)
        .copyWith(fontWeight: LmTokens.weightBlack),
  );

  Widget _botaoVoltar() => FilledButton(
    style: _estiloDoBotao(altura: 52, letra: LmTokens.fontSizeXl),
    onPressed: _voltar,
    child: const Text('Voltar para o Meu dia', textAlign: TextAlign.center),
  );

  Widget _naoDaMais(Dia dia, Periodo? periodo) {
    final c = context.cores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(dia, periodo),
        const SizedBox(height: LmTokens.spacePx16),
        _titulo(),
        const SizedBox(height: LmTokens.spacePx18),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(LmTokens.spacePx16),
            decoration: BoxDecoration(
              color: c.ouroMaisSuave,
              borderRadius: BorderRadius.circular(LmTokens.radius2xl),
              border: c.bordaDeContraste,
            ),
            child: Text(
              TextosMeuDia.ordemFechada,
              style: Theme.of(context).textTheme.titleSmall
                  ?.apply(fontSizeFactor: LmTokens.fontSizeXl / LmTokens.fontSizeLg)
                  .copyWith(color: c.textoAviso),
            ),
          ),
        ),
        const SizedBox(height: LmTokens.space7),
        _botaoVoltar(),
      ],
    );
  }

  Widget _conteudo(Dia dia, Periodo periodo) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(dia.faixa);
    final lista = _naOrdem(dia.paraOrdenar(periodo));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(dia, periodo),
        const SizedBox(height: LmTokens.spacePx16),
        _titulo(),
        const SizedBox(height: LmTokens.space3),
        Text(textos.comoOrdenar, style: t.bodyLarge?.copyWith(color: c.textoSuave)),
        const SizedBox(height: LmTokens.spacePx18),
        for (final (i, m) in lista.indexed)
          Padding(
            key: ValueKey(m.id),
            padding: const EdgeInsets.only(bottom: LmTokens.space5),
            child: ItemDaOrdem(
              missao: m,
              numero: i + 1,
              aoSubir: _ocupado || i == 0 ? null : () => _mover(lista, i, i - 1, textos),
              aoDescer: _ocupado || i == lista.length - 1 ? null : () => _mover(lista, i, i + 1, textos),
            ),
          ),
        Semantics(
          liveRegion: true,
          child: Text(_aviso, style: t.labelLarge?.copyWith(color: c.primariaEscura)),
        ),
        const Spacer(),
        const SizedBox(height: LmTokens.space6),
        if (_salva) ...[
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: LmTokens.spacePx16, vertical: LmTokens.space7),
              decoration: BoxDecoration(
                color: c.primariaSuave,
                borderRadius: BorderRadius.circular(LmTokens.radiusCard),
                border: c.bordaDeContraste,
              ),
              child: Text(textos.ordemCombinada(lista.first), style: t.titleSmall?.copyWith(color: c.primariaEscura)),
            ),
          ),
          const SizedBox(height: LmTokens.space5),
          _botaoVoltar(),
        ] else
          FilledButton(
            style: _estiloDoBotao(altura: 56, letra: LmTokens.fontSizeXlPlus),
            onPressed: _ocupado ? null : () => unawaited(_salvar(periodo, lista)),
            child: const Text('Pronto, essa é a minha ordem', textAlign: TextAlign.center),
          ),
      ],
    );
  }
}
