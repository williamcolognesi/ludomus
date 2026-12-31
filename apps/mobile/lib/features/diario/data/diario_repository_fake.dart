import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/diario.dart';
import '../domain/repositorios/diario_repository.dart';

/// Diário de exemplo, para rodar o app sem Supabase.
class DiarioRepositoryFake implements DiarioRepository {
  const DiarioRepositoryFake({this.atraso = const Duration(milliseconds: 300), this.faixa = Faixa.kid, this.hoje});

  final Duration atraso;
  final Faixa faixa;

  /// Sem valor, o dia de verdade.
  final DateTime? hoje;

  static const _doKid = ['Escovar os dentes', 'Arrumar a cama', 'Ler um livrinho por 15 min', 'Guardar os brinquedos'];
  static const _doTeen = [
    'Estudar matemática 30 min',
    'Organizar a mochila',
    'Caminhada ou treino 20 min',
    'Ler 10 páginas',
  ];

  @override
  Future<Diario> carregar() async {
    await Future<void>.delayed(atraso);
    final agora = hoje ?? agoraEmBrasilia();
    final dias = {
      for (var d = 1; d <= agora.day; d++)
        // Um dia sem missão por semana, para o calendário mostrar também o vazio.
        if (d == agora.day || d % 7 != 6) d: _dia(d, ehHoje: d == agora.day),
    };
    return Diario(
      mes: DateTime.utc(agora.year, agora.month),
      hoje: agora,
      estrelas: dias.values.where((d) => d.estrela).length,
      feitas: dias.values.fold(0, (soma, d) => soma + d.feitas),
      dias: dias,
    );
  }

  DiaDoDiario _dia(int dia, {required bool ehHoje}) {
    final estrela = !ehHoje && dia % 7 != 3;
    final feitas = ehHoje
        ? 1
        : estrela
        ? (dia % 3 == 0 ? 4 : 3)
        : 2;
    return DiaDoDiario(
      feitas: feitas,
      total: 4,
      estrela: estrela,
      missoes: [
        for (final (i, titulo) in (faixa == Faixa.kid ? _doKid : _doTeen).indexed)
          MissaoDoDiario(
            titulo: titulo,
            situacao: (ehHoje ? i : (i + dia) % 4) < feitas
                ? (ehHoje ? SituacaoNoDiario.aguardando : SituacaoNoDiario.feita)
                : (ehHoje ? SituacaoNoDiario.porFazer : SituacaoNoDiario.naoFeita),
          ),
      ],
    );
  }
}
