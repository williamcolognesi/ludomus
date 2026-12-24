import 'package:flutter/material.dart';

import '../../../../core/sessao/faixa.dart';
import '../../../../core/ui/components/componentes.dart';
import '../../domain/casos_de_uso/casos_de_uso_meu_dia.dart';
import '../../domain/entidades/missao.dart';
import '../textos_meu_dia.dart';
import 'moldura_da_prova.dart';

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
    final textos = TextosMeuDia(faixa);
    OutlineInputBorder borda(Color cor, double largura) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(LmTokens.radiusLg),
      borderSide: BorderSide(color: cor, width: largura),
    );
    return ValueListenableBuilder(
      valueListenable: rascunho,
      builder: (context, valor, campo) => MolduraDaProva(
        missao: missao,
        tipo: textos.tipoDaProva(Prova.frase),
        pedido: missao.pedido ?? textos.pedidoPadrao(Prova.frase),
        aoEnviar: valor.text.trim().isEmpty ? null : () => Navigator.pop(context, valor.text),
        corpo: [
          campo!,
          Text('Sem nota e sem correção. É só pra contar.', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      child: Semantics(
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
    );
  }
}
