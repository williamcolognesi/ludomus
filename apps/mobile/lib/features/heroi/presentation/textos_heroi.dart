import '../../../core/sessao/faixa.dart';
import '../domain/entidades/heroi_do_jogador.dart';

/// O jeito de falar segue a idade; o nome do herói segue o visual.
class TextosHeroi {
  const TextosHeroi(this.faixa);

  final Faixa faixa;
  bool get _kid => faixa == Faixa.kid;

  static String estrelas(int n) => n == 1 ? '1 estrela' : '$n estrelas';

  /// As classificações, na ordem. O título de agora quem diz é o servidor.
  List<(String, String)> get classificacoes => [
    (_kid ? 'Aprendiz' : 'Novato', '1–3'),
    (_kid ? 'Aventureiro' : 'Veterano', '4–6'),
    (_kid ? 'Campeão' : 'Elite', '7–9'),
    ('Lenda', '10+'),
  ];

  static String proximoNivel(HeroiDoJogador h) {
    final libera = h.libera;
    return 'Faltam ${h.xpDoProximo - h.xp} XP para o nível ${h.nivel + 1}${libera == null ? '' : ', que libera $libera'}.';
  }

  String get novoTitulo => _kid ? 'Seu herói está só começando!' : 'Começo de jornada';

  /// O primeiro item é o laço ou o boné: os dois são "o".
  String novoTexto(ItemDoHeroi primeiro) {
    final preco = estrelas(primeiro.preco);
    final nome = primeiro.nome.toLowerCase();
    return _kid
        ? 'Cada estrela do dia que você ganha vem para cá. Junte $preco e troque pelo primeiro acessório, o $nome.'
        : 'Cada estrela do dia que você ganha no Meu dia vem para cá. Com $preco você troca pelo primeiro item, o $nome.';
  }

  /// Antes de trocar: não existe devolução de item.
  static String confirmacao(HeroiDoJogador h, ItemDoHeroi i) =>
      'Vão sair ${i.preco} das suas ${estrelas(h.estrelas)}. O item fica com você para sempre.';

  /// Depois do toque: "Chapéu de festa é seu! Guardado: laço." Tirar um item não precisa de recado.
  String recado(HeroiDoJogador antes, HeroiDoJogador depois, String codigo) {
    final item = depois.item(codigo);
    if (item == null || !item.temNoHeroi) return '';
    final ponto = _kid ? '!' : '.';
    final comprou = antes.item(codigo)?.estado != EstadoDoItem.guardado;
    final frase = comprou ? '${item.nome} ${_seu(item)}$ponto' : '${item.nome} no ${depois.visual.nome}$ponto';
    final guardado = antes.itens
        .where((i) => i.temNoHeroi && !(depois.item(i.codigo)?.temNoHeroi ?? false))
        .firstOrNull;
    return guardado == null ? frase : '$frase Guardado: ${guardado.nome.toLowerCase()}.';
  }

  static String _seu(ItemDoHeroi i) => switch (i.codigo) {
    'coroa' || 'capa' || 'jaqueta' || 'espada' || 'gravata' => 'é sua',
    'oculos_redondos' || 'oculos_escuros' || 'oculos_raros' || 'tenis' => 'são seus',
    // Dentinho no Fofo, presa no Radical.
    'dente_morcego' when i.nome.startsWith('Presa') => 'é sua',
    _ => 'é seu',
  };

  /// O texto do botão. Com preço, a estrela e o número vêm depois.
  static String botao(ItemDoHeroi i) => switch (i.estado) {
    EstadoDoItem.usando => 'Usando',
    EstadoDoItem.guardado => 'Usar',
    EstadoDoItem.bloqueado => i.raro ? 'Nív. ${i.nivel} ·' : 'Nível ${i.nivel}',
    _ => '',
  };

  static bool mostraPreco(ItemDoHeroi i) => switch (i.estado) {
    EstadoDoItem.usando || EstadoDoItem.guardado => false,
    EstadoDoItem.bloqueado => i.raro,
    _ => true,
  };

  static String rotulo(ItemDoHeroi i, int estrelasDoJogador) {
    final nome = i.raro ? '${i.nome}, item raro' : i.nome;
    return switch (i.estado) {
      EstadoDoItem.usando => '$nome: em uso, toque para tirar',
      EstadoDoItem.guardado => 'Usar $nome',
      EstadoDoItem.disponivel => 'Trocar ${estrelas(i.preco)} por $nome',
      EstadoDoItem.semEstrelas =>
        'Trocar ${estrelas(i.preco)} por $nome: ${i.preco - estrelasDoJogador == 1 ? 'falta' : 'faltam'} ${estrelas(i.preco - estrelasDoJogador)}',
      EstadoDoItem.bloqueado => '$nome: libera no nível ${i.nivel} e custa ${estrelas(i.preco)}',
    };
  }
}
