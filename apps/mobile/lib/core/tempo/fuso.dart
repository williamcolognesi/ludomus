/// O "dia" do jogo (estrela do dia, chefe, fechamento) segue sempre o horário
/// de Brasília. O Brasil não tem horário de verão desde 2019, então o fuso é
/// fixo em UTC-3. Fica numa constante única para virar opção da guilda no futuro.
const Duration fusoBrasilia = Duration(hours: -3);

/// Agora no horário de Brasília, independente do fuso do celular.
DateTime agoraEmBrasilia() => DateTime.now().toUtc().add(fusoBrasilia);

const _diasDaSemana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
const _meses = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

/// "Seg, 14 de dez"
String dataCurta(DateTime d) => '${_diasDaSemana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';

/// "dom 13"
String diaCurto(DateTime d) => '${_diasDaSemana[d.weekday - 1].toLowerCase()} ${d.day}';

/// "14 a 20 de dez", ou "30 de nov a 6 de dez"
String periodoCurto(DateTime de, DateTime ate) =>
    '${de.day}${de.month == ate.month ? '' : ' de ${_meses[de.month - 1]}'} a ${ate.day} de ${_meses[ate.month - 1]}';
