import 'package:flutter/material.dart';

import '../../../../core/ui/components/componentes.dart';
import '../../../../core/ui/theme/ludomus_theme.dart';

/// Botão "Mais", ao lado das abas: sugerir missão, minhas ideias, combinados e meu diário.
class BotaoMais extends StatelessWidget {
  const BotaoMais({super.key, required this.aoEscolher});

  /// Recebe o nome da opção escolhida.
  final ValueChanged<String> aoEscolher;

  static const sugerir = 'Sugerir missão';
  static const ideias = 'Minhas ideias';
  static const diario = 'Meu diário';

  static const _opcoes = [
    (LmIcones.sugerir, sugerir),
    (LmIcones.ideias, ideias),
    (LmIcones.combinados, 'Combinados da guilda'),
    (LmIcones.diario, diario),
  ];

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Mais: sugerir missão, minhas ideias, combinados da guilda e meu diário',
    onTap: () => _abrir(context),
    excludeSemantics: true,
    child: LmCard(
      raio: LmTokens.radiusLg,
      larguraDaBorda: 1,
      padding: EdgeInsets.zero,
      aoTocar: () => _abrir(context),
      child: ConstrainedBox(
        // 54 x 44 já com a borda de 1.
        constraints: const BoxConstraints(minWidth: 52, minHeight: LmTokens.a11yMinTouch - 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            LmIcone(LmIcones.mais, tamanho: 18, cor: context.cores.texto),
            Text('Mais', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    ),
  );

  Future<void> _abrir(BuildContext context) async {
    final escolha = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _QuadroMais(),
    );
    if (escolha != null) aoEscolher(escolha);
  }
}

class _QuadroMais extends StatelessWidget {
  const _QuadroMais();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final colunas = context.letraGrande ? 1 : 2;
    const opcoes = BotaoMais._opcoes;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(LmTokens.space8, 0, LmTokens.space8, LmTokens.space8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Mais',
                style: t.titleLarge?.apply(fontSizeFactor: LmTokens.fontSize3xl / LmTokens.fontSize4xl),
              ),
            ),
            const SizedBox(height: LmTokens.space6),
            for (var i = 0; i < opcoes.length; i += colunas)
              Padding(
                padding: const EdgeInsets.only(bottom: LmTokens.space5),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: LmTokens.space5,
                    children: [for (final o in opcoes.skip(i).take(colunas)) Expanded(child: _Opcao(o.$1, o.$2))],
                  ),
                ),
              ),
            const SizedBox(height: LmTokens.space2),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), textStyle: t.titleSmall),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao(this.icone, this.nome);

  final LmIcones icone;
  final String nome;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: LmCard(
          cor: c.primariaMaisSuave,
          larguraDaBorda: 1,
          padding: const EdgeInsets.all(LmTokens.space4),
          aoTocar: () => Navigator.pop(context, nome),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 78),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LmIcone(icone, tamanho: 30, cor: c.primariaEscura),
                const SizedBox(height: LmTokens.space4),
                Text(nome, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
