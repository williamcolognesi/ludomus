import '../../../core/heroi/visual_do_heroi.dart';
import '../../../core/sessao/faixa.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';

/// Lê a resposta da função `meu_dia()` do banco.
Dia diaDeJson(Map<String, dynamic> j) {
  final jogador = j['jogador'] as Map<String, dynamic>;
  final estrela = j['estrela'] as Map<String, dynamic>;
  final nivel = j['nivel'] as Map<String, dynamic>;
  final heroi = j['heroi'] as Map<String, dynamic>;
  return Dia(
    jogadorId: jogador['id'] as String,
    jogadorNome: jogador['nome'] as String,
    faixa: Faixa.values.byName(jogador['versao'] as String),
    data: DateTime.parse(j['data'] as String),
    estrelas: j['estrelas'] as int,
    moedas: j['moedas'] as int,
    novidades: j['novidades'] as int,
    estrela: EstrelaDoDia(
      feitas: estrela['feitas'] as int,
      meta: estrela['meta'] as int,
      ganhou: estrela['ganhou'] as bool,
    ),
    nivel: NivelDoHeroi(
      numero: nivel['numero'] as int,
      titulo: nivel['titulo'] as String,
      xp: nivel['xp'] as int,
      xpDoProximo: nivel['xp_do_proximo'] as int,
    ),
    chefe: switch (j['chefe']) {
      final Map<String, dynamic> c => Chefe(
        id: c['id'] as String,
        nome: c['nome'] as String,
        habilidade: c['habilidade'] as String,
        missoes: c['missoes'] as int,
        vida: c['vida'] as int,
        vidaTotal: c['vida_total'] as int,
      ),
      _ => null,
    },
    heroi: Heroi(
      visual: VisualDoHeroi.values.byName(heroi['estilo'] as String),
      usando: (heroi['usando'] as List<dynamic>).cast<String>(),
    ),
    agenda: [
      for (final a in (j['agenda'] as List<dynamic>).cast<Map<String, dynamic>>())
        ItemDaAgenda(
          id: a['id'] as String,
          titulo: a['titulo'] as String,
          faltamDias: a['faltam_dias'] as int,
          // O banco manda "08:00:00".
          horario: (a['horario'] as String?)?.substring(0, 5),
        ),
    ],
    podeOrdenar: {for (final p in j['pode_ordenar'] as List<dynamic>? ?? const []) Periodo.values.byName(p as String)},
    missoes: [for (final m in j['missoes'] as List<dynamic>) _missao(m as Map<String, dynamic>)],
  );
}

Missao _missao(Map<String, dynamic> j) => Missao(
  id: j['id'] as String,
  titulo: j['titulo'] as String,
  icone: _icones[j['icone']] ?? IconeMissao.generico,
  periodo: Periodo.values.byName(j['periodo'] as String),
  etapas: (j['etapas'] as List<dynamic>).length,
  minutos: j['minutos'] as int?,
  prova: switch (j['confirmacao']) {
    'foto' => Prova.foto,
    'audio' => Prova.audio,
    'frase' => Prova.frase,
    // 'na_hora' e 'guardiao' não pedem nada ao jogador; o estado depois de feita vem do servidor.
    _ => Prova.nenhuma,
  },
  moedas: j['moedas'] as int,
  xp: j['xp'] as int,
  status: switch (j['status']) {
    'aguardando' => StatusMissao.esperandoGuardiao,
    'devolvida' => StatusMissao.devolvida,
    'concluida' => StatusMissao.feita,
    _ => StatusMissao.aFazer,
  },
  contaParaChefe: j['conta_para_chefe'] as bool,
  ficouDeAntes: j['ficou_de_antes'] as bool,
  soHoje: j['so_neste_dia'] as bool,
  recado: _recado(j['recado']),
  dica: _recado(j['dica']),
  pedido: j['pedido'] as String?,
  opcoes: _opcoes(j['opcoes'] as List<dynamic>, j['opcoes_icones'] as List<dynamic>? ?? const []),
  escolha: j['escolha'] as int?,
);

List<OpcaoDeMissao> _opcoes(List<dynamic> titulos, List<dynamic> icones) => [
  for (final (i, titulo) in titulos.indexed)
    OpcaoDeMissao(titulo as String, _icones[icones.elementAtOrNull(i)] ?? IconeMissao.generico),
];

Recado? _recado(Object? j) => switch (j) {
  {'texto': final String texto, 'de': final de} => Recado(texto: texto, de: de as String?),
  _ => null,
};

/// Os nomes que o painel grava, iguais aos do protótipo.
const _icones = {
  'bed': IconeMissao.cama,
  'tooth': IconeMissao.dentes,
  'book': IconeMissao.livro,
  'box': IconeMissao.brinquedos,
  'plant': IconeMissao.planta,
  'bag': IconeMissao.mochila,
  'calc': IconeMissao.conta,
  'run': IconeMissao.corrida,
  'bike': IconeMissao.bicicleta,
  'gym': IconeMissao.treino,
  'puzzle': IconeMissao.quebraCabeca,
  'bath': IconeMissao.banho,
  'shirt': IconeMissao.roupa,
  'choice': IconeMissao.escolha,
};
