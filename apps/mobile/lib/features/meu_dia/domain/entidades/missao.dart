/// Período do dia em que a missão aparece.
enum Periodo { manha, tarde, noite }

/// Como o jogador mostra que fez a missão.
enum Prova { nenhuma, foto, audio, frase }

/// Onde a missão está hoje. Quem decide a passagem de um estado para outro
/// é sempre o servidor (funções do Supabase); o app só mostra.
enum StatusMissao { aFazer, esperandoGuardiao, feita, devolvida }

/// Ícones que o Guardião escolhe no painel ao criar a missão.
enum IconeMissao { cama, dentes, livro, brinquedos, planta, mochila, generico }

class Missao {
  const Missao({
    required this.id,
    required this.titulo,
    required this.icone,
    required this.periodo,
    required this.etapas,
    required this.moedas,
    this.minutos,
    this.prova = Prova.nenhuma,
    this.status = StatusMissao.aFazer,
    this.contaParaChefe = false,
  });

  final String id;
  final String titulo;
  final IconeMissao icone;
  final Periodo periodo;
  final int etapas;
  final int? minutos;
  final Prova prova;
  final int moedas;
  final StatusMissao status;

  /// A missão é da habilidade do chefe da semana e tira vida dele.
  final bool contaParaChefe;

  bool get pendente => status == StatusMissao.aFazer || status == StatusMissao.devolvida;

  Missao copyWith({StatusMissao? status}) => Missao(
        id: id,
        titulo: titulo,
        icone: icone,
        periodo: periodo,
        etapas: etapas,
        minutos: minutos,
        prova: prova,
        moedas: moedas,
        status: status ?? this.status,
        contaParaChefe: contaParaChefe,
      );
}
