import '../domain/entidades/ideias.dart';

const _status = {
  'esperando': StatusDaIdeia.esperando,
  'virou_missao': StatusDaIdeia.virouMissao,
  'para_depois': StatusDaIdeia.paraDepois,
};

const _situacoes = {
  'vai_aparecer': SituacaoDaMissao.vaiAparecer,
  'no_meu_dia': SituacaoDaMissao.noMeuDia,
  'feita': SituacaoDaMissao.feita,
};

/// Lê a resposta de `minhas_ideias()`. O que esta versão do app ainda não conhece fica de fora.
MinhasIdeias ideiasDeJson(Map<String, dynamic> j) {
  final habilidades = HabilidadeDaIdeia.values.asNameMap();
  return MinhasIdeias(
    esperando: j['esperando'] as int,
    limite: j['limite'] as int,
    podeSugerir: j['pode_sugerir'] as bool,
    ideias: [
      for (final i in (j['ideias'] as List<dynamic>).cast<Map<String, dynamic>>())
        if ((_status[i['status']], habilidades[i['habilidade']]) case (final status?, final habilidade?))
          Ideia(
            id: i['id'] as String,
            titulo: i['titulo'] as String,
            habilidade: habilidade,
            status: status,
            enviadaEm: DateTime.parse(i['enviada_em'] as String),
            recado: i['recado'] as String?,
            de: i['de'] as String?,
            missao: switch (i['missao']) {
              final Map<String, dynamic> m => MissaoDaIdeia(
                situacao: _situacoes[m['situacao']] ?? SituacaoDaMissao.saiu,
                periodo: PeriodoDaMissao.values.byName(m['periodo'] as String),
                xp: m['xp'] as int,
                moedas: m['moedas'] as int,
                data: _dia(m['data']),
                feitaEm: _dia(m['feita_em']),
              ),
              _ => null,
            },
          ),
    ],
  );
}

DateTime? _dia(Object? j) => j == null ? null : DateTime.parse(j as String);
