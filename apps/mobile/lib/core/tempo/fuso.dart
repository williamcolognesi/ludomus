/// O "dia" do jogo (estrela do dia, chefe, fechamento) segue sempre o horário
/// de Brasília. O Brasil não tem horário de verão desde 2019, então o fuso é
/// fixo em UTC-3. Fica numa constante única para virar opção da guilda no futuro.
const Duration fusoBrasilia = Duration(hours: -3);

/// Agora no horário de Brasília, independente do fuso do celular.
DateTime agoraEmBrasilia() => DateTime.now().toUtc().add(fusoBrasilia);

const _diasDaSemana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
const _diasPorExtenso = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
const _meses = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

const _mesesPorExtenso = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];

/// Data e hora do servidor, no horário de Brasília.
DateTime emBrasilia(String iso) => DateTime.parse(iso).toUtc().add(fusoBrasilia);

/// "2026-12-14", como o banco recebe uma data.
String dataIso(DateTime d) => DateTime.utc(d.year, d.month, d.day).toIso8601String().substring(0, 10);

/// "Seg, 14 de dez"
String dataCurta(DateTime d) => '${_diasDaSemana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';

/// "dom 13"
String diaCurto(DateTime d) => '${_diasDaSemana[d.weekday - 1].toLowerCase()} ${d.day}';

/// "14 a 20 de dez", ou "30 de nov a 6 de dez"
String periodoCurto(DateTime de, DateTime ate) =>
    '${de.day}${de.month == ate.month ? '' : ' de ${_meses[de.month - 1]}'} a ${ate.day} de ${_meses[ate.month - 1]}';

/// "Novembro"
String nomeDoMes(DateTime d) {
  final nome = _mesesPorExtenso[d.month - 1];
  return '${nome[0].toUpperCase()}${nome.substring(1)}';
}

/// "Domingo"
String nomeDoDiaDaSemana(DateTime d) => _diasPorExtenso[d.weekday - 1];

/// "13 de dezembro" ou "1º de dezembro"
String diaPorExtenso(DateTime d) => '${d.day == 1 ? '1º' : d.day} de ${_mesesPorExtenso[d.month - 1]}';

/// "13 de dez" ou "1º de dez". Com o ano só quando não é o de [agora].
String diaDoMes(DateTime d, DateTime agora) =>
    '${d.day == 1 ? '1º' : d.day} de ${_meses[d.month - 1]}${d.year == agora.year ? '' : ' de ${d.year}'}';

/// "hoje", "ontem" ou "13 de dez"
String diaRelativo(DateTime d, DateTime agora) =>
    switch (DateTime.utc(agora.year, agora.month, agora.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays) {
      0 => 'hoje',
      1 => 'ontem',
      _ => diaDoMes(d, agora),
    };
