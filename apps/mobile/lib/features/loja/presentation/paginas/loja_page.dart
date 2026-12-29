import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/barra_do_jogo.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/loja_do_jogador.dart';
import '../loja_providers.dart';
import '../textos_loja.dart';
import '../widgets/figura_da_recompensa.dart';
import '../widgets/recompensa_card.dart';
import '../widgets/seus_pedidos_card.dart';

/// Loja (US-J07): trocar moedas por recompensas combinadas e acompanhar os pedidos.
class LojaPage extends ConsumerStatefulWidget {
  const LojaPage({super.key});

  @override
  ConsumerState<LojaPage> createState() => _LojaPageState();
}

class _LojaPageState extends ConsumerState<LojaPage> {
  /// Nulo é "Todas".
  CategoriaDaRecompensa? _filtro;
  bool _ocupado = false;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // O Guardião pode ter respondido um pedido, ou o dia virou, com o app fechado.
    _ciclo = AppLifecycleListener(onResume: () => ref.invalidate(lojaProvider));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  void _avisar(String texto) => ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  void _avisarErro(Object e) => _avisar(e is Falha ? e.mensagem : 'Não deu certo agora. Tente de novo.');

  /// Uma ação por vez: dois toques seguidos não viram dois pedidos.
  Future<void> _executar(Future<bool> Function() acao, String recado) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      if (await acao() && mounted) _avisar(recado);
    } catch (e) {
      if (mounted) _avisarErro(e);
    } finally {
      _ocupado = false;
    }
  }

  void _trocar(Recompensa r, int moedas, TextosLoja textos) => _executar(() async {
    final sim = await confirmarTroca(
      context,
      figura: FiguraDaRecompensa(categoria: r.categoria, grande: true),
      nome: r.titulo,
      texto: textos.confirmacao(r, moedas),
    );
    return sim && mounted && await ref.read(lojaProvider.notifier).trocar(r);
  }, TextosLoja.pedidoEnviado);

  void _cancelar(PedidoDaLoja p) => _executar(() async {
    final sim = await confirmar(
      context,
      figura: QuadroDoIcone(
        icone: LmIcones.desfazer,
        fundo: context.cores.ouroSuave,
        frente: context.cores.textoOuro,
        grande: true,
      ),
      titulo: 'Cancelar o pedido?',
      texto: TextosLoja.cancelar(p),
      nao: 'Voltar',
      sim: 'Cancelar pedido',
      perigo: true,
    );
    return sim && mounted && await ref.read(lojaProvider.notifier).cancelar(p);
  }, TextosLoja.cancelado(p));

  void _verMoedas() => context.go(Rotas.minhasMoedas);

  Future<void> _atualizar() async {
    try {
      ref.invalidate(lojaProvider);
      await ref.read(lojaProvider.future);
    } catch (e) {
      if (mounted) _avisarErro(e);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    // Voltar do celular leva ao Meu dia, não para fora do app.
    onPopInvokedWithResult: (saiu, _) {
      if (!saiu) context.go(Rotas.meuDia);
    },
    child: Scaffold(
      body: SafeArea(
        child: ref
            .watch(lojaProvider)
            .when(
              // Se atualizar falhar, a loja continua na tela.
              skipError: true,
              data: _conteudo,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(LmTokens.space9),
                  child: EstadoEspecialCard(
                    icone: const Icon(Icons.wifi_off_rounded),
                    titulo: 'Não conseguimos abrir a loja',
                    texto: 'Confira a internet e tente de novo.',
                    acao: 'Tentar de novo',
                    aoAgir: () => ref.invalidate(lojaProvider),
                  ),
                ),
              ),
            ),
      ),
      bottomNavigationBar: const BarraDoJogo(atual: AbaDoJogo.loja),
    ),
  );

  Widget _conteudo(LojaDoJogador loja) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosLoja(ref.watch(faixaAtivaProvider));
    final categorias = [
      for (final categoria in CategoriaDaRecompensa.values)
        if (loja.recompensas.any((r) => r.categoria == categoria)) categoria,
    ];
    // A última da categoria pode ter saído da loja.
    final filtro = categorias.contains(_filtro) ? _filtro : null;

    final filtros = [
      for (final categoria in [null, ...categorias])
        LmEscolha(
          texto: categoria == null ? 'Todas' : textos.categoria(categoria),
          escolhida: categoria == filtro,
          aoTocar: () => setState(() => _filtro = categoria),
          fundo: c.texto,
          frente: c.superficie,
          comBorda: true,
        ),
    ];

    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.spacePx22, LmTokens.space8, LmTokens.space8),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: LmTokens.space4,
            runSpacing: LmTokens.space2,
            children: [
              Semantics(header: true, child: Text('Loja', style: t.headlineSmall)),
              LmPill(icone: const LmMoeda(tamanho: 20), texto: TextosLoja.moedas(loja.moedas)),
            ],
          ),
          const SizedBox(height: LmTokens.space2),
          Text(textos.subtitulo, style: t.bodyMedium?.copyWith(color: c.textoSuave)),
          if (loja.pedidos.isEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: MinhasMoedasLink(aoTocar: _verMoedas),
            )
          else ...[
            const SizedBox(height: LmTokens.space6),
            SeusPedidosCard(pedidos: loja.pedidos, textos: textos, aoCancelar: _cancelar, aoVerMoedas: _verMoedas),
          ],
          if (loja.recompensas.isEmpty) ...[
            const SizedBox(height: LmTokens.space6),
            EstadoEspecialCard(
              icone: const LmIcone(LmIcones.loja, tamanho: 28),
              titulo: textos.vaziaTitulo,
              texto: textos.vaziaTexto,
            ),
          ] else ...[
            if (loja.moedas == 0 && loja.pedidos.isEmpty) ...[
              const SizedBox(height: LmTokens.space2),
              AvisoDeComeco(titulo: textos.semMoedasTitulo, texto: textos.semMoedasTexto(loja.recompensas.first.preco)),
            ],
            const SizedBox(height: LmTokens.space4),
            if (categorias.length > 1)
              Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Filtrar recompensas',
                child: context.letraGrande
                    ? Wrap(spacing: LmTokens.space3, children: filtros)
                    // Uma linha só, que rola para o lado até a borda da tela.
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(spacing: LmTokens.space3, children: filtros),
                      ),
              ),
            const SizedBox(height: LmTokens.space2),
            for (final r in loja.recompensas)
              if (filtro == null || r.categoria == filtro)
                Padding(
                  key: ValueKey(r.id),
                  padding: const EdgeInsets.only(bottom: LmTokens.space4),
                  child: RecompensaCard(
                    recompensa: r,
                    moedas: loja.moedas,
                    aoTrocar: () => _trocar(r, loja.moedas, textos),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
