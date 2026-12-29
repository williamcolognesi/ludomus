import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/heroi/visual_do_heroi.dart';
import '../../../../core/router/barra_do_jogo.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/heroi_do_jogador.dart';
import '../heroi_providers.dart';
import '../textos_heroi.dart';
import '../widgets/escolha.dart';
import '../widgets/item_card.dart';
import '../widgets/nivel_card.dart';
import '../widgets/palco_do_heroi.dart';

/// Herói (US-J06): escolher o visual e trocar estrelas por acessórios.
class HeroiPage extends ConsumerStatefulWidget {
  const HeroiPage({super.key});

  @override
  ConsumerState<HeroiPage> createState() => _HeroiPageState();
}

class _HeroiPageState extends ConsumerState<HeroiPage> {
  bool _raros = false;
  bool _ocupado = false;

  /// "Laço é seu!"
  String _recado = '';

  void _avisarErro(Object e) {
    final texto = e is Falha ? e.mensagem : 'Não deu certo agora. Tente de novo.';
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Uma ação por vez: dois toques seguidos não viram duas trocas.
  Future<void> _executar(Future<String> Function() acao) async {
    if (_ocupado) return;
    _ocupado = true;
    try {
      final recado = await acao();
      if (mounted) setState(() => _recado = recado);
    } catch (e) {
      if (!mounted) return;
      // Não é erro: o recado fica ao lado das abas, como os outros.
      final faltam = e is Falha && e.chave == 'sem_estrelas';
      setState(() => _recado = faltam ? e.mensagem : '');
      if (!faltam) _avisarErro(e);
    } finally {
      _ocupado = false;
    }
  }

  void _tocar(HeroiDoJogador antes, ItemDoHeroi item, TextosHeroi textos) => _executar(() async {
    if (item.estado == EstadoDoItem.disponivel) {
      final sim = await confirmarTroca(
        context,
        figura: FiguraDoItem(codigo: item.codigo, visual: antes.visual, faixa: textos.faixa, tamanho: 72),
        nome: item.nome,
        texto: TextosHeroi.confirmacao(antes, item),
      );
      if (!sim || !mounted) return '';
    }
    final depois = await ref.read(heroiProvider.notifier).tocar(item);
    return depois == null ? '' : textos.recado(antes, depois, item.codigo);
  });

  void _trocarVisual(VisualDoHeroi visual) => _executar(() async {
    await ref.read(heroiProvider.notifier).trocarVisual(visual);
    return '';
  });

  Future<void> _atualizar() async {
    try {
      ref.invalidate(heroiProvider);
      await ref.read(heroiProvider.future);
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
            .watch(heroiProvider)
            .when(
              // Se atualizar falhar, o herói continua na tela.
              skipError: true,
              data: _conteudo,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(LmTokens.space9),
                  child: EstadoEspecialCard(
                    icone: const Icon(Icons.wifi_off_rounded),
                    titulo: 'Não conseguimos abrir o seu herói',
                    texto: 'Confira a internet e tente de novo.',
                    acao: 'Tentar de novo',
                    aoAgir: () => ref.invalidate(heroiProvider),
                  ),
                ),
              ),
            ),
      ),
      bottomNavigationBar: const BarraDoJogo(atual: AbaDoJogo.heroi),
    ),
  );

  Widget _conteudo(HeroiDoJogador heroi) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosHeroi(ref.watch(faixaAtivaProvider));
    final grande = context.letraGrande;
    final itens = heroi.itens.where((i) => i.raro == _raros).toList();

    final titulo = Semantics(header: true, child: Text('Seu herói', style: t.headlineSmall));
    final visuais = Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Estilo do herói',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space1),
        decoration: BoxDecoration(
          color: c.superficie,
          borderRadius: BorderRadius.circular(LmTokens.radiusPill),
          border: Border.all(color: c.borda, width: c.larguraBorda),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: LmTokens.spacePx2,
          children: [
            for (final v in VisualDoHeroi.values)
              Escolha(
                texto: v == VisualDoHeroi.fofo ? 'Fofo' : 'Radical',
                escolhida: v == heroi.visual,
                aoTocar: () => _trocarVisual(v),
                fundo: c.acao,
                frente: c.sobreAcao,
              ),
          ],
        ),
      ),
    );
    final abas = Wrap(
      spacing: LmTokens.space3,
      children: [
        for (final raros in [false, true])
          Escolha(
            texto: raros ? 'Raros' : 'Acessórios',
            escolhida: raros == _raros,
            aoTocar: () => setState(() {
              _raros = raros;
              _recado = '';
            }),
            fundo: c.texto,
            frente: c.superficie,
            comBorda: true,
          ),
      ],
    );
    final recado = Semantics(
      liveRegion: true,
      child: Text(
        _recado,
        textAlign: grande ? TextAlign.start : TextAlign.end,
        style: t.labelLarge?.copyWith(color: c.primariaEscura),
      ),
    );

    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.space7, LmTokens.space8, LmTokens.space8),
        children: [
          if (grande) ...[
            titulo,
            const SizedBox(height: LmTokens.space4),
            Align(alignment: Alignment.centerLeft, child: visuais),
          ] else
            Row(
              children: [
                Expanded(child: titulo),
                visuais,
              ],
            ),
          const SizedBox(height: LmTokens.space6),
          PalcoDoHeroi(heroi: heroi),
          const SizedBox(height: LmTokens.space6),
          NivelCard(heroi: heroi, textos: textos),
          if (heroi.novo) ...[
            const SizedBox(height: LmTokens.space6),
            LmCard(
              cor: c.primariaMaisSuave,
              larguraDaBorda: 1,
              raio: LmTokens.radiusCard,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: LmTokens.space1,
                children: [
                  Text(textos.novoTitulo, style: t.titleSmall?.copyWith(color: c.primariaEscura)),
                  Text(textos.novoTexto(heroi.itens.first), style: t.bodyMedium?.copyWith(color: c.textoSuave)),
                ],
              ),
            ),
          ],
          const SizedBox(height: LmTokens.space4),
          if (grande) ...[
            abas,
            recado,
          ] else
            Row(
              spacing: LmTokens.space4,
              children: [
                abas,
                Expanded(child: recado),
              ],
            ),
          const SizedBox(height: LmTokens.space4),
          _Grade(
            colunas: grande ? 2 : 3,
            children: [
              for (final i in itens)
                ItemCard(
                  key: ValueKey(i.codigo),
                  item: i,
                  visual: heroi.visual,
                  faixa: textos.faixa,
                  estrelas: heroi.estrelas,
                  aoTocar: () => _tocar(heroi, i, textos),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Linhas com cartões da mesma altura, que crescem com a letra.
class _Grade extends StatelessWidget {
  const _Grade({required this.colunas, required this.children});

  final int colunas;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    spacing: LmTokens.space5,
    children: [
      for (var i = 0; i < children.length; i += colunas)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: LmTokens.space5,
            children: [
              for (var j = i; j < i + colunas; j++)
                Expanded(child: j < children.length ? children[j] : const SizedBox.shrink()),
            ],
          ),
        ),
    ],
  );
}
