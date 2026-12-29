import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/loja_do_jogador.dart';
import '../domain/entidades/semana_de_moedas.dart';

/// Textos da Loja e de Minhas moedas, do jeito de cada idade.
class TextosLoja {
  const TextosLoja(this.faixa);

  final Faixa faixa;

  bool get _teen => faixa == Faixa.teen;

  static String moedas(int n) => n == 1 ? '1 moeda' : '$n moedas';

  static String _faltam(int n) => n == 1 ? 'falta 1' : 'faltam $n';

  // Loja

  String get subtitulo => _teen ? 'Recompensas combinadas com a família.' : 'Recompensas combinadas com a sua família.';

  String get semMoedasTitulo => _teen ? 'Ainda sem moedas' : 'Você ainda não tem moedas';

  String semMoedasTexto(int maisBarata) => _teen
      ? 'Cada missão aprovada rende moedas. A recompensa mais barata custa $maisBarata, e a barrinha embaixo de cada '
            'uma mostra quanto falta.'
      : 'Cada missão feita vale moedas. A recompensa mais barata custa $maisBarata. A barrinha embaixo de cada uma '
            'mostra quanto falta!';

  String get vaziaTitulo => _teen ? 'A loja ainda está vazia' : 'Sua loja ainda está vazia';

  String get vaziaTexto => _teen
      ? 'Combine com a família quais recompensas entram aqui. Suas moedas ficam guardadas.'
      : 'Conte para o seu Guardião o que você quer ver aqui. Suas moedas ficam guardadas!';

  String categoria(CategoriaDaRecompensa c) => switch (c) {
    CategoriaDaRecompensa.tela => 'Tela e jogos',
    CategoriaDaRecompensa.diversao => 'Diversão',
    CategoriaDaRecompensa.comida => _teen ? 'Comida' : 'Comidinhas',
    CategoriaDaRecompensa.amigos => 'Amigos',
    CategoriaDaRecompensa.passeio => _teen ? 'Rolês' : 'Passeios',
  };

  /// Ao lado do preço, quando não dá para trocar agora.
  static String? motivo(Recompensa r) => switch (r.situacao) {
    SituacaoDaRecompensa.semSaldo => _faltam(r.faltam),
    SituacaoDaRecompensa.limite => r.limite == LimiteDeTrocas.mes ? 'volta no mês que vem' : 'volta na segunda',
    _ => null,
  };

  static String botao(Recompensa r) => r.situacao == SituacaoDaRecompensa.esperando ? 'Pedido' : 'Trocar';

  /// Do botão, para o leitor de tela.
  static String rotulo(Recompensa r) => switch (r.situacao) {
    SituacaoDaRecompensa.disponivel => 'Trocar ${moedas(r.preco)} por ${r.titulo}',
    SituacaoDaRecompensa.esperando => '${r.titulo}: pedido enviado',
    SituacaoDaRecompensa.semSaldo => '${r.titulo}: ${r.faltam == 1 ? 'falta' : 'faltam'} ${moedas(r.faltam)}',
    SituacaoDaRecompensa.limite =>
      r.limite == LimiteDeTrocas.mes
          ? '${r.titulo}: você já trocou neste mês, volta no mês que vem'
          : '${r.titulo}: você já trocou nesta semana, volta na segunda',
  };

  String confirmacao(Recompensa r, int saldo) =>
      '${r.preco == 1 ? 'Vai sair' : 'Vão sair'} ${r.preco} das suas ${moedas(saldo)}. Seu Guardião recebe o pedido e '
      '${_teen ? 'vocês combinam quando.' : 'combina com você quando vai ser.'}';

  static const pedidoEnviado = 'Pedido enviado ao seu Guardião.';

  String status(StatusDoPedido s) => switch (s) {
    StatusDoPedido.aguardando => _teen ? 'Esperando' : 'Aguardando',
    StatusDoPedido.entregue => 'Entregue hoje',
    StatusDoPedido.recusado => 'Recusado hoje',
    StatusDoPedido.cancelado => 'Cancelado',
  };

  static String recadoDaRecusa(String recado) => 'Recado: “$recado” As moedas voltaram.';

  static const pedidosSaem = 'Entregues e recusados saem daqui amanhã. Tudo fica em Minhas moedas.';

  static String cancelar(PedidoDaLoja p) =>
      '${p.titulo}. ${p.preco == 1 ? 'A moeda volta' : 'As ${p.preco} moedas voltam'} para você agora. '
      'Dá para cancelar enquanto o Guardião não entregou.';

  static String cancelado(PedidoDaLoja p) =>
      'Pedido cancelado. ${moedas(p.preco)} ${p.preco == 1 ? 'voltou' : 'voltaram'}.';

  // Minhas moedas

  static String semana(int atras) => switch (atras) {
    0 => 'Esta semana',
    1 => 'Semana passada',
    _ => '$atras semanas atrás',
  };

  /// "+10" ou "−120", com o sinal de menos de verdade.
  static String comSinal(int valor) => valor > 0 ? '+$valor' : (valor < 0 ? '−${-valor}' : '0');

  /// "dom 13 · aprovada"
  static String detalhe(Lancamento l, DateTime agora) => [
    l.dia.year == agora.year && l.dia.month == agora.month && l.dia.day == agora.day ? 'hoje' : diaCurto(l.dia),
    ...switch (l.tipo) {
      // Sem Guardião: a de só marcar, que entra na hora.
      TipoDoLancamento.missao => [if (l.guardiao != null) 'aprovada'],
      TipoDoLancamento.troca => switch (l.pedido) {
        StatusDoPedido.recusado => ['trocou', 'o pedido foi recusado depois'],
        StatusDoPedido.cancelado => ['trocou', 'você cancelou depois'],
        StatusDoPedido.entregue => ['entregue'],
        _ => ['esperando o Guardião'],
      },
      TipoDoLancamento.trocaDevolvida => [
        if (l.pedido == StatusDoPedido.cancelado)
          'você cancelou o pedido'
        else
          l.recado == null ? 'pedido recusado' : 'pedido recusado: “${l.recado}”',
        'moedas devolvidas',
      ],
      TipoDoLancamento.saldoAnterior => ['guardadas de antes'],
    },
  ].join(' · ');

  static String titulo(Lancamento l) => l.titulo ?? 'Saldo anterior';

  /// Da linha, para o leitor de tela.
  static String linha(Lancamento l, DateTime agora) =>
      '${titulo(l)}: ${l.valor < 0 ? 'saíram' : 'entraram'} ${moedas(l.valor.abs())}, ${detalhe(l, agora)}';

  String get nadaAinda => _teen
      ? 'Ainda não tem nada aqui. Quando o Guardião aprovar uma missão, as moedas aparecem nesta lista.'
      : 'Ainda não tem nada aqui. Quando o seu Guardião aprovar uma missão, as moedas aparecem nesta lista!';

  String get explicacao => _teen
      ? 'Você vê as últimas 4 semanas, de segunda a domingo. As moedas entram quando o seu Guardião aprova a missão. '
            'Se ele pedir para revisar, nada é tirado: a missão volta para você e as moedas entram quando for aprovada. '
            'Pedido cancelado ou recusado devolve as moedas e não conta no “Trocou”.'
      : 'Você vê as últimas 4 semanas, de segunda a domingo. As moedas entram quando o seu Guardião aprova a sua '
            'missão. Pedir ajuda nunca tira moedas. Pedido cancelado ou recusado devolve as moedas e não conta no '
            '“Trocou”.';
}
