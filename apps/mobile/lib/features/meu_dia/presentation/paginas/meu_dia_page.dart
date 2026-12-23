import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../meu_dia_providers.dart';
import '../textos_meu_dia.dart';
import '../widgets/cabecalho_meu_dia.dart';
import '../widgets/chefe_card.dart';
import '../widgets/estado_especial_card.dart';
import '../widgets/heroi_card.dart';
import '../widgets/icone_missao.dart';
import '../widgets/missao_atual_card.dart';
import '../widgets/periodos_tabs.dart';

/// Tela Meu dia: uma tela só, que muda conforme o estado do dia
/// (normal, esperando ajuda, dia livre, chefe derrotado, semana de descanso).
class MeuDiaPage extends ConsumerStatefulWidget {
  const MeuDiaPage({super.key});

  @override
  ConsumerState<MeuDiaPage> createState() => _MeuDiaPageState();
}

class _MeuDiaPageState extends ConsumerState<MeuDiaPage> {
  late Periodo _periodo = _periodoAgora();
  bool _ocupado = false;

  static Periodo _periodoAgora() {
    final hora = agoraEmBrasilia().hour;
    if (hora < 12) return Periodo.manha;
    if (hora < 18) return Periodo.tarde;
    return Periodo.noite;
  }

  Future<void> _executar(Future<void> Function() acao) async {
    setState(() => _ocupado = true);
    try {
      await acao();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não deu certo agora. Tente de novo.')),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _emBreve(String o) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$o chega em breve.')));

  @override
  Widget build(BuildContext context) {
    final dia = ref.watch(meuDiaProvider);
    return Scaffold(
      body: SafeArea(
        child: dia.when(
          data: _conteudo,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(LmTokens.space9),
              child: EstadoEspecialCard(
                icone: Icons.wifi_off_rounded,
                titulo: 'Não conseguimos abrir o seu dia',
                texto: 'Confira a internet e tente de novo.',
                acao: 'Tentar de novo',
                aoAgir: () => ref.invalidate(meuDiaProvider),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        // No alto contraste, o menu e a página têm o mesmo fundo: a linha separa.
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: context.cores.altoContraste
              ? Border(top: BorderSide(color: context.cores.borda, width: context.cores.larguraBorda))
              : null,
        ),
        child: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (i) {
            if (i != 0) _emBreve(const ['Hoje', 'Herói', 'Loja', 'Conquistas'][i]);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.calendar_today_outlined), label: 'Hoje'),
            NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'Herói'),
            NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), label: 'Loja'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), label: 'Conquistas'),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(Dia dia) {
    return RefreshIndicator(
      onRefresh: () => ref.refresh(meuDiaProvider.future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.space6, LmTokens.space8, LmTokens.space9),
        children: [
          CabecalhoMeuDia(
            data: dia.data,
            estrelas: dia.estrelas,
            moedas: dia.moedas,
            novidades: dia.novidades,
            aoAbrirNovidades: () => _emBreve('Novidades'),
            aoSair: () {
              // A rota volta sozinha para "Quem vai jogar?".
              ref.read(sessaoJogadorProvider.notifier).sair();
            },
          ),
          const SizedBox(height: LmTokens.space6),
          HeroiCard(dia: dia),
          const SizedBox(height: LmTokens.space6),
          ChefeCard(chefe: dia.chefe),
          const SizedBox(height: LmTokens.space8),
          ..._areaDasMissoes(dia),
        ],
      ),
    );
  }

  List<Widget> _areaDasMissoes(Dia dia) {
    final textos = TextosMeuDia(dia.faixa);

    switch (dia.estado) {
      case EstadoDoDia.diaLivre:
        return [
          EstadoEspecialCard(
            icone: Icons.wb_sunny_outlined,
            titulo: textos.diaLivreTitulo,
            texto: textos.diaLivreTexto,
          ),
        ];
      case EstadoDoDia.esperandoAjuda:
        final ajuda = dia.ajuda!;
        final missao = dia.missoes.firstWhere((m) => m.id == ajuda.missaoId);
        return <Widget>[
          EstadoEspecialCard(
            icone: Icons.back_hand_outlined,
            titulo: 'Esperando ajuda · ${missao.titulo}',
            texto: 'Parou na etapa ${ajuda.etapa}. O Guardião já foi avisado.',
            acao: textos.continuar,
            aoAgir: _ocupado ? null : () => _executar(ref.read(meuDiaProvider.notifier).retomar),
          ),
        ];
      case EstadoDoDia.normal:
        break;
    }

    final doPeriodo = dia.doPeriodo(_periodo);
    // Primeiro o que dá para fazer; depois o que está esperando o Guardião.
    final pendentes = [
      ...doPeriodo.where((m) => m.pendente),
      ...doPeriodo.where((m) => m.status == StatusMissao.esperandoGuardiao),
    ];
    final atual = pendentes.isEmpty ? null : pendentes.first;
    final resto = pendentes.skip(1).toList();

    return [
      PeriodosTabs(dia: dia, selecionado: _periodo, aoSelecionar: (p) => setState(() => _periodo = p)),
      const SizedBox(height: LmTokens.space6),
      if (atual == null)
        EstadoEspecialCard(
          icone: Icons.check_circle_outline_rounded,
          titulo: doPeriodo.isEmpty ? 'Nada para este período' : 'Tudo feito por aqui!',
          texto: doPeriodo.isEmpty ? 'Escolha outro período nas abas.' : 'Veja os outros períodos nas abas.',
        )
      else
        MissaoAtualCard(
          missao: atual,
          faixa: dia.faixa,
          periodo: _periodo,
          ocupado: _ocupado,
          aoComecar: () => _emBreve('A tarefa guiada'),
          aoJaFiz: () => _executar(() => ref.read(meuDiaProvider.notifier).concluir(atual.id)),
        ),
      if (resto.isNotEmpty) ...[
        const SizedBox(height: LmTokens.space6),
        LmCard(
          tracejada: true,
          aoTocar: () => _mostrarResto(resto, textos),
          child: Center(
            child: Text(
              '${textos.restoDoPeriodo(_periodo)} (${resto.length})',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ),
      ],
    ];
  }

  void _mostrarResto(List<Missao> missoes, TextosMeuDia textos) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(LmTokens.space8, 0, LmTokens.space8, LmTokens.space8),
          children: [
            for (final m in missoes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(iconeDaMissao(m.icone), color: context.cores.primariaEscura),
                title: Text(m.titulo, style: Theme.of(context).textTheme.titleSmall),
                subtitle: Text(textos.detalhes(m)),
                trailing: m.status == StatusMissao.esperandoGuardiao
                    ? const LmEtiqueta(texto: 'Esperando', tipo: LmEtiquetaTipo.espera)
                    : LmEtiqueta(texto: '+${m.moedas}', tipo: LmEtiquetaTipo.moeda),
              ),
          ],
        ),
      ),
    );
  }
}
