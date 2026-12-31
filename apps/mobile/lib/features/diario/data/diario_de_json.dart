import '../domain/entidades/diario.dart';

/// Lê a resposta de `meu_diario()`.
Diario diarioDeJson(Map<String, dynamic> j) {
  final hoje = j['hoje'] as String;
  return Diario(
    mes: DateTime.parse(j['mes'] as String),
    hoje: DateTime.parse(hoje),
    // Sem ele (banco ainda não atualizado), fica só no mês atual.
    primeiroMes: DateTime.parse(j['primeiro_mes'] as String? ?? hoje),
    estrelas: j['estrelas'] as int,
    feitas: j['feitas'] as int,
    dias: {
      for (final d in (j['dias'] as List<dynamic>).cast<Map<String, dynamic>>())
        DateTime.parse(d['dia'] as String).day: DiaDoDiario(
          feitas: d['feitas'] as int,
          total: d['total'] as int,
          estrela: d['estrela'] as bool,
          missoes: [
            for (final m in (d['missoes'] as List<dynamic>).cast<Map<String, dynamic>>())
              MissaoDoDiario(
                titulo: m['titulo'] as String,
                situacao: _situacao(m['situacao'] as String, feita: m['feita'] as bool, ehHoje: d['dia'] == hoje),
              ),
          ],
        ),
    },
  );
}

SituacaoNoDiario _situacao(String situacao, {required bool feita, required bool ehHoje}) {
  if (!feita) return ehHoje ? SituacaoNoDiario.porFazer : SituacaoNoDiario.naoFeita;
  return switch (situacao) {
    'aguardando' => SituacaoNoDiario.aguardando,
    // Nos dias que passaram ela continua feita: devolver não tira nada.
    'devolvida' when ehHoje => SituacaoNoDiario.paraRevisar,
    _ => SituacaoNoDiario.feita,
  };
}
