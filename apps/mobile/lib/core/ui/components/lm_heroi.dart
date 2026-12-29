import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../heroi/visual_do_heroi.dart';

/// O herói de corpo inteiro com os acessórios que o jogador está usando.
/// Cada parte é um SVG do mesmo tamanho, empilhado na ordem do protótipo.
class LmHeroi extends StatelessWidget {
  const LmHeroi({super.key, required this.visual, this.itens = const [], this.festa = false, this.tamanho = 112});

  final VisualDoHeroi visual;

  /// Códigos de `itens_heroi`, como vêm do banco. Um que o app ainda não conhece é ignorado.
  final List<String> itens;

  /// Comemorando, de braços para cima.
  final bool festa;
  final double tamanho;

  /// Do fundo para a frente. Os nomes sem item são o corpo do herói.
  static const camadas = {
    VisualDoHeroi.fofo: [
      'capa',
      'corpo',
      'cachecol',
      'cabeca',
      'oculos_redondos',
      'laco',
      'gravata',
      'coroa',
      'chapeu_festa',
      'dente_morcego',
      'espada',
      'brinco',
      'oculos_raros',
      'chapeu_cogumelo',
    ],
    VisualDoHeroi.radical: [
      'base',
      'tenis',
      'skate',
      'moletom',
      'jaqueta',
      'frente',
      'oculos_escuros',
      'bone',
      'fone',
      'dente_morcego',
      'espada',
      'brinco',
      'oculos_raros',
      'chapeu_cogumelo',
    ],
  };
  static const _corpo = {'corpo', 'cabeca', 'base', 'moletom', 'frente'};

  /// Passam da borda do herói: o desenho deles é 1,25 vez maior, com o mesmo centro.
  static const _maiores = {'chapeu_festa', 'skate'};
  static const _mudamNaFesta = {'corpo', 'cabeca', 'frente'};

  /// Para o leitor de tela. Os que têm nome diferente no Radical vêm em segundo.
  static const _nomes = {
    'laco': ('laço', ''),
    'chapeu_festa': ('chapéu de festa', ''),
    'oculos_redondos': ('óculos redondos', ''),
    'cachecol': ('cachecol', ''),
    'coroa': ('coroa', ''),
    'capa': ('capa de herói', ''),
    'gravata': ('gravata-borboleta', ''),
    'bone': ('', 'boné'),
    'tenis': ('', 'tênis neon'),
    'oculos_escuros': ('', 'óculos escuros'),
    'fone': ('', 'fone de ouvido'),
    'skate': ('', 'skate'),
    'jaqueta': ('', 'jaqueta'),
    'oculos_raros': ('óculos de estrela', 'óculos neon'),
    'brinco': ('brinco de argola', 'brinco de argola'),
    'chapeu_cogumelo': ('chapéu de cogumelo', 'chapéu de cogumelo'),
    'espada': ('espada de madeira', 'espada'),
    'dente_morcego': ('dentinho de morcego', 'presa de morcego'),
  };

  /// "Faísca, o dragãozinho, usando laço e coroa".
  static String descricao(VisualDoHeroi visual, List<String> itens) {
    final fofo = visual == VisualDoHeroi.fofo;
    final nomes = [
      for (final i in itens)
        if (_nomes[i] case final n? when (fofo ? n.$1 : n.$2).isNotEmpty) fofo ? n.$1 : n.$2,
    ];
    final usando = switch (nomes) {
      [] => '',
      [final um] => ', usando $um',
      [...final outros, final ultimo] => ', usando ${outros.join(', ')} e $ultimo',
    };
    return '${fofo ? 'Faísca, o dragãozinho' : 'Brasa, o dragão de moletom'}$usando';
  }

  @override
  Widget build(BuildContext context) {
    final escala = tamanho / 112;
    Widget camada(String nome) {
      final desenho = SvgPicture.asset(
        'assets/heroi/${visual.name}/$nome${festa && _mudamNaFesta.contains(nome) ? '_festa' : ''}.svg',
        width: tamanho,
        height: tamanho,
        excludeFromSemantics: true,
      );
      if (_maiores.contains(nome)) return Transform.scale(scale: 1.25, child: desenho);
      if (!festa || nome != 'espada') return desenho;
      // Na festa, a espada sobe junto com a mão.
      return Transform.translate(
        offset: (visual == VisualDoHeroi.fofo ? const Offset(4, -22) : const Offset(5, -34)) * escala,
        child: desenho,
      );
    }

    final heroi = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final nome in camadas[visual]!)
          if (_corpo.contains(nome) || itens.contains(nome)) camada(nome),
      ],
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: tamanho,
        // O skate fica embaixo dos pés: o herói encolhe um pouco para caber.
        child: visual == VisualDoHeroi.radical && itens.contains('skate')
            ? Transform.scale(scale: 0.92, alignment: Alignment.topCenter, child: heroi)
            : heroi,
      ),
    );
  }
}
