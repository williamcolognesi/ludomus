import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/sessao/sessao_jogador.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';
import '../../domain/casos_de_uso/casos_de_uso_ideias.dart';
import '../../domain/entidades/ideias.dart';
import '../ideias_providers.dart';
import '../textos_ideias.dart';

/// Sugerir missão (US-J08): formulário, enviada, ou 3 ideias já esperando.
class SugerirQuadro extends ConsumerStatefulWidget {
  const SugerirQuadro({super.key});

  @override
  ConsumerState<SugerirQuadro> createState() => _SugerirQuadroState();
}

class _SugerirQuadroState extends ConsumerState<SugerirQuadro> {
  final _titulo = TextEditingController();
  HabilidadeDaIdeia _habilidade = HabilidadeDaIdeia.values.first;
  QuandoFazer _quando = QuandoFazer.hoje;
  bool _enviando = false;
  bool _enviada = false;
  String? _erro;

  @override
  void dispose() {
    _titulo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await ref
          .read(ideiasProvider.notifier)
          .sugerir(NovaIdeia(titulo: _titulo.text, habilidade: _habilidade, quando: _quando));
      if (mounted) setState(() => _enviada = true);
    } catch (e) {
      // O quadro cobre os avisos de baixo: o erro aparece aqui, e o que foi escrito continua.
      if (mounted) {
        setState(
          () => _erro = switch (e) {
            Falha(chave: 'sem_internet') => TextosIdeias.semInternet,
            Falha(:final mensagem) => mensagem,
            _ => const Falha.inesperada().mensagem,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final faixa = ref.watch(faixaAtivaProvider);
    final textos = TextosIdeias(faixa);
    // Fica sempre ouvindo: sem isto, a lista sairia da memória no meio do envio.
    final ideias = ref.watch(ideiasProvider);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(LmTokens.space8, 0, LmTokens.space8, LmTokens.space8),
          child: _enviada
              ? _recado(
                  icone: LmIcones.feito,
                  fundo: faixa == Faixa.kid ? c.sucessoSuave : c.primariaSuave,
                  frente: c.primaria,
                  titulo: textos.enviadaTitulo,
                  texto: textos.enviadaTexto,
                )
              : switch (ideias) {
                  AsyncValue(:final value?) when !value.podeSugerir => _recado(
                    icone: LmIcones.esperando,
                    fundo: c.ouroSuave,
                    frente: c.textoOuro,
                    titulo: textos.lotadoTitulo,
                    texto: textos.lotadoTexto,
                  ),
                  AsyncValue(:final value?) => _formulario(value, textos),
                  AsyncError() => EstadoEspecialCard(
                    icone: const Icon(Icons.wifi_off_rounded),
                    titulo: 'Não conseguimos abrir agora',
                    texto: 'Confira a internet e tente de novo.',
                    acao: 'Tentar de novo',
                    aoAgir: () => ref.invalidate(ideiasProvider),
                  ),
                  _ => const Padding(
                    padding: EdgeInsets.all(LmTokens.space9),
                    child: Center(heightFactor: 1, child: CircularProgressIndicator()),
                  ),
                },
        ),
      ),
    );
  }

