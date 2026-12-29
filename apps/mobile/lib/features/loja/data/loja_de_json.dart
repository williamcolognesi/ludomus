import '../domain/entidades/loja_do_jogador.dart';
import '../domain/entidades/semana_de_moedas.dart';

/// Lê a resposta de `loja()`.
LojaDoJogador lojaDeJson(Map<String, dynamic> j) => LojaDoJogador(
  moedas: j['moedas'] as int,
  recompensas: [
    for (final r in _lista(j['recompensas']))
      Recompensa(
        id: r['id'] as String,
        titulo: r['titulo'] as String,
        // Categoria nova no servidor que esta versão ainda não conhece.
        categoria: CategoriaDaRecompensa.values.asNameMap()[r['categoria']] ?? CategoriaDaRecompensa.diversao,
        preco: r['preco'] as int,
        limite: switch (r['limite']) {
          'semana' => LimiteDeTrocas.semana,
          'mes' => LimiteDeTrocas.mes,
          _ => LimiteDeTrocas.semLimite,
        },
        faltam: r['faltam'] as int,
        situacao: switch (r['situacao']) {
          'disponivel' => SituacaoDaRecompensa.disponivel,
          'esperando' => SituacaoDaRecompensa.esperando,
          'limite' => SituacaoDaRecompensa.limite,
          _ => SituacaoDaRecompensa.semSaldo,
        },
      ),
  ],
  pedidos: [
    for (final p in _lista(j['pedidos']))
      PedidoDaLoja(
        id: p['id'] as String,
        titulo: p['titulo'] as String,
        preco: p['preco'] as int,
        status: StatusDoPedido.values.byName(p['status'] as String),
        recado: p['recado'] as String?,
      ),
  ],
);

/// Lê a resposta de `meu_extrato()`.
SemanaDeMoedas semanaDeJson(Map<String, dynamic> j) => SemanaDeMoedas(
  saldo: j['saldo'] as int,
  de: DateTime.parse(j['de'] as String),
  ate: DateTime.parse(j['ate'] as String),
  ganhou: j['ganhou'] as int,
  trocou: j['trocou'] as int,
  lancamentos: [
    for (final l in _lista(j['lancamentos']))
      Lancamento(
        id: l['id'].toString(),
        tipo: switch (l['tipo']) {
          'missao' => TipoDoLancamento.missao,
          'troca' => TipoDoLancamento.troca,
          'troca_devolvida' => TipoDoLancamento.trocaDevolvida,
          _ => TipoDoLancamento.saldoAnterior,
        },
        valor: l['valor'] as int,
        titulo: l['titulo'] as String?,
        dia: DateTime.parse(l['dia'] as String),
        pedido: StatusDoPedido.values.asNameMap()[l['pedido']],
        recado: l['recado'] as String?,
        guardiao: l['guardiao'] as String?,
      ),
  ],
);

List<Map<String, dynamic>> _lista(Object? j) => (j! as List<dynamic>).cast<Map<String, dynamic>>();
