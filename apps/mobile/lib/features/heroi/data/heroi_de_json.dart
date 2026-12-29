import '../../../core/heroi/visual_do_heroi.dart';
import '../domain/entidades/heroi_do_jogador.dart';

/// Lê a resposta de `meu_heroi()`.
HeroiDoJogador heroiDeJson(Map<String, dynamic> j) {
  final nivel = j['nivel'] as Map<String, dynamic>;
  return HeroiDoJogador(
    visual: VisualDoHeroi.values.byName(j['estilo'] as String),
    estrelas: j['estrelas'] as int,
    novo: j['novo'] as bool,
    nivel: nivel['numero'] as int,
    titulo: nivel['titulo'] as String,
    xp: nivel['xp'] as int,
    xpDoProximo: nivel['xp_do_proximo'] as int,
    libera: (j['proximo'] as Map<String, dynamic>)['libera'] as String?,
    itens: [
      for (final i in (j['itens'] as List<dynamic>).cast<Map<String, dynamic>>())
        ItemDoHeroi(
          codigo: i['codigo'] as String,
          nome: i['nome'] as String,
          nivel: i['nivel'] as int,
          preco: i['preco'] as int,
          raro: i['raro'] as bool,
          estado: switch (i['estado'] as String) {
            'usando' => EstadoDoItem.usando,
            'guardado' => EstadoDoItem.guardado,
            'disponivel' => EstadoDoItem.disponivel,
            'sem_estrelas' => EstadoDoItem.semEstrelas,
            _ => EstadoDoItem.bloqueado,
          },
        ),
    ],
  );
}
