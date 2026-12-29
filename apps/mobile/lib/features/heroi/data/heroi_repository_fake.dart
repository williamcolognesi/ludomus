import '../../../core/heroi/visual_do_heroi.dart';
import '../../../core/sessao/faixa.dart';
import '../domain/entidades/heroi_do_jogador.dart';
import '../domain/repositorios/heroi_repository.dart';

typedef _Item = ({String codigo, String lugar, int nivel, int preco, String? fofo, String? radical, String? artigo});

/// Herói de exemplo, para rodar o app sem Supabase. Imita as respostas do servidor.
class HeroiRepositoryFake implements HeroiRepository {
  HeroiRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    this.faixa = Faixa.kid,
    this.novo = false,
    int? estrelas,
    int? nivel,
  }) : _visual = faixa == Faixa.kid ? VisualDoHeroi.fofo : VisualDoHeroi.radical,
       _estrelas = estrelas ?? (novo ? 0 : 13),
       _nivel = nivel ?? (novo ? 1 : 4) {
    if (!novo) {
      _meus.addAll({'laco': true, 'chapeu_festa': false, 'bone': false, 'tenis': true});
    }
  }

  final Duration atraso;
  final Faixa faixa;
  final bool novo;
  final int _nivel;
  int _estrelas;
  VisualDoHeroi _visual;

  /// O que o jogador tem, e se está usando.
  final _meus = <String, bool>{};

  static _Item _i(String codigo, String lugar, int nivel, int preco, String? fofo, String? radical, [String? artigo]) =>
      (codigo: codigo, lugar: lugar, nivel: nivel, preco: preco, fofo: fofo, radical: radical, artigo: artigo);

  static final _catalogo = [
    _i('laco', 'cabeca', 1, 4, 'Laço', null, 'o'),
    _i('bone', 'cabeca', 1, 4, null, 'Boné', 'o'),
    _i('chapeu_festa', 'cabeca', 2, 6, 'Chapéu de festa', null, 'o'),
    _i('tenis', 'pes', 2, 6, null, 'Tênis neon', 'o'),
    _i('oculos_redondos', 'olhos', 3, 8, 'Óculos redondos', null, 'os'),
    _i('oculos_escuros', 'olhos', 3, 8, null, 'Óculos escuros', 'os'),
    _i('cachecol', 'pescoco', 4, 10, 'Cachecol', null, 'o'),
    _i('fone', 'cabeca', 4, 10, null, 'Fone de ouvido', 'o'),
    _i('coroa', 'cabeca', 5, 12, 'Coroa', null, 'a'),
    _i('skate', 'chao', 5, 12, null, 'Skate', 'o'),
    _i('capa', 'costas', 6, 15, 'Capa de herói', null, 'a'),
    _i('jaqueta', 'corpo', 6, 15, null, 'Jaqueta', 'a'),
    _i('oculos_raros', 'olhos', 7, 25, 'Óculos de estrela', 'Óculos neon', 'os'),
    _i('brinco', 'orelhas', 8, 30, 'Brinco de argola', 'Brinco de argola', 'o'),
    _i('chapeu_cogumelo', 'cabeca', 9, 35, 'Chapéu de cogumelo', 'Chapéu de cogumelo', 'o'),
    _i('espada', 'mao', 10, 40, 'Espada de madeira', 'Espada', 'a'),
    _i('dente_morcego', 'boca', 11, 45, 'Dentinho de morcego', 'Presa de morcego', 'o'),
    _i('gravata', 'pescoco', 12, 50, 'Gravata-borboleta', null, 'a'),
  ];

  String? _nome(_Item i) => _visual == VisualDoHeroi.fofo ? i.fofo : i.radical;

  @override
  Future<HeroiDoJogador> carregar() async {
    await Future<void>.delayed(atraso);
    final doVisual = [
      for (final i in _catalogo)
        if (_nome(i) != null) i,
    ];
    final proximo = doVisual.where((i) => i.nivel == _nivel + 1).firstOrNull;
    return HeroiDoJogador(
      visual: _visual,
      estrelas: _estrelas,
      novo: novo,
      nivel: _nivel,
      titulo: (faixa == Faixa.kid
          ? const ['Aprendiz', 'Aventureiro', 'Campeão', 'Lenda']
          : const ['Novato', 'Veterano', 'Elite', 'Lenda'])[((_nivel - 1) ~/ 3).clamp(0, 3)],
      xp: novo ? 0 : _nivel * 80,
      xpDoProximo: _nivel * 100,
      libera: proximo == null ? null : '${proximo.artigo} ${_nome(proximo)!.toLowerCase()}',
      itens: [
        for (final i in doVisual)
          ItemDoHeroi(
            codigo: i.codigo,
            nome: _nome(i)!,
            nivel: i.nivel,
            preco: i.preco,
            raro: i.nivel >= 7,
            estado: switch (_meus[i.codigo]) {
              true => EstadoDoItem.usando,
              false => EstadoDoItem.guardado,
              null when i.nivel > _nivel => EstadoDoItem.bloqueado,
              null when i.preco > _estrelas => EstadoDoItem.semEstrelas,
              null => EstadoDoItem.disponivel,
            },
          ),
      ],
    );
  }

  void _vestir(String codigo) {
    final novo = _catalogo.firstWhere((i) => i.codigo == codigo);
    for (final i in _catalogo) {
      // Um por lugar, no mesmo visual.
      final disputam = (i.fofo != null && novo.fofo != null) || (i.radical != null && novo.radical != null);
      if (_meus.containsKey(i.codigo) && i.lugar == novo.lugar && disputam) _meus[i.codigo] = false;
    }
    _meus[codigo] = true;
  }

  @override
  Future<HeroiDoJogador> comprar(String codigo) {
    if (!_meus.containsKey(codigo)) {
      _estrelas -= _catalogo.firstWhere((i) => i.codigo == codigo).preco;
      _vestir(codigo);
    }
    return carregar();
  }

  @override
  Future<HeroiDoJogador> usar(String codigo, {required bool usar}) {
    usar ? _vestir(codigo) : _meus[codigo] = false;
    return carregar();
  }

  @override
  Future<HeroiDoJogador> trocarVisual(VisualDoHeroi visual) {
    _visual = visual;
    return carregar();
  }
}
