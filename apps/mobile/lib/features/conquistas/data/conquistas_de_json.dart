import '../../../core/tempo/fuso.dart';
import '../domain/entidades/conquistas.dart';

const _medalhas = {
  'primeira_missao': CodigoDaMedalha.primeiraMissao,
  'sete_estrelas': CodigoDaMedalha.seteEstrelas,
  'primeiro_chefe': CodigoDaMedalha.primeiroChefe,
  'ideia_aprovada': CodigoDaMedalha.ideiaAprovada,
  'semana_cheia': CodigoDaMedalha.semanaCheia,
  'dez_estudos': CodigoDaMedalha.dezEstudos,
  'cinquenta': CodigoDaMedalha.cinquenta,
  'cacador_chefes': CodigoDaMedalha.cacadorChefes,
};

/// Lê a resposta de `minhas_conquistas()`. O que esta versão do app ainda não conhece fica de fora.
Conquistas conquistasDeJson(Map<String, dynamic> j) {
  final chefes = j['chefes'] as Map<String, dynamic>;
  final recordes = j['recordes'] as Map<String, dynamic>;
  final habilidades = CodigoDaHabilidade.values.asNameMap();
  return Conquistas(
    nivel: (j['nivel'] as Map<String, dynamic>)['numero'] as int,
    estrelas: j['estrelas'] as int,
    novo: j['novo'] as bool,
    recado: switch (j['recado']) {
      final Map<String, dynamic> r => RecadoDoGuardiao(
        texto: r['texto'] as String,
        em: emBrasilia(r['em'] as String),
        de: r['de'] as String?,
      ),
      _ => null,
    },
    seiFazer: [
      for (final s in _lista(j['sei_fazer']))
        MissaoSozinho(titulo: s['titulo'] as String, desde: DateTime.parse(s['desde'] as String)),
    ],
    quaseLa: switch (j['quase_la']) {
      final Map<String, dynamic> q => QuaseLa(
        titulo: q['titulo'] as String,
        vezes: q['vezes'] as int,
        de: q['de'] as int,
      ),
      _ => null,
    },
    habilidades: [
      for (final h in _lista(j['habilidades']))
        if (habilidades[h['codigo']] case final codigo?)
          Habilidade(
            codigo: codigo,
            nome: h['nome'] as String,
            nivel: h['nivel'] as int,
            xp: h['xp'] as int,
            xpDoProximo: h['xp_do_proximo'] as int,
          ),
    ]..sort((a, b) => a.codigo.index - b.codigo.index),
    medalhas: [
      for (final m in _lista(j['medalhas']))
        if (_medalhas[m['codigo']] case final codigo?)
          Medalha(
            codigo: codigo,
            nome: m['nome'] as String,
            ganhaEm: m['ganha_em'] == null ? null : emBrasilia(m['ganha_em'] as String),
            faltam: m['faltam'] as int?,
          ),
    ],
    chefes: [
      for (final c in _lista(chefes['vencidos']))
        ChefeVencido(
          codigo: c['codigo'] as String,
          nome: c['nome'] as String,
          em: emBrasilia(c['em'] as String),
          vezes: c['vezes'] as int,
        ),
    ],
    totalDeChefes: chefes['total'] as int,
    melhorSemana: recordes['melhor_semana'] as int?,
    melhorMes: switch (recordes['melhor_mes']) {
      final Map<String, dynamic> m => (mes: DateTime.parse(m['mes'] as String), missoes: m['missoes'] as int),
      _ => null,
    },
  );
}

List<Map<String, dynamic>> _lista(Object? j) => (j! as List<dynamic>).cast<Map<String, dynamic>>();
