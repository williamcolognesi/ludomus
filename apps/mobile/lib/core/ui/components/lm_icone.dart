import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/lm_cores.dart';
import '../tokens/ludomus_tokens.g.dart';

/// Ícones do protótipo, em `assets/icones`. O nome é o do arquivo.
enum LmIcones {
  hoje,
  heroi,
  loja,
  conquistas,
  manha,
  tarde,
  noite,
  mais,
  sino,
  sair,
  comecar,
  feito,
  descanso,
  sugerir,
  ideias,
  combinados,
  diario,
  cama,
  dentes,
  livro,
  brinquedos,
  planta,
  mochila,
  conta,
  corrida,
  bicicleta,
  treino,
  quebraCabeca,
  banho,
  roupa,
  escolha,
  dica,
  camera,
  microfone,
  parar,
  casa,
  voltar,
  subir,
  descer,
  ordem,
  escola,
  desfazer,
  recompensaTela,
  recompensaDiversao,
  recompensaComida,
  recompensaAmigos,
  recompensaPasseio,
  habilidadeEstudos,
  habilidadeCuidado,
  habilidadeOrganizacao,
  habilidadeVigor,
  esperando,
  paraDepois,
  recado,
}

/// Ícone de traço. Sem cor, usa a do `IconTheme`, como o `Icon` do Flutter.
/// É decorativo: quem dá o nome para o leitor de tela é o botão ou o texto ao lado.
class LmIcone extends StatelessWidget {
  const LmIcone(this.icone, {super.key, this.tamanho = 24, this.cor});

  final LmIcones icone;
  final double tamanho;
  final Color? cor;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icones/${icone.name}.svg',
    width: tamanho,
    height: tamanho,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(cor ?? IconTheme.of(context).color ?? context.cores.texto, BlendMode.srcIn),
  );
}

/// Moeda da loja, sempre dourada.
class LmMoeda extends StatelessWidget {
  const LmMoeda({super.key, this.tamanho = 19});

  final double tamanho;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/icones/moeda.svg', width: tamanho, height: tamanho, excludeFromSemantics: true);
}

/// Estrela dourada (ganha) ou vazia (ainda não).
class LmEstrela extends StatelessWidget {
  const LmEstrela({super.key, this.cheia = true, this.tamanho = 17});

  final bool cheia;
  final double tamanho;

  static String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.cores;
    final fundo = cheia ? c.moeda : c.superficie;
    final traco = cheia ? LmTokens.rewardCoinStroke : c.bordaForte;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="${_hex(fundo)}" stroke="${_hex(traco)}" '
      'stroke-width="1.5" stroke-linejoin="round" d="M12 2.8l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 16.9l-5.4 2.8 1-6.1-4.4-4.3 6.1-.9z"/></svg>',
      width: tamanho,
      height: tamanho,
      excludeFromSemantics: true,
    );
  }
}
