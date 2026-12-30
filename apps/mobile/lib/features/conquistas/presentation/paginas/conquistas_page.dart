import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/barra_do_jogo.dart';
import '../../../../core/router/tela_de_aba.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/conquistas.dart';
import '../conquistas_providers.dart';
import '../textos_conquistas.dart';
import '../widgets/chefe_vencido_card.dart';
import '../widgets/habilidade_card.dart';
import '../widgets/medalha_card.dart';
import '../widgets/sozinho_card.dart';

/// Conquistas (US-J08): habilidades, medalhas, chefes vencidos e recordes. Sem ranking.
class ConquistasPage extends ConsumerStatefulWidget {
  const ConquistasPage({super.key});

  @override
  ConsumerState<ConquistasPage> createState() => _ConquistasPageState();
}

class _ConquistasPageState extends ConsumerState<ConquistasPage> {
  /// Nulo até o jogador tocar numa.
  CodigoDaMedalha? _medalha;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // O Guardião pode ter aprovado algo com o app fechado.
    _ciclo = AppLifecycleListener(onResume: () => ref.invalidate(conquistasProvider));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _atualizar() async {
    try {
      ref.invalidate(conquistasProvider);
      await ref.read(conquistasProvider.future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Não deu para atualizar. Confira a internet e tente de novo.')));
    }
  }

  @override
  Widget build(BuildContext context) => TelaDeAba(
    aba: AbaDoJogo.conquistas,
    valor: ref.watch(conquistasProvider),
    conteudo: _conteudo,
    tituloDoErro: 'Não conseguimos abrir suas conquistas',
    aoTentar: () => ref.invalidate(conquistasProvider),
  );

  Widget _conteudo(Conquistas q) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final faixa = ref.watch(faixaAtivaProvider);
    final textos = TextosConquistas(faixa);
    final agora = agoraEmBrasilia();
    final colunas = context.letraGrande ? 2 : 4;
    final medalha = q.medalhas.where((m) => m.codigo == _medalha).firstOrNull ?? q.medalhaEmDestaque;
    final (laranjaSuave, laranja) = context.temaEscuro
        ? (LmTokens.darkKidBossSoft, LmTokens.darkKidOrangeText)
        : context.laranja;

    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.spacePx22, LmTokens.space8, LmTokens.space8),
        children: [
          Semantics(header: true, child: Text('Conquistas', style: t.headlineSmall)),
          const SizedBox(height: LmTokens.space5),
          Wrap(
            spacing: LmTokens.space3,
            runSpacing: LmTokens.space3,
            children: [
              _etiqueta('Nível ${q.nivel}', faixa == Faixa.kid ? c.sucessoSuave : c.primariaSuave, c.primariaEscura),
              _etiqueta(TextosConquistas.estrelas(q.estrelas), c.ouroMaisSuave, c.textoOuro),
              _etiqueta(TextosConquistas.chefesVencidos(q.chefes.length), laranjaSuave, laranja),
            ],
          ),
          const SizedBox(height: LmTokens.space7),
          if (q.novo) ...[
            AvisoDeComeco(titulo: textos.novoTitulo, texto: textos.novoTexto),
            const SizedBox(height: LmTokens.space7),
          ],
          if (q.recado case final recado?) ...[_recado(recado, faixa, agora), const SizedBox(height: LmTokens.space7)],
          if (q.seiFazer.isNotEmpty || q.quaseLa != null) ...[
            SozinhoCard(missoes: q.seiFazer, quaseLa: q.quaseLa, textos: textos, faixa: faixa, agora: agora),
            const SizedBox(height: LmTokens.space7),
          ],
          _titulo('Suas habilidades'),
          for (final h in q.habilidades)
            Padding(
              padding: const EdgeInsets.only(top: LmTokens.space4),
              child: HabilidadeCard(habilidade: h, faixa: faixa),
            ),
          const SizedBox(height: LmTokens.spacePx18),
          _titulo('Medalhas', '${q.medalhas.where((m) => m.ganha).length} de ${q.medalhas.length}'),
          const SizedBox(height: LmTokens.space4),
          LmGrade(
            colunas: colunas,
            espaco: LmTokens.space4,
            children: [
              for (final m in q.medalhas)
                MedalhaCard(
                  key: ValueKey(m.codigo),
                  medalha: m,
                  escolhida: m == medalha,
                  aoTocar: () => setState(() => _medalha = m.codigo),
                ),
            ],
          ),
          const SizedBox(height: LmTokens.space4),
          LmCard(
            larguraDaBorda: 1,
            raio: LmTokens.radiusLg,
            padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space4),
            child: Semantics(liveRegion: true, child: Text(textos.medalha(medalha, agora), style: t.bodyMedium)),
          ),
          const SizedBox(height: LmTokens.spacePx18),
          _titulo('Chefes vencidos', '${q.chefes.length} de ${q.totalDeChefes}'),
          const SizedBox(height: LmTokens.space4),
          LmGrade(
            colunas: colunas,
            espaco: LmTokens.space4,
            children: [
              for (var i = 0; i < q.totalDeChefes; i++)
                ChefeVencidoCard(chefe: q.chefes.elementAtOrNull(i), faixa: faixa, posicao: i),
            ],
          ),
          const SizedBox(height: LmTokens.spacePx18),
          _titulo('Seus recordes'),
          const SizedBox(height: LmTokens.space4),
          LmGrade(
            colunas: context.letraGrande ? 1 : 2,
            espaco: LmTokens.space4,
            children: [
              _recorde('Melhor semana', q.melhorSemana == null ? null : TextosConquistas.estrelas(q.melhorSemana!)),
              _recorde('Mês com mais missões', q.melhorMes == null ? null : TextosConquistas.melhorMes(q.melhorMes!)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _titulo(String texto, [String? contagem]) {
    final t = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: LmTokens.space6,
      children: [
        Semantics(header: true, child: Text(texto, style: t.titleMedium)),
        if (contagem != null) Text(contagem, style: t.bodyMedium?.copyWith(color: context.cores.textoSuave)),
      ],
    );
  }

  Widget _etiqueta(String texto, Color fundo, Color frente) => Container(
    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space2),
    decoration: BoxDecoration(
      color: fundo,
      borderRadius: BorderRadius.circular(LmTokens.radiusPill),
      border: context.cores.bordaDeContraste,
    ),
    child: Text(texto, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: frente)),
  );

