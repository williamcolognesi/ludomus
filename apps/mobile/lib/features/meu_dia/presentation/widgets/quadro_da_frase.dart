import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'icone_missao.dart';

/// Quadro para escrever a frase da missão (US-J03). Devolve a frase, ou nulo se o jogador cancelou.
Future<String?> pedirFrase(
  BuildContext context, {
  required Missao missao,
  required Faixa faixa,
  required TextEditingController rascunho,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  builder: (context) => _QuadroDaFrase(missao: missao, faixa: faixa, rascunho: rascunho),
);

class _QuadroDaFrase extends StatelessWidget {
  const _QuadroDaFrase({required this.missao, required this.faixa, required this.rascunho});

  final Missao missao;
  final Faixa faixa;

  /// Fica com a tela, para a frase não se perder se o quadro fechar ou o envio falhar.
  final TextEditingController rascunho;

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final t = Theme.of(context).textTheme;
    final textos = TextosMeuDia(faixa);
    OutlineInputBorder borda(Color cor, double largura) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LmTokens.radiusLg),
      borderSide: BorderSide(color: cor, width: largura),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(LmTokens.space8, 0, LmTokens.space8, LmTokens.space8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primariaSuave,
                      borderRadius: BorderRadius.circular(LmTokens.radiusLg),
                      border: c.bordaDeContraste,
                    ),
                    child: LmIcone(iconeDaMissao(missao.icone), tamanho: 22, cor: c.primariaEscura),
                  ),
                  const SizedBox(width: LmTokens.space5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Escreva uma frase', style: t.bodySmall),
                        Semantics(header: true, child: Text(missao.titulo, style: t.titleMedium)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LmTokens.space6),
              Text(missao.pedido ?? textos.pedidoDaFrase, style: t.labelLarge),
              const SizedBox(height: LmTokens.space6),
              Semantics(
                container: true,
                child: TextField(
                  controller: rascunho,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: ConcluirMissao.limiteDaFrase,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Sua resposta',
                    alignLabelWithHint: true,
                    hintText: textos.exemploDaFrase,
                    enabledBorder: borda(c.textoSuave, 1),
                    focusedBorder: borda(c.primariaEscura, 2),
                  ),
                ),
              ),
              Text('Sem nota e sem correção. É só pra contar.', style: t.bodySmall),
              const SizedBox(height: LmTokens.space7),
              ValueListenableBuilder(
                valueListenable: rascunho,
                builder: (context, valor, _) => FilledButton(
                  onPressed: valor.text.trim().isEmpty ? null : () => Navigator.pop(context, valor.text),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
                  child: const Text('Enviar ao Guardião', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: LmTokens.space4),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, LmTokens.spacePx48)),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
