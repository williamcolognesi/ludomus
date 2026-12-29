import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/tempo/fuso.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/dia.dart';
import '../../domain/entidades/missao.dart';
import '../meu_dia_providers.dart';
import '../textos_meu_dia.dart';
import '../widgets/botao_mais.dart';
import '../widgets/cabecalho_meu_dia.dart';
import '../widgets/chefe_card.dart';
import '../widgets/estado_especial_card.dart';
import '../widgets/heroi_card.dart';
import '../widgets/missao_atual_card.dart';
import '../widgets/mudar_ordem_link.dart';
import '../rascunho_da_prova.dart';
import '../widgets/envio_falhou.dart';
import '../widgets/periodos_tabs.dart';
import '../widgets/quadro_da_frase.dart';
import '../widgets/quadro_do_arquivo.dart';
import '../widgets/resto_do_periodo.dart';

/// Tela Meu dia: uma tela só, que muda conforme o estado do dia
/// (normal, esperando ajuda, dia livre, só missão sem pressa, chefe derrotado, semana de descanso).
class MeuDiaPage extends ConsumerStatefulWidget {
  const MeuDiaPage({super.key});

  @override
  ConsumerState<MeuDiaPage> createState() => _MeuDiaPageState();
}

class _MeuDiaPageState extends ConsumerState<MeuDiaPage> {
  bool _ocupado = false;

  /// Eu escolho: a missão em que o jogador tocou em "Escolher outra".
  String? _trocandoEscolha;

