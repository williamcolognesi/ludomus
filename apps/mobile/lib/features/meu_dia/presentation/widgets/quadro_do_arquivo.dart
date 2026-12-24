import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/entidades/missao.dart';
import '../../domain/repositorios/captura_de_prova.dart';
import '../rascunho_da_prova.dart';
import '../textos_meu_dia.dart';
import 'moldura_da_prova.dart';

/// Quadro para tirar a foto ou gravar o áudio (US-J03). Verdadeiro se o jogador tocou em enviar;
/// o arquivo fica em [rascunho].
Future<bool> pedirArquivo(
  BuildContext context, {
  required Missao missao,
  required Faixa faixa,
  required RascunhoDaProva rascunho,
  required CapturaDeProva captura,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _QuadroDoArquivo(missao: missao, faixa: faixa, rascunho: rascunho, captura: captura),
    ) ??
    false;

class _QuadroDoArquivo extends StatefulWidget {
  const _QuadroDoArquivo({required this.missao, required this.faixa, required this.rascunho, required this.captura});

  final Missao missao;
  final Faixa faixa;
  final RascunhoDaProva rascunho;
  final CapturaDeProva captura;

  @override
  State<_QuadroDoArquivo> createState() => _QuadroDoArquivoState();
}

class _QuadroDoArquivoState extends State<_QuadroDoArquivo> {
  static const _limite = 60;

  bool _ocupado = false;
  bool _gravando = false;
  bool _tocando = false;
  int _segundos = 0;
  String? _erro;
  Timer? _relogio;
  late final AppLifecycleListener _ciclo;

  bool get _foto => widget.missao.prova == Prova.foto;
  RascunhoDaProva get _r => widget.rascunho;

  @override
  void initState() {
    super.initState();
    // Saiu do app gravando: guarda o que já tem.
    _ciclo = AppLifecycleListener(
      onHide: () {
        if (_gravando) unawaited(_terminar());
      },
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    _relogio?.cancel();
    if (_gravando) unawaited(widget.captura.cancelarAudio());
    if (_tocando) unawaited(widget.captura.pararDeOuvir());
    super.dispose();
  }

  Future<void> _fazer(Future<void> Function() acao) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await acao();
    } catch (e) {
      if (mounted) setState(() => _erro = (e is Falha ? e : const Falha.inesperada()).mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _tirarFoto() => _fazer(() async {
    final foto = await widget.captura.tirarFoto();
    // Voltou sem tirar: fica a que já tinha.
    if (foto != null) _r.arquivo = foto;
  });

  Future<void> _gravar() => _fazer(() async {
    await widget.captura.comecarAudio();
    if (!mounted) return widget.captura.cancelarAudio();
    _r.arquivo = null;
    _segundos = 0;
    _gravando = true;
    _relogio = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _segundos++);
      if (_segundos >= _limite) unawaited(_terminar());
    });
  });

  Future<void> _terminar() => _fazer(() async {
    _relogio?.cancel();
    _gravando = false;
    final Uint8List audio = await widget.captura.terminarAudio();
    _r
      ..arquivo = audio
      ..segundos = _segundos;
  });

  Future<void> _ouvir() async {
    if (_tocando) return widget.captura.pararDeOuvir();
    setState(() {
      _tocando = true;
      _erro = null;
    });
    try {
      await widget.captura.ouvir(_r.arquivo!);
    } on Falha catch (f) {
      if (mounted) setState(() => _erro = f.mensagem);
    } finally {
      if (mounted) setState(() => _tocando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = TextosMeuDia(widget.faixa);
    final t = Theme.of(context).textTheme;
    final pronto = _r.arquivo != null && !_gravando;
    return MolduraDaProva(
      missao: widget.missao,
      tipo: textos.tipoDaProva(widget.missao.prova),
      pedido: widget.missao.pedido ?? textos.pedidoPadrao(widget.missao.prova),
      aoEnviar: pronto && !_ocupado ? () => Navigator.pop(context, true) : null,
      corpo: [
        if (_foto) ...(pronto ? _fotoPronta() : [_BotaoDeFoto(aoTocar: _ocupado ? null : _tirarFoto)]),
        if (!_foto) ...(pronto ? _audioPronto() : [_gravador(t)]),
        if (_erro case final erro?)
          Padding(
            padding: const EdgeInsets.only(top: LmTokens.space4),
            child: Semantics(
              liveRegion: true,
              child: Text(erro, style: t.bodyMedium?.copyWith(color: context.cores.textoPerigo)),
            ),
          ),
        const SizedBox(height: LmTokens.space4),
        Text(textos.privacidadeDaProva(widget.missao.prova), style: t.bodySmall),
      ],
    );
  }

  Widget _refazer(String texto, VoidCallback acao) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      onPressed: _ocupado ? null : acao,
      style: TextButton.styleFrom(minimumSize: const Size(LmTokens.a11yMinTouch, LmTokens.a11yMinTouch)),
      child: Text(texto),
    ),
  );

  List<Widget> _fotoPronta() {
    final c = context.cores;
    return [
      Semantics(
        image: true,
        label: 'Foto tirada, pronta para enviar',
        excludeSemantics: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(LmTokens.radius2xl),
          child: Stack(
            alignment: Alignment.topRight,
            children: [
              Image.memory(
                _r.arquivo!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => Container(height: 150, color: c.primariaSuave),
              ),
              Padding(
                padding: const EdgeInsets.all(LmTokens.space5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.superficie,
                    borderRadius: BorderRadius.circular(LmTokens.radiusPill),
                    border: c.bordaDeContraste,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: LmTokens.space5, vertical: LmTokens.space2),
                    child: Text(
                      'Foto pronta',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c.primariaEscura),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      _refazer('Tirar de novo', _tirarFoto),
    ];
  }

  Widget _gravador(TextTheme t) => Column(
    children: [
      const SizedBox(height: LmTokens.space5),
      _BotaoRedondo(
        rotulo: _gravando ? 'Parar de gravar' : 'Gravar áudio',
        icone: _gravando ? LmIcones.parar : LmIcones.microfone,
        tamanho: 84,
        comHalo: true,
        aoTocar: _ocupado ? null : (_gravando ? _terminar : _gravar),
      ),
      const SizedBox(height: LmTokens.space9),
      Text(
        _gravando ? 'Gravando ${_tempo(_segundos)} · toque para parar' : 'Toque para gravar',
        textAlign: TextAlign.center,
        style: t.titleSmall,
      ),
    ],
  );

  List<Widget> _audioPronto() {
    final c = context.cores;
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: LmTokens.space7, vertical: LmTokens.space6),
        decoration: BoxDecoration(
          color: c.primariaSuave,
          borderRadius: BorderRadius.circular(LmTokens.radiusCard),
          border: c.bordaDeContraste,
        ),
        child: Row(
          spacing: LmTokens.space6,
          children: [
            _BotaoRedondo(
              rotulo: _tocando ? 'Parar de ouvir' : 'Ouvir gravação',
              icone: _tocando ? LmIcones.parar : LmIcones.comecar,
              tamanho: LmTokens.a11yMinTouch,
              aoTocar: _ouvir,
            ),
            const Expanded(child: ExcludeSemantics(child: _Ondas())),
            Text(
              _tempo(_r.segundos),
              semanticsLabel: '${_r.segundos} segundos',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
      ),
      _refazer('Gravar de novo', _gravar),
    ];
  }

  static String _tempo(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

class _BotaoDeFoto extends StatelessWidget {
  const _BotaoDeFoto({required this.aoTocar});

  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final raio = BorderRadius.circular(LmTokens.radius2xl);
    return Semantics(
      button: true,
      enabled: aoTocar != null,
      child: Material(
        color: c.primariaSuave,
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(color: c.primaria, width: 2),
        ),
        child: InkWell(
          onTap: aoTocar,
          borderRadius: raio,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 150),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: LmTokens.space4,
              children: [
                LmIcone(LmIcones.camera, tamanho: 34, cor: c.primariaEscura),
                Text(
                  aoTocar == null ? 'Preparando a foto...' : 'Tirar foto',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c.primariaEscura),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoRedondo extends StatelessWidget {
  const _BotaoRedondo({
    required this.rotulo,
    required this.icone,
    required this.tamanho,
    required this.aoTocar,
    this.comHalo = false,
  });

  final String rotulo;
  final LmIcones icone;
  final double tamanho;
  final VoidCallback? aoTocar;
  final bool comHalo;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return Semantics(
      button: true,
      enabled: aoTocar != null,
      label: rotulo,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [if (comHalo) BoxShadow(color: c.primariaSuave, spreadRadius: LmTokens.space5)],
        ),
        child: Material(
          color: c.acao,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: aoTocar,
            child: SizedBox.square(
              dimension: tamanho,
              child: Center(
                child: LmIcone(icone, tamanho: tamanho * 0.42, cor: c.sobreAcao),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Desenho fixo, só para lembrar um áudio.
class _Ondas extends StatelessWidget {
  const _Ondas();

  static const _alturas = [8, 16, 24, 12, 20, 26, 14, 22, 10, 18, 24, 12, 16, 8, 20, 14];

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      spacing: LmTokens.space1,
      children: [
        for (final h in _alturas)
          Container(
            width: LmTokens.space2,
            height: h.toDouble(),
            decoration: BoxDecoration(
              color: context.cores.primaria,
              borderRadius: BorderRadius.circular(LmTokens.radiusPill),
            ),
          ),
      ],
    ),
  );
}