  Widget _formulario(MinhasIdeias ideias, TextosIdeias textos) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final suave = t.bodyMedium?.copyWith(color: c.textoSuave);
    OutlineInputBorder borda(Color cor, double largura) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LmTokens.radiusLg),
      borderSide: BorderSide(color: cor, width: largura),
    );
    final cancelar = OutlinedButton(
      onPressed: () => context.pop(),
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
      child: const Text('Cancelar'),
    );
    final enviar = ValueListenableBuilder(
      valueListenable: _titulo,
      builder: (context, valor, _) => FilledButton(
        onPressed: _enviando || SugerirMissao.curto(valor.text) ? null : _enviar,
        style: FilledButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
        child: Text(
          _enviando
              ? 'Enviando...'
              : _erro == null
              ? 'Enviar ao Guardião'
              : 'Tentar de novo',
          textAlign: TextAlign.center,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(textos.formularioTitulo, style: _tituloDoQuadro(t))),
        const SizedBox(height: LmTokens.space2),
        Text(textos.formularioTexto, style: suave),
        Align(alignment: Alignment.centerLeft, child: _link('Minhas ideias e respostas')),
        Text(TextosIdeias.vagas(ideias), style: t.bodySmall),
        const SizedBox(height: LmTokens.spacePx16),
        ExcludeSemantics(child: Text(textos.pergunta, style: t.labelLarge)),
        const SizedBox(height: LmTokens.space3),
        Semantics(
          container: true,
          label: textos.pergunta,
          child: ValueListenableBuilder(
            valueListenable: _titulo,
            builder: (context, valor, _) => TextField(
              controller: _titulo,
              enabled: !_enviando,
              maxLength: SugerirMissao.limiteDoTitulo,
              textCapitalization: TextCapitalization.sentences,
              style: t.bodyLarge,
              decoration: InputDecoration(
                hintText: textos.exemplo,
                helperText: valor.text.trim().isNotEmpty && SugerirMissao.curto(valor.text) ? TextosIdeias.curta : null,
                helperStyle: t.bodySmall,
                counterStyle: t.bodySmall,
                hintStyle: t.bodyLarge?.copyWith(color: c.textoSuave),
                enabledBorder: borda(c.textoSuave, 1),
                disabledBorder: borda(c.borda, 1),
                focusedBorder: borda(c.primariaEscura, 2),
              ),
            ),
          ),
        ),
        _grupo('Habilidade', [
          for (final h in HabilidadeDaIdeia.values)
            _escolha(
              textos.habilidade(h),
              h == _habilidade,
              () => setState(() => _habilidade = h),
              icone: textos.icone(h),
            ),
        ]),
        _grupo('Quando?', [
          for (final q in QuandoFazer.values)
            _escolha(TextosIdeias.quando(q), q == _quando, () => setState(() => _quando = q)),
        ]),
        if (_erro case final erro?) ...[
          const SizedBox(height: LmTokens.space5),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: LmTokens.space6, vertical: LmTokens.space5),
              decoration: BoxDecoration(
                color: c.perigoSuave,
                borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                border: c.bordaDeContraste,
              ),
              child: Text(erro, style: t.bodyMedium?.copyWith(color: c.textoPerigo)),
            ),
          ),
        ],
        const SizedBox(height: LmTokens.spacePx18),
        if (context.letraGrande) ...[
          enviar,
          const SizedBox(height: LmTokens.space4),
          cancelar,
        ] else
          Row(
            spacing: LmTokens.space4,
            children: [
              Expanded(flex: 5, child: cancelar),
              Expanded(flex: 8, child: enviar),
            ],
          ),
      ],
    );
  }

  Widget _grupo(String nome, List<Widget> opcoes) => Padding(
    padding: const EdgeInsets.only(top: LmTokens.space4),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(nome, style: Theme.of(context).textTheme.labelLarge),
          Wrap(spacing: LmTokens.space3, children: opcoes),
        ],
      ),
    ),
  );

  Widget _escolha(String texto, bool escolhida, VoidCallback aoTocar, {LmIcones? icone}) => LmEscolha(
    texto: texto,
    icone: icone,
    escolhida: escolhida,
    aoTocar: aoTocar,
    fundo: context.cores.texto,
    frente: context.cores.superficie,
    comBorda: true,
  );

  static TextStyle? _tituloDoQuadro(TextTheme t) =>
      t.titleLarge?.apply(fontSizeFactor: LmTokens.fontSize3xl / LmTokens.fontSize4xl);

  Widget _link(String texto) => TextButton(
    onPressed: () => context.go(Rotas.ideias),
    style: TextButton.styleFrom(
      minimumSize: const Size(0, LmTokens.a11yMinTouch),
      padding: EdgeInsets.zero,
      foregroundColor: context.cores.primariaEscura,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: Text('$texto ›', semanticsLabel: texto),
  );

  /// Enviada, ou sem vaga.
  Widget _recado({
    required LmIcones icone,
    required Color fundo,
    required Color frente,
    required String titulo,
    required String texto,
  }) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LmTokens.space5),
        Center(
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fundo, shape: BoxShape.circle, border: c.bordaDeContraste),
            child: LmIcone(icone, tamanho: 30, cor: frente),
          ),
        ),
        const SizedBox(height: LmTokens.space6),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(titulo, textAlign: TextAlign.center, style: _tituloDoQuadro(t)),
        ),
        const SizedBox(height: LmTokens.space2),
        Text(
          texto,
          textAlign: TextAlign.center,
          style: t.bodyMedium?.copyWith(color: c.textoSuave),
        ),
        Center(child: _link('Ver minhas ideias')),
        const SizedBox(height: LmTokens.space4),
        FilledButton(
          onPressed: () => context.pop(),
          style: FilledButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
