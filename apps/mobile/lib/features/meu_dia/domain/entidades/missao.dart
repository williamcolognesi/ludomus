/// Período do dia em que a missão aparece.
enum Periodo { manha, tarde, noite }

/// Como o jogador mostra que fez a missão.
enum Prova { nenhuma, foto, audio, frase }

/// Onde a missão está hoje. Quem decide a passagem de um estado para outro
/// é sempre o servidor (funções do Supabase); o app só mostra.
enum StatusMissao { aFazer, esperandoGuardiao, feita, devolvida }

/// Ícones que o Guardião escolhe no painel ao criar a missão.
enum IconeMissao {
  cama,
  dentes,
  livro,
  brinquedos,
  planta,
  mochila,
  conta,
  corrida,
  bicicleta,
  treino,
  quebraCabeca,
  banho,
  roupa,
  escolha,
  generico,
}

/// O que o Guardião escreveu ao devolver a missão.
class Recado {
  const Recado({required this.texto, this.de});

  final String texto;

  /// Quem devolveu, pronto para mostrar: "Mãe Ana", ou "Rosa" com a relação Outro. Nulo se saiu da guilda.
  final String? de;
}

/// Uma das 3 opções do Eu escolho.
class OpcaoDeMissao {
  const OpcaoDeMissao(this.titulo, this.icone);

  final String titulo;
  final IconeMissao icone;
}

class Missao {
  const Missao({
    required this.id,
    required this.titulo,
    required this.icone,
    required this.periodo,
    required this.etapas,
    required this.moedas,
    this.minutos,
    this.xp,
    this.prova = Prova.nenhuma,
    this.status = StatusMissao.aFazer,
    this.contaParaChefe = false,
    this.ficouDeAntes = false,
    this.soHoje = false,
    this.recado,
    this.dica,
    this.pedido,
    this.opcoes = const [],
    this.escolha,
  });

  final String id;
  final String titulo;
  final IconeMissao icone;
  final Periodo periodo;

  /// Zero: não tem passo a passo, só o botão de terminar.
  final int etapas;
  final int? minutos;
  final Prova prova;
  final int moedas;

  /// Vem do servidor, pela dificuldade. Só a versão 11+ mostra.
  final int? xp;
  final StatusMissao status;

  /// A missão é da habilidade do chefe da semana e tira vida dele.
  final bool contaParaChefe;

  /// Missão de uma vez só marcada para um dia que já passou. Sem pressa: fica no Meu dia até ser feita.
  final bool ficouDeAntes;

  /// O Guardião marcou "Vale só neste dia": aparece só hoje e não fica para depois.
  final bool soHoje;

  /// Só na missão devolvida ("Para revisar").
  final Recado? recado;

  /// Dica do Guardião: o recado de quando a mesma missão voltou em outro dia.
  final Recado? dica;

  /// O que o Guardião pediu na prova. Nulo: o app usa o texto padrão.
  final String? pedido;

  /// Eu escolho: as 3 opções, enquanto dá para escolher. Vazia na missão comum e depois de feita.
  final List<OpcaoDeMissao> opcoes;

  /// Eu escolho: a opção de hoje, de 1 a 3. O título e o ícone da missão passam a ser os dela.
  final int? escolha;

  /// Eu escolho, ainda sem opção: antes de fazer, o jogador escolhe.
  bool get faltaEscolher => opcoes.isNotEmpty && escolha == null;

  /// Dá para "Escolher outra" até terminar ou mandar a prova.
  bool get podeTrocarEscolha => opcoes.isNotEmpty && escolha != null && status == StatusMissao.aFazer;

  bool get pendente => status == StatusMissao.aFazer || status == StatusMissao.devolvida;

  Missao copyWith({StatusMissao? status, String? titulo, IconeMissao? icone, int? escolha}) => Missao(
    id: id,
    titulo: titulo ?? this.titulo,
    icone: icone ?? this.icone,
    periodo: periodo,
    etapas: etapas,
    minutos: minutos,
    prova: prova,
    moedas: moedas,
    xp: xp,
    status: status ?? this.status,
    contaParaChefe: contaParaChefe,
    ficouDeAntes: ficouDeAntes,
    soHoje: soHoje,
    // Refeita, a missão não mostra mais o recado.
    recado: status == null || status == StatusMissao.devolvida ? recado : null,
    dica: dica,
    pedido: pedido,
    opcoes: status == null || status == StatusMissao.aFazer ? opcoes : const [],
    escolha: escolha ?? this.escolha,
  );
}