  Widget _recado(RecadoDoGuardiao r, Faixa faixa, DateTime agora) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final de = r.de;
    return MergeSemantics(
      child: LmCard(
        cor: c.ouroMaisSuave,
        larguraDaBorda: 0,
        corDaBorda: c.altoContraste ? c.borda : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: LmTokens.space6,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: faixa == Faixa.kid ? LmTokens.rewardCoin : LmTokens.teenMint,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  de == null || de.isEmpty ? '!' : de.characters.first,
                  // O círculo não cresce.
                  textScaler: TextScaler.noScaling,
                  style: t.titleSmall?.copyWith(
                    fontSize: LmTokens.fontSizeXl,
                    color: context.temaEscuro ? c.sobreAcao : LmTokens.heroFaiscaOutline,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: LmTokens.space1,
                children: [
                  Text(TextosConquistas.recado(r, agora), style: t.labelMedium?.copyWith(color: c.textoOuro)),
                  Text(r.texto, style: t.bodyLarge?.copyWith(height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recorde(String nome, String? valor) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$nome: ${valor ?? 'ainda não tem'}',
      excludeSemantics: true,
      child: LmCard(
        larguraDaBorda: 1,
        raio: LmTokens.radiusXl,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: LmTokens.spacePx2,
          children: [
            Text(nome, style: t.bodySmall),
            Text(valor ?? '—', style: t.titleMedium),
          ],
        ),
      ),
    );
  }
}
