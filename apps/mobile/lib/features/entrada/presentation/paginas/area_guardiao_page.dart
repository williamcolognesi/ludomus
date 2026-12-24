import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/erros/falha.dart';
import '../../../../core/router/rotas.dart';
import '../../../../core/sessao/aparelho.dart';
import '../../../../core/ui/components/componentes.dart';
import '../entrada_providers.dart';
import '../widgets/aviso_de_erro.dart';
import '../widgets/pagina_de_entrada.dart';

/// Área do Guardião. Por enquanto só conecta o celular do jogador com o código
/// do painel (US-E04).
/// TODO(US-E04): ler o QR code com a câmera.
/// TODO(US-E05): entrar com e-mail e PIN do Guardião.
class AreaGuardiaoPage extends ConsumerStatefulWidget {
  const AreaGuardiaoPage({super.key});

  @override
  ConsumerState<AreaGuardiaoPage> createState() => _AreaGuardiaoPageState();
}

class _AreaGuardiaoPageState extends ConsumerState<AreaGuardiaoPage> {
  final _codigo = TextEditingController();
  bool _ocupado = false;
  String? _erro;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _conectar() async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final aparelho = await ref.read(conectarCelularProvider).call(_codigo.text);
      await ref.read(aparelhoProvider.notifier).conectar(aparelho);
      if (mounted) context.go(Rotas.celularConectado);
    } on Falha catch (f) {
      if (mounted) setState(() => _erro = f.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aparelho = ref.watch(aparelhoProvider);
    return PaginaDeEntrada(
      voltarPara: aparelho == null ? Rotas.inicio : Rotas.quemVaiJogar,
      filhos: [
        const SizedBox(height: LmTokens.space8),
        Builder(
          builder: (context) => Semantics(
            header: true,
            child: Text('Área do Guardião', style: Theme.of(context).textTheme.headlineSmall),
          ),
        ),
        const SizedBox(height: LmTokens.space8),
        if (aparelho == null || _ocupado) _formulario() else _jaConectado(aparelho),
      ],
    );
  }

  Widget _formulario() => Builder(
    builder: (context) {
      final t = Theme.of(context).textTheme;
      return LmCard(
        padding: const EdgeInsets.all(LmTokens.space8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Celular do jogador', style: t.titleMedium),
            const SizedBox(height: LmTokens.space3),
            Text(
              'No painel web, toque em Conectar celular e digite aqui o código. '
              'Ele vale 10 minutos e uma vez só.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: LmTokens.space8),
            // Nó próprio: sem isto, o leitor de tela junta o cartão inteiro ao campo.
            Semantics(
              container: true,
              child: TextField(
                controller: _codigo,
                enabled: !_ocupado,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 \-]')),
                  LengthLimitingTextInputFormatter(10),
                ],
                onSubmitted: (_) => _conectar(),
                style: t.titleLarge?.copyWith(letterSpacing: 4),
                decoration: InputDecoration(
                  labelText: 'Código do painel',
                  border: const OutlineInputBorder(),
                  enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: context.cores.textoSuave)),
                ),
              ),
            ),
            AvisoDeErro(_erro),
            const SizedBox(height: LmTokens.space8),
            FilledButton(
              onPressed: _ocupado ? null : _conectar,
              child: Text(_ocupado ? 'Conectando...' : 'Conectar celular'),
            ),
            const SizedBox(height: LmTokens.space7),
            Text(
              'O jogador não tem e-mail nem senha no app. Guardamos só o nome e a faixa de idade.',
              style: t.bodyMedium?.copyWith(color: context.cores.textoSuave),
            ),
          ],
        ),
      );
    },
  );

  Widget _jaConectado(Aparelho aparelho) => Builder(
    builder: (context) => LmCard(
      padding: const EdgeInsets.all(LmTokens.space8),
      child: Text(
        'Este celular já está conectado: ${aparelho.guildaNome}.\n\n'
        'Confirmar missões por aqui chega em breve. Por enquanto, use o painel web.',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ),
  );
}
