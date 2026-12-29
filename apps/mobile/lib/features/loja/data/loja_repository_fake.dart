import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/loja_do_jogador.dart';
import '../domain/entidades/semana_de_moedas.dart';
import '../domain/repositorios/loja_repository.dart';

/// Loja de exemplo, para rodar o app sem Supabase. Imita as respostas do servidor.
class LojaRepositoryFake implements LojaRepository {
  LojaRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    this.faixa = Faixa.kid,
    this.novo = false,
    this.vazia = false,
    int? moedas,
  }) : _moedas = moedas ?? (novo ? 0 : 240) {
    if (novo || vazia) return;
    final (esperando, entregue, recusado, preco, recado) = faixa == Faixa.kid
        ? (_catalogo[2], _catalogo[0].titulo, 'Sorvete depois da escola', 80, 'Hoje não dá, amanhã a gente vê juntos.')
        : (_catalogo[2], _catalogo[0].titulo, 'Pizza no sábado', 90, 'Sábado a gente janta na vó. Que tal domingo?');
    _esperando[esperando.id] = 'p${esperando.id}';
    _pedidos.addAll([
      PedidoDaLoja(
        id: 'p${esperando.id}',
        titulo: esperando.titulo,
        preco: esperando.preco,
        status: StatusDoPedido.aguardando,
      ),
      PedidoDaLoja(id: 'entregue', titulo: entregue, preco: 60, status: StatusDoPedido.entregue),
      PedidoDaLoja(id: 'recusado', titulo: recusado, preco: preco, status: StatusDoPedido.recusado, recado: recado),
    ]);
  }

  final Duration atraso;
  final Faixa faixa;
  final bool novo;
  final bool vazia;
  int _moedas;

  /// Recompensa → pedido que está com o Guardião.
  final _esperando = <String, String>{};
  final _pedidos = <PedidoDaLoja>[];

  /// O que foi trocado ou cancelado com o app aberto.
  final _hoje = <Lancamento>[];

  List<({String id, String titulo, CategoriaDaRecompensa categoria, int preco, LimiteDeTrocas limite, bool atingido})>
  get _catalogo => [
    for (final (i, (titulo, categoria, preco, limite, atingido))
        in (faixa == Faixa.kid
                ? const [
                    (
                      'Escolher o desenho da noite',
                      CategoriaDaRecompensa.diversao,
                      60,
                      LimiteDeTrocas.semLimite,
                      false,
                    ),
                    ('Sorvete no fim de semana', CategoriaDaRecompensa.comida, 120, LimiteDeTrocas.semana, false),
                    (
                      'Ajudar a fazer a pizza do jantar',
                      CategoriaDaRecompensa.comida,
                      150,
                      LimiteDeTrocas.semana,
                      false,
                    ),
                    (
                      'Passeio no parque com a família',
                      CategoriaDaRecompensa.passeio,
                      200,
                      LimiteDeTrocas.semana,
                      true,
                    ),
                    (
                      'Noite do pijama com cabana na sala',
                      CategoriaDaRecompensa.diversao,
                      300,
                      LimiteDeTrocas.mes,
                      false,
                    ),
                    ('Ir ao cinema', CategoriaDaRecompensa.passeio, 400, LimiteDeTrocas.mes, false),
                  ]
                : const [
                    ('Escolher o filme da sexta', CategoriaDaRecompensa.tela, 60, LimiteDeTrocas.semLimite, false),
                    ('30 min a mais de videogame', CategoriaDaRecompensa.tela, 100, LimiteDeTrocas.semana, false),
                    ('Dormir mais tarde no sábado', CategoriaDaRecompensa.amigos, 120, LimiteDeTrocas.semana, false),
                    ('Lanche fora com a família', CategoriaDaRecompensa.passeio, 180, LimiteDeTrocas.mes, true),
                    ('Chamar um amigo pra dormir', CategoriaDaRecompensa.amigos, 250, LimiteDeTrocas.mes, false),
                    ('Ingresso de cinema', CategoriaDaRecompensa.passeio, 400, LimiteDeTrocas.mes, false),
                  ])
            .indexed)
      (id: 'r$i', titulo: titulo, categoria: categoria, preco: preco, limite: limite, atingido: atingido && !novo),
  ];

  @override
  Future<LojaDoJogador> carregar() async {
    await Future<void>.delayed(atraso);
    return LojaDoJogador(
      moedas: _moedas,
      pedidos: [..._pedidos],
      recompensas: [
        if (!vazia)
          for (final r in _catalogo)
            Recompensa(
              id: r.id,
              titulo: r.titulo,
              categoria: r.categoria,
              preco: r.preco,
              limite: r.limite,
              faltam: r.preco > _moedas ? r.preco - _moedas : 0,
              situacao: _esperando.containsKey(r.id)
                  ? SituacaoDaRecompensa.esperando
                  : r.atingido
                  ? SituacaoDaRecompensa.limite
                  : r.preco > _moedas
                  ? SituacaoDaRecompensa.semSaldo
                  : SituacaoDaRecompensa.disponivel,
            ),
      ],
    );
  }

  void _lancar(TipoDoLancamento tipo, int valor, String titulo, StatusDoPedido pedido) => _hoje.insert(
    0,
    Lancamento(
      id: 'h${_hoje.length}',
      tipo: tipo,
      valor: valor,
      titulo: titulo,
      dia: agoraEmBrasilia(),
      pedido: pedido,
    ),
  );

  @override
  Future<LojaDoJogador> trocar(String recompensaId, {required int preco}) {
    if (!_esperando.containsKey(recompensaId)) {
      final r = _catalogo.firstWhere((r) => r.id == recompensaId);
      _moedas -= preco;
      _esperando[r.id] = 'p${r.id}';
      _pedidos.insert(
        0,
        PedidoDaLoja(id: 'p${r.id}', titulo: r.titulo, preco: preco, status: StatusDoPedido.aguardando),
      );
      _lancar(TipoDoLancamento.troca, -preco, r.titulo, StatusDoPedido.aguardando);
    }
    return carregar();
  }

  @override
  Future<LojaDoJogador> cancelar(String pedidoId) {
    final p = _pedidos.where((p) => p.id == pedidoId).firstOrNull;
    if (p != null) {
      _moedas += p.preco;
      _pedidos.remove(p);
      _esperando.removeWhere((_, id) => id == pedidoId);
      _lancar(TipoDoLancamento.trocaDevolvida, p.preco, p.titulo, StatusDoPedido.cancelado);
    }
    return carregar();
  }

  @override
  Future<SemanaDeMoedas> semana(int semanasAtras) async {
    await Future<void>.delayed(atraso);
    final agora = agoraEmBrasilia();
    final segunda = DateTime.utc(agora.year, agora.month, agora.day - agora.weekday + 1 - 7 * semanasAtras);
    final kid = faixa == Faixa.kid;
    var n = 0;
    Lancamento linha(
      int dia,
      int valor,
      String titulo, {
      TipoDoLancamento tipo = TipoDoLancamento.missao,
      StatusDoPedido? pedido,
      String? recado,
      String? guardiao,
    }) => Lancamento(
      id: 's$semanasAtras-${n++}',
      tipo: tipo,
      valor: valor,
      titulo: titulo,
      dia: segunda.add(Duration(days: dia)),
      pedido: pedido,
      recado: recado,
      guardiao: guardiao,
    );
    const troca = TipoDoLancamento.troca;
    const volta = TipoDoLancamento.trocaDevolvida;
    final passeio = kid ? 'Passeio no parque com a família' : 'Chamar um amigo pra dormir';
    final preco = kid ? 200 : 250;
    final resolvido = kid ? StatusDoPedido.recusado : StatusDoPedido.cancelado;
    final lista = novo
        ? <Lancamento>[]
        : switch (semanasAtras) {
            0 => [
              ..._hoje,
              linha(agora.weekday - 1, 10, kid ? 'Arrumar a cama' : 'Ler 10 páginas', guardiao: 'Mãe Ana'),
            ],
            1 => [
              linha(6, 15, kid ? 'Ler um livrinho' : 'Caminhada de 20 min', guardiao: 'Pai Carlos'),
              linha(6, 10, kid ? 'Guardar os brinquedos' : 'Organizar a mochila'),
              linha(
                6,
                preco,
                passeio,
                tipo: volta,
                pedido: resolvido,
                recado: kid ? 'Vai chover, vamos remarcar' : null,
                guardiao: kid ? 'Mãe Ana' : null,
              ),
              linha(6, -preco, passeio, tipo: troca, pedido: resolvido),
              linha(5, -60, _catalogo.first.titulo, tipo: troca, pedido: StatusDoPedido.entregue),
            ],
            2 => [linha(4, 20, kid ? 'Ajudar a pôr a mesa' : 'Estudar para a prova', guardiao: 'Mãe Ana')],
            _ => <Lancamento>[],
          };
    int soma(Iterable<Lancamento> l) => l.fold(0, (s, l) => s + l.valor);
    return SemanaDeMoedas(
      saldo: _moedas,
      de: segunda,
      ate: segunda.add(const Duration(days: 6)),
      ganhou: soma(lista.where((l) => l.tipo == TipoDoLancamento.missao)),
      trocou: -soma(
        lista.where(
          (l) => l.tipo == troca && (l.pedido == StatusDoPedido.aguardando || l.pedido == StatusDoPedido.entregue),
        ),
      ),
      lancamentos: lista,
    );
  }
}
