import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/diario.dart';

/// Textos do Meu diário, do jeito de cada idade.
class TextosDiario {
  const TextosDiario(this.faixa);

  final Faixa faixa;

  static String estrelas(int n) => n == 1 ? 'estrela no mês' : 'estrelas no mês';

  static String missoesFeitas(int n) => n == 1 ? 'missão feita' : 'missões feitas';

  /// "Dezembro de 2026"
  static String mes(DateTime mes) => '${nomeDoMes(mes)} de ${mes.year}';

  /// "Hoje, 14 de dezembro" ou "Domingo, 13 de dezembro"
  static String titulo(Diario d, int dia) =>
      '${d.ehHoje(dia) ? 'Hoje' : nomeDoDiaDaSemana(d.data(dia))}, ${diaPorExtenso(d.data(dia))}';

  static String resumo(Diario d, int dia) {
    final DiaDoDiario(:feitas, :total) = d.doDia(dia);
    if (total == 0) return d.ehHoje(dia) ? 'Nenhuma missão hoje.' : 'Nenhuma missão neste dia.';
    return '$feitas de $total ${total == 1 ? 'missão' : 'missões'}${d.ehHoje(dia) ? ' até agora' : ''}';
  }

  /// Nulo no dia sem missão e no que passou sem nada feito: não há o que destacar.
  static String? etiqueta(Diario d, int dia) {
    final DiaDoDiario(:feitas, :total, :estrela) = d.doDia(dia);
    if (estrela) return 'Ganhou a estrela';
    if (d.ehHoje(dia)) return total == 0 ? null : 'Em andamento';
    return switch (feitas) {
      0 => null,
      1 => '1 feita',
      _ => '$feitas feitas',
    };
  }

  String situacao(SituacaoNoDiario s) => switch (s) {
    SituacaoNoDiario.feita => 'Feita',
    SituacaoNoDiario.aguardando => 'Aguardando',
    SituacaoNoDiario.paraRevisar => 'Para revisar',
    SituacaoNoDiario.porFazer => faixa == Faixa.teen ? 'Pra fazer' : 'Para fazer',
    SituacaoNoDiario.naoFeita => 'Não feita',
  };

  /// "13 de dezembro, 3 missões feitas"
  static String rotuloDoDia(Diario d, int dia) {
    final DiaDoDiario(:feitas, :total) = d.doDia(dia);
    return [
      diaPorExtenso(d.data(dia)),
      if (d.ehHoje(dia)) 'hoje',
      if (!d.jaChegou(dia))
        'ainda não chegou'
      else if (total == 0)
        'nenhuma missão'
      else if (feitas > 0 || d.ehHoje(dia))
        '$feitas ${missoesFeitas(feitas)}',
    ].join(', ');
  }
}
