import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/barra_do_jogo.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/router/tela_de_aba.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/entidades/diario.dart';
import '../diario_providers.dart';
import '../textos_diario.dart';
import '../widgets/calendario_do_mes.dart';
import '../widgets/missao_do_diario_card.dart';

/// Meu diário (US-J08): o mês com um pontinho por missão feita, sem X em dia vazio.
class DiarioPage extends ConsumerStatefulWidget {
  const DiarioPage({super.key});

  @override
  ConsumerState<DiarioPage> createState() => _DiarioPageState();
}

class _DiarioPageState extends ConsumerState<DiarioPage> {
  /// Nulo é o mês atual, mesmo se ele virar com a tela aberta.
  DateTime? _mes;

  /// Nulo até o jogador tocar num: vale o dia em que o mês abre.
  DateTime? _escolhido;

  /// O último mês que chegou: segura as setas enquanto o outro carrega.
  Diario? _ultimo;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: () => ref.invalidate(diarioProvider));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _atualizar() async {
    try {
      ref.invalidate(diarioProvider);
      await ref.read(diarioProvider(_mes).future);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Não deu para atualizar. Confira a internet e tente de novo.')));
    }
  }

  void _irPara(DateTime mes) {
    final hoje = _ultimo!.hoje;
    setState(() {
      _mes = mes.year == hoje.year && mes.month == hoje.month ? null : mes;
      _escolhido = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final valor = ref.watch(diarioProvider(_mes));
    _ultimo = valor.value ?? _ultimo;
    return TelaDeAba(
      aba: AbaDoJogo.hoje,
      // Depois do primeiro, trocar de mês não troca a tela toda.
      valor: _ultimo == null ? valor : AsyncData(_ultimo!),
      conteudo: (ultimo) => _conteudo(ultimo, valor),
      tituloDoErro: 'Não conseguimos abrir seu diário',
      aoTentar: () => ref.invalidate(diarioProvider),
    );
  }

  Widget _conteudo(Diario ultimo, AsyncValue<Diario> valor) {
    final t = Theme.of(context).textTheme;
    final mes = valor.value?.mes ?? _mes ?? ultimo.hoje;
    // Enquanto carrega, as setas já valem para o mês pedido.
    final setas = Diario(
      mes: mes,
      hoje: ultimo.hoje,
      primeiroMes: ultimo.primeiroMes,
      estrelas: 0,
      feitas: 0,
      dias: const {},
    );
    final anterior = setas.mesAnterior;
    final seguinte = setas.mesSeguinte;

    return RefreshIndicator(
      onRefresh: _atualizar,
      child: ListView(
        padding: const EdgeInsets.only(top: LmTokens.space7, bottom: LmTokens.space8),
        children: [
          Padding(
            padding: _lados,
            child: Column(
              spacing: LmTokens.space3,
              children: [
                Row(
                  spacing: LmTokens.space5,
                  children: [
                    LmBotaoRedondo(
                      icone: LmIcones.voltar,
                      rotulo: 'Voltar para hoje',
                      aoTocar: () => context.go(Rotas.meuDia),
                      tamanho: 40,
                      tamanhoDoIcone: 20,
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('Meu diário', style: t.titleLarge?.copyWith(fontWeight: LmTokens.weightBlack)),
                      ),
                    ),
                  ],
                ),
                LmSetas(
                  anterior: 'Mês anterior',
                  seguinte: 'Mês seguinte',
                  aoVoltar: anterior == null ? null : () => _irPara(anterior),
                  aoAvancar: seguinte == null ? null : () => _irPara(seguinte),
                  periodo: Text(
                    TextosDiario.mes(mes),
                    textAlign: TextAlign.center,
                    style: t.titleSmall?.copyWith(
                      fontSize: t.titleSmall!.fontSize! * LmTokens.fontSizeXl / LmTokens.fontSizeLg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: LmTokens.space3),
          ...switch (valor) {
            AsyncValue(:final value?) => _doMes(value),
            AsyncError() => [
              Padding(
                padding: _lados,
                child: EstadoEspecialCard(
                  icone: const Icon(Icons.wifi_off_rounded),
                  titulo: 'Não conseguimos abrir este mês',
                  texto: 'Confira a internet e tente de novo.',
                  acao: 'Tentar de novo',
                  aoAgir: () => ref.invalidate(diarioProvider(_mes)),
                ),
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
    );
  }

  static const _lados = EdgeInsets.symmetric(horizontal: LmTokens.space8);

  List<Widget> _doMes(Diario d) {
    final t = Theme.of(context).textTheme;
    final c = context.cores;
    final textos = TextosDiario(ref.watch(faixaAtivaProvider));
    final escolhido = _escolhido;
    // Se o mês virou, o dia escolhido era do outro.
    final dia = escolhido != null && escolhido.year == d.mes.year && escolhido.month == d.mes.month
        ? escolhido.day
        : d.diaInicial;
    final etiqueta = TextosDiario.etiqueta(d, dia);
    return [
      Padding(
        padding: _lados,
        child: LmGrade(
          colunas: context.letraGrande ? 1 : 2,
          espaco: LmTokens.space4,
          children: [
            _total(const LmEstrela(tamanho: 22), d.estrelas, TextosDiario.estrelas(d.estrelas), c.ouroMaisSuave),
            _total(
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.primaria, shape: BoxShape.circle),
                child: LmIcone(LmIcones.feito, tamanho: 14, cor: c.sobrePrimaria),
              ),
              d.feitas,
              TextosDiario.missoesFeitas(d.feitas),
              textos.faixa == Faixa.kid ? c.sucessoSuave : c.primariaSuave,
            ),
          ],
        ),
      ),
      const SizedBox(height: LmTokens.space5),
      CalendarioDoMes(diario: d, escolhido: dia, aoEscolher: (dia) => setState(() => _escolhido = d.data(dia))),
      const SizedBox(height: LmTokens.space5),
      Padding(
        padding: _lados,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: LmTokens.space4,
              runSpacing: LmTokens.space2,
              children: [
                Semantics(header: true, child: Text(TextosDiario.titulo(d, dia), style: t.titleMedium)),
                if (etiqueta != null) _etiqueta(etiqueta, estrela: d.doDia(dia).estrela),
              ],
            ),
            const SizedBox(height: LmTokens.spacePx2),
            Semantics(
              liveRegion: true,
              child: Text(TextosDiario.resumo(d, dia), style: t.bodyMedium?.copyWith(color: c.textoSuave)),
            ),
            const SizedBox(height: LmTokens.space3),
            for (final m in d.doDia(dia).missoes)
              Padding(
                padding: const EdgeInsets.only(bottom: LmTokens.space1),
                child: MissaoDoDiarioCard(missao: m, situacao: textos.situacao(m.situacao)),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _total(Widget icone, int numero, String nome, Color fundo) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: LmCard(
        cor: fundo,
        larguraDaBorda: 0,
        corDaBorda: c.altoContraste ? c.borda : Colors.transparent,
        raio: LmTokens.radiusXl,
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.spacePx5),
        child: Row(
          spacing: LmTokens.space4,
          children: [
            icone,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$numero', style: t.titleMedium?.copyWith(height: 1.1)),
                  Text(nome, style: t.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _etiqueta(String texto, {required bool estrela}) {
    final c = context.cores;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space1),
      decoration: BoxDecoration(
        color: estrela ? c.ouroSuave : (c.altoContraste ? c.superficie : c.borda),
        borderRadius: BorderRadius.circular(LmTokens.radiusPill),
        border: c.bordaDeContraste,
      ),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: estrela ? c.textoOuro : c.textoSuave),
      ),
    );
  }
}
