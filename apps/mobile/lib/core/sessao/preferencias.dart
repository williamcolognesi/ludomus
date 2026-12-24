/// Tema de cor escolhido na Acessibilidade.
enum LmTema { claro, escuro }

/// Tipo de letra escolhido na Acessibilidade.
enum LmFonte { padrao, leituraFacil, dislexia }

/// Os 4 tamanhos de letra da Acessibilidade. Somam com a escala do sistema.
enum LmTamanhoLetra { padrao, grande, maior, maximo }

/// Preferências do jogador (US-B14), escolhidas pelo Guardião no painel (US-W08).
/// Os nomes das opções são os mesmos do banco.
class Preferencias {
  const Preferencias({
    this.tema = LmTema.claro,
    this.altoContraste = false,
    this.fonte = LmFonte.padrao,
    this.tamanho = LmTamanhoLetra.padrao,
    this.modoSimples = false,
    this.menosMovimento = false,
    this.sons = true,
  });

  final LmTema tema;
  final bool altoContraste;
  final LmFonte fonte;
  final LmTamanhoLetra tamanho;
  final bool modoSimples;
  final bool menosMovimento;
  final bool sons;

  /// O que faltar ou este app ainda não conhecer fica no padrão: preferência
  /// nenhuma pode impedir o jogador de entrar.
  factory Preferencias.deJson(Object? json) {
    final j = json is Map ? json : const <String, Object?>{};
    T opcao<T extends Enum>(List<T> opcoes, String campo) => opcoes.asNameMap()[j[campo]] ?? opcoes.first;
    bool liga(String campo, {bool padrao = false}) => j[campo] is bool ? j[campo] as bool : padrao;
    return Preferencias(
      tema: opcao(LmTema.values, 'tema'),
      altoContraste: liga('alto_contraste'),
      fonte: opcao(LmFonte.values, 'tipo_letra'),
      tamanho: opcao(LmTamanhoLetra.values, 'tamanho_letra'),
      modoSimples: liga('modo_simples'),
      menosMovimento: liga('menos_movimento'),
      sons: liga('sons', padrao: true),
    );
  }

  Map<String, Object> paraJson() => {
    'tema': tema.name,
    'alto_contraste': altoContraste,
    'tipo_letra': fonte.name,
    'tamanho_letra': tamanho.name,
    'modo_simples': modoSimples,
    'menos_movimento': menosMovimento,
    'sons': sons,
  };

  (LmTema, bool, LmFonte, LmTamanhoLetra, bool, bool, bool) get _campos =>
      (tema, altoContraste, fonte, tamanho, modoSimples, menosMovimento, sons);

  @override
  bool operator ==(Object other) => other is Preferencias && other._campos == _campos;

  @override
  int get hashCode => _campos.hashCode;
}
