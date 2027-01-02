import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/ideias.dart';
import '../ideias_providers.dart';
import '../textos_ideias.dart';
import '../widgets/ideia_card.dart';

/// Minhas ideias (US-J08): o que o jogador sugeriu e o que o Guardião respondeu.
class IdeiasPage extends ConsumerStatefulWidget {
  const IdeiasPage({super.key});

  @override
  ConsumerState<IdeiasPage> createState() => _IdeiasPageState();
}

class _IdeiasPageState extends ConsumerState<IdeiasPage> {
  /// Nulo mostra todas.
  StatusDaIdeia? _filtro;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // O Guardião pode ter respondido com o app fechado.
    _ciclo = AppLifecycleListener(onResume: () => ref.invalidate(ideiasProvider));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _atualizar() async {
    try {
      ref.invalidate(ideiasProvider);
      await ref.read(ideiasProvider.future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Não deu para atualizar. Confira a internet e tente de novo.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final textos = TextosIdeias(ref.watch(faixaAtivaProvider));
    final valor = ref.watch(ideiasProvider);
    final novaIdeia = _novaIdeia(valor.value?.podeSugerir ?? false, carregou: valor.hasValue);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _atualizar,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.space7, LmTokens.space8, LmTokens.space8),
            children: [
              Row(
                spacing: LmTokens.space5,
                children: [
                  LmBotaoRedondo(
                    icone: LmIcones.voltar,
                    rotulo: 'Voltar para o Meu dia',
                    aoTocar: () => context.go(Rotas.meuDia),
                    tamanho: LmTokens.a11yMinTouch,
                    tamanhoDoIcone: 20,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('Minhas ideias', style: t.titleLarge?.copyWith(fontWeight: LmTokens.weightBlack)),
                    ),
                  ),
                  if (!context.letraGrande) novaIdeia,
                ],
              ),
              if (context.letraGrande) ...[const SizedBox(height: LmTokens.space4), novaIdeia],
              const SizedBox(height: LmTokens.space2),
              Text(textos.explicacao, style: t.bodyMedium?.copyWith(color: context.cores.textoSuave)),
              ...switch (valor) {
                AsyncValue(:final value?) => _conteudo(value, textos),
                AsyncError() => [
                  const SizedBox(height: LmTokens.space7),
                  EstadoEspecialCard(
                    icone: const Icon(Icons.wifi_off_rounded),
                    titulo: 'Não conseguimos abrir suas ideias',
                    texto: 'Confira a internet e tente de novo.',
                    acao: 'Tentar de novo',
                    aoAgir: () => ref.invalidate(ideiasProvider),
                  ),
                ],
                _ => const [
                  Padding(
                    padding: EdgeInsets.all(LmTokens.space9),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _novaIdeia(bool pode, {required bool carregou}) => FilledButton.icon(
    onPressed: pode ? () => context.go(Rotas.novaIdeia) : null,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, LmTokens.a11yMinTouch),
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7),
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    icon: const LmIcone(LmIcones.sugerir, tamanho: 16),
    label: Text(
      'Nova ideia',
      semanticsLabel: carregou && !pode ? 'Nova ideia, indisponível: 3 ideias esperando' : null,
    ),
  );

  List<Widget> _conteudo(MinhasIdeias m, TextosIdeias textos) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final agora = agoraEmBrasilia();
    int quantas(StatusDaIdeia? s) => m.ideias.where((i) => i.status == s).length;
    // A última do filtro pode ter saído da lista.
    final filtro = quantas(_filtro) == 0 ? null : _filtro;

    return [
      if (!m.podeSugerir) ...[
        const SizedBox(height: LmTokens.space5),
        LmCard(
          cor: c.ouroMaisSuave,
          corDaBorda: context.temaClaro ? LmTokens.rewardGoldBorder : null,
          larguraDaBorda: 1,
          raio: LmTokens.radiusXl,
          padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space5),
          child: Semantics(
            liveRegion: true,
            child: Text(textos.lotado, style: t.bodyMedium?.copyWith(color: c.textoAviso)),
          ),
        ),
      ],
      if (m.ideias.isEmpty) ...[
        const SizedBox(height: LmTokens.space6),
        EstadoEspecialCard(titulo: textos.semIdeiasTitulo, texto: textos.semIdeiasTexto),
      ] else ...[
        const SizedBox(height: LmTokens.space4),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: 'Filtrar ideias',
          child: Wrap(
            spacing: LmTokens.space3,
            children: [
              for (final s in [null, ...StatusDaIdeia.values])
                if (s == null || quantas(s) > 0)
                  LmEscolha(
                    texto: TextosIdeias.filtro(s, quantas(s)),
                    escolhida: s == filtro,
                    aoTocar: () => setState(() => _filtro = s),
                    fundo: c.texto,
                    frente: c.superficie,
                    comBorda: true,
                  ),
            ],
          ),
        ),
        const SizedBox(height: LmTokens.space4),
        for (final i in m.ideias)
          if (filtro == null || i.status == filtro)
            Padding(
              key: ValueKey(i.id),
              padding: const EdgeInsets.only(bottom: LmTokens.space4),
              child: IdeiaCard(ideia: i, textos: textos, agora: agora, aoVerNoMeuDia: () => context.go(Rotas.meuDia)),
            ),
      ],
      const SizedBox(height: LmTokens.space4),
      Text(textos.rodape, style: t.bodySmall?.copyWith(height: 1.45)),
    ];
  }
}