  /// Um por missão e, no Eu escolho, por opção: a foto de uma nunca vai na outra.
  final _rascunhos = <(String, int?), RascunhoDaProva>{};
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // O Guardião pode ter aprovado ou mudado algo, ou o dia virou, com o app fechado.
    unawaited(ref.read(capturaDeProvaProvider).apagarSobras());
    _ciclo = AppLifecycleListener(onResume: () => ref.invalidate(meuDiaProvider));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    for (final r in _rascunhos.values) {
      r.dispose();
    }
    super.dispose();
  }

  static Periodo _periodoAgora() {
    final hora = agoraEmBrasilia().hour;
    if (hora < 12) return Periodo.manha;
    if (hora < 18) return Periodo.tarde;
    return Periodo.noite;
  }

  Future<void> _atualizar() async {
    try {
      ref.invalidate(meuDiaProvider);
      await ref.read(meuDiaProvider.future);
    } catch (e) {
      if (mounted) _avisarErro(e);
    }
  }

  void _avisarErro(Object e) {
    final texto = e is Falha ? e.mensagem : 'Não deu certo agora. Tente de novo.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Devolve se deu certo.
  Future<bool> _executar(Future<void> Function() acao) async {
    setState(() => _ocupado = true);
    try {
      await acao();
      return true;
    } catch (e) {
      if (mounted) _avisarErro(e);
      return false;
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _comecar(Dia dia, Missao m) {
    if (dia.ajuda?.missaoId == m.id) {
      _executar(ref.read(meuDiaProvider.notifier).retomar);
    } else {
      _emBreve('A missão passo a passo');
    }
  }

  Future<void> _escolher(Missao m, int opcao) async {
    // Tocar na que já estava escolhida só fecha as opções.
    final deuCerto = m.escolha == opcao || await _executar(() => ref.read(meuDiaProvider.notifier).escolher(m, opcao));
    if (deuCerto && mounted) setState(() => _trocandoEscolha = null);
  }

  Future<void> _jaFiz(Dia dia, Missao m) async {
    if (m.prova == Prova.nenhuma) {
      await _executar(() => ref.read(meuDiaProvider.notifier).concluir(m));
      return;
    }
    final rascunho = _rascunhos[(m.id, m.escolha)] ??= RascunhoDaProva();
    if (m.prova == Prova.frase) {
      final frase = await pedirFrase(context, missao: m, faixa: dia.faixa, rascunho: rascunho.frase);
      if (frase == null || !mounted) return;
      final deuCerto = await _executar(() => ref.read(meuDiaProvider.notifier).concluir(m, frase: frase));
      if (deuCerto && mounted) rascunho.limpar();
      return;
    }
    final enviar = await pedirArquivo(
      context,
      missao: m,
      faixa: dia.faixa,
      rascunho: rascunho,
      captura: ref.read(capturaDeProvaProvider),
    );
    if (enviar && mounted) await _enviarArquivo(m, rascunho);
  }

  /// Erros em que mandar o mesmo arquivo de novo pode resolver.
  static const _valeTentarDeNovo = {'sem_internet', 'envio_recusado', 'prova_nao_encontrada', 'erro_interno'};

  Future<void> _enviarArquivo(Missao m, RascunhoDaProva rascunho) async {
    final avisos = ScaffoldMessenger.of(context);
    setState(() => _ocupado = true);
    try {
      while (true) {
        avisos.showSnackBar(const SnackBar(content: Text('Enviando ao Guardião...'), duration: Duration(minutes: 2)));
        try {
          await ref.read(meuDiaProvider.notifier).concluir(m, arquivo: rascunho.arquivo);
          avisos.removeCurrentSnackBar();
          if (mounted) rascunho.limpar();
          return;
        } catch (e) {
          avisos.removeCurrentSnackBar();
          if (!mounted) return;
          if (e is Falha && !_valeTentarDeNovo.contains(e.chave)) return _avisarErro(e);
          final deNovo = await mostrarEnvioFalhou(context, m);
          if (!deNovo || !mounted) return;
        }
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _emBreve(String o) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$o chega em breve.')));

  @override
  Widget build(BuildContext context) {
    final dia = ref.watch(meuDiaProvider);
    final jogadorId = ref.watch(sessaoJogadorProvider.select((j) => j?.id));
    return Scaffold(
      body: SafeArea(
        child: dia.when(
          // Se atualizar falhar, o dia deste jogador continua na tela. O de outro, nunca.
          skipError: dia.value?.jogadorId == jogadorId,
          data: _conteudo,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(LmTokens.space9),
              child: EstadoEspecialCard(
                icone: const Icon(Icons.wifi_off_rounded),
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
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: context.cores.borda, width: context.cores.larguraBorda),
          ),
        ),
        child: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (i) {
            if (i != 0) _emBreve(const ['Hoje', 'Herói', 'Loja', 'Conquistas'][i]);
          },
          destinations: const [
            NavigationDestination(icon: LmIcone(LmIcones.hoje), label: 'Hoje'),
            NavigationDestination(icon: LmIcone(LmIcones.heroi), label: 'Herói'),
            NavigationDestination(icon: LmIcone(LmIcones.loja), label: 'Loja'),
            NavigationDestination(icon: LmIcone(LmIcones.conquistas), label: 'Conquistas'),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(Dia dia) {
    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, LmTokens.space4, LmTokens.space8, LmTokens.space8),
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
          const SizedBox(height: LmTokens.space2),
          HeroiCard(dia: dia),
          const SizedBox(height: LmTokens.space5),
          ChefeCard(chefe: dia.chefe, faixa: dia.faixa),
          const SizedBox(height: LmTokens.space6),
          ..._areaDasMissoes(dia),
        ],
      ),
    );
  }

  List<Widget> _areaDasMissoes(Dia dia) {
    final textos = TextosMeuDia(dia.faixa);

    final agenda = [
      if (dia.agenda.isNotEmpty) ...[const SizedBox(height: LmTokens.space5), AgendaDaEscola(agenda: dia.agenda)],
    ];

    if (dia.missoes.isEmpty) {
      return [
        EstadoEspecialCard(
          icone: const LmIcone(LmIcones.noite, tamanho: 28),
          titulo: textos.diaLivreTitulo,
          texto: textos.diaLivreTexto,
          acao: 'Sugerir uma missão',
          aoAgir: () => _emBreve('Sugerir missão'),
        ),
        ...agenda,
      ];
    }

    if (dia.soFicouDeAntes) {
      return [
        for (final (i, m) in dia.missoes.indexed) ...[
          if (i > 0) const SizedBox(height: LmTokens.space5),
          MissaoSemPressaCard(
            missao: m,
            faixa: dia.faixa,
            ajuda: dia.ajuda?.missaoId == m.id ? dia.ajuda : null,
            ocupado: _ocupado,
            aoComecar: () => _comecar(dia, m),
            aoJaFiz: () => _jaFiz(dia, m),
            trocando: _trocandoEscolha == m.id,
            aoEscolher: (opcao) => _escolher(m, opcao),
            aoTrocar: () => setState(() => _trocandoEscolha = m.id),
          ),
        ],
        ...agenda,
      ];
    }

    // Fixa a aba na primeira vez: terminar a última missão da manhã não troca de aba sozinho.
    final abasEscolhidas = ref.read(abasEscolhidasProvider);
    final chave = (dia.jogadorId, DateUtils.dateOnly(dia.data));
    final periodo = abasEscolhidas[chave] ??= dia.periodoPendente ?? _periodoAgora();
    final doPeriodo = dia.doPeriodo(periodo);
    final atual = doPeriodo.where((m) => m.pendente).firstOrNull;
    final resto = doPeriodo.where((m) => m != atual).toList();
    final ajuda = dia.ajuda?.missaoId == atual?.id ? dia.ajuda : null;
    final abas = PeriodosTabs(
      dia: dia,
      selecionado: periodo,
      aoSelecionar: (p) => setState(() => abasEscolhidas[chave] = p),
    );
    final mais = BotaoMais(aoEscolher: _emBreve);

    return [
      if (context.letraGrande) ...[
        abas,
        const SizedBox(height: LmTokens.space4),
        mais,
      ] else
        Row(
          children: [
            Expanded(child: abas),
            const SizedBox(width: LmTokens.space4),
            mais,
          ],
        ),
      const SizedBox(height: LmTokens.space5),
      if (atual == null)
        PeriodoSemMissaoCard(
          feito: doPeriodo.isNotEmpty,
          texto: doPeriodo.isEmpty ? 'Nenhuma missão neste período.' : textos.tudoFeito(periodo),
        )
      else
        MissaoAtualCard(
          missao: atual,
          faixa: dia.faixa,
          periodo: periodo,
          ajuda: ajuda,
          ocupado: _ocupado,
          aoComecar: () => _comecar(dia, atual),
          aoJaFiz: () => _jaFiz(dia, atual),
          trocando: _trocandoEscolha == atual.id,
          aoEscolher: (opcao) => _escolher(atual, opcao),
          aoTrocar: () => setState(() => _trocandoEscolha = atual.id),
        ),
      if (dia.podeMudarOrdem(periodo)) ...[
        const SizedBox(height: LmTokens.space4),
        MudarOrdemLink(
          texto: textos.mudarOrdem(periodo),
          aoTocar: _ocupado ? null : () => context.go(Rotas.ordem(periodo.name)),
        ),
      ],
      if (resto.isNotEmpty || dia.agenda.isNotEmpty) ...[
        const SizedBox(height: LmTokens.space5),
        // A chave fecha a lista ao trocar de aba.
        RestoDoPeriodo(key: ValueKey(periodo), missoes: resto, agenda: dia.agenda, periodo: periodo, faixa: dia.faixa),
      ],
    ];
  }
}
