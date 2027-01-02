import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../../../core/ui/components/lm_icone.dart';
import '../domain/entidades/ideias.dart';

/// Textos de Sugerir missão e Minhas ideias, do jeito de cada idade.
class TextosIdeias {
  const TextosIdeias(this.faixa);

  final Faixa faixa;

  bool get _teen => faixa == Faixa.teen;

  String get explicacao => _teen
      ? 'Suas sugestões de missão e a resposta do seu Guardião.'
      : 'As missões que você sugeriu e o que o seu Guardião achou.';

  String get rodape =>
      'Ideia que fica para outra vez não tira nada. '
      '${_teen ? 'Dá para mandar de novo com outra versão.' : 'Você pode sugerir de novo quando quiser.'} '
      'Você pode ter até 3 ideias esperando, e as respondidas ficam aqui por 30 dias.';

  String get _vagaVolta => _teen
      ? 'Quando o Guardião responder uma, libera espaço para a próxima.'
      : 'Quando o seu Guardião responder uma, você pode mandar outra.';

  String get lotado => 'Você já tem 3 ideias esperando. $_vagaVolta';

  String get lotadoTitulo => 'Você já tem 3 ideias esperando${_teen ? '' : '!'}';

  String get lotadoTexto => '$_vagaVolta ${_teen ? 'Guarda' : 'Guarde'} essa ideia para depois.';

  String get semIdeiasTitulo => _teen ? 'Suas ideias aparecem aqui' : 'Suas ideias aparecem aqui!';

  String get semIdeiasTexto => _teen
      ? 'Manda uma missão que você quer fazer. Se o Guardião aprovar, ela entra no seu Meu dia.'
      : 'Pense numa missão que você quer fazer e conte para o seu Guardião. Se o Guardião aprovar, ela entra no seu Meu dia.';

  String get esperando => _teen
      ? 'Ainda sem resposta. Você recebe um aviso quando o seu Guardião responder.'
      : 'Seu Guardião ainda vai olhar. Você recebe um aviso quando o Guardião responder.';

  String get formularioTitulo => _teen ? 'Sugerir missão' : 'Sugerir uma missão';

  String get formularioTexto => _teen
      ? 'Manda a ideia. Seu Guardião aprova e define XP e moedas.'
      : 'Teve uma ideia? Seu Guardião vê e decide se vira missão.';

  String get pergunta => _teen ? 'Qual a missão?' : 'O que você quer fazer?';

  String get exemplo => _teen ? 'Ex.: Montar meu horário de estudos' : 'Ex.: Regar as plantas';

  String get enviadaTitulo => _teen ? 'Sugestão enviada.' : 'Sugestão enviada!';

  String get enviadaTexto => _teen
      ? 'Quando o seu Guardião aprovar, ela aparece no seu Meu dia.'
      : 'Seu Guardião vai olhar e te conta se virou missão.';

  static const curta = 'Escreva pelo menos 3 letras.';

  static const semInternet =
      'Não deu para enviar. Sua ideia continua escrita aqui: confira a internet e tente de novo.';

  static String vagas(MinhasIdeias m) => m.esperando == 0
      ? 'Você pode ter até ${m.limite} ideias esperando o Guardião.'
      : 'Esperando o Guardião: ${m.esperando} de ${m.limite} ideias.';

  String habilidade(HabilidadeDaIdeia h) => switch (h) {
    HabilidadeDaIdeia.estudos => _teen ? 'Intelecto' : 'Estudos',
    HabilidadeDaIdeia.cuidado => _teen ? 'Vigor' : 'Cuidado',
    HabilidadeDaIdeia.organizacao => _teen ? 'Ordem' : 'Organização',
  };

  LmIcones icone(HabilidadeDaIdeia h) => switch (h) {
    HabilidadeDaIdeia.estudos => LmIcones.habilidadeEstudos,
    HabilidadeDaIdeia.cuidado => _teen ? LmIcones.habilidadeVigor : LmIcones.habilidadeCuidado,
    HabilidadeDaIdeia.organizacao => LmIcones.habilidadeOrganizacao,
  };

  static String quando(QuandoFazer q) => switch (q) {
    QuandoFazer.hoje => 'Hoje',
    QuandoFazer.amanha => 'Amanhã',
    QuandoFazer.semana => 'Na semana',
  };

  static String status(StatusDaIdeia s) => switch (s) {
    StatusDaIdeia.esperando => 'Esperando o Guardião',
    StatusDaIdeia.virouMissao => 'Virou missão!',
    StatusDaIdeia.paraDepois => 'Fica para outra vez',
  };

  static String filtro(StatusDaIdeia? s, int n) => switch (s) {
    null => 'Todas',
    StatusDaIdeia.esperando => 'Esperando ($n)',
    StatusDaIdeia.virouMissao => 'Viraram missão ($n)',
    StatusDaIdeia.paraDepois => 'Para outra vez ($n)',
  };

  static int _dias(DateTime de, DateTime ate) =>
      DateTime.utc(ate.year, ate.month, ate.day).difference(DateTime.utc(de.year, de.month, de.day)).inDays;

  /// "Enviada hoje", "Enviada segunda", "Enviada semana passada", "Enviada em 2 de dez"
  static String enviada(DateTime dia, DateTime agora) => switch (_dias(dia, agora)) {
    <= 0 => 'Enviada hoje',
    1 => 'Enviada ontem',
    < 7 => 'Enviada ${nomeDoDiaDaSemana(dia).toLowerCase()}',
    < 14 => 'Enviada semana passada',
    _ => 'Enviada em ${diaDoMes(dia, agora)}',
  };

  static String _periodo(PeriodoDaMissao p) => switch (p) {
    PeriodoDaMissao.manha => 'de manhã',
    PeriodoDaMissao.tarde => 'à tarde',
    PeriodoDaMissao.noite => 'à noite',
  };

  /// "Vai aparecer no sábado à tarde · aprovada por Mãe Ana"
  static String missao(Ideia i, DateTime agora) {
    final m = i.missao;
    final onde = switch (m?.situacao) {
      SituacaoDaMissao.vaiAparecer => 'Vai aparecer ${_quandoAparece(m!.data!, agora)}${_periodo(m.periodo)}',
      SituacaoDaMissao.noMeuDia => 'Já está no seu Meu dia, ${_periodo(m!.periodo)}',
      SituacaoDaMissao.feita => switch (m!.feitaEm) {
        null => 'Feita',
        final em => switch (diaRelativo(em, agora)) {
          final d && ('hoje' || 'ontem') => 'Feita $d',
          final d => 'Feita em $d',
        },
      },
      SituacaoDaMissao.saiu || null => null,
    };
    final texto = [?onde, 'aprovada${i.de == null ? '' : ' por ${i.de}'}'].join(' · ');
    return '${texto[0].toUpperCase()}${texto.substring(1)}';
  }

  static String _quandoAparece(DateTime dia, DateTime agora) {
    final faltam = _dias(agora, dia);
    if (faltam <= 1) return 'amanhã ';
    if (faltam >= 7) return 'em ${diaDoMes(dia, agora)}, ';
    final fimDeSemana = dia.weekday >= DateTime.saturday;
    return '${fimDeSemana ? 'no' : 'na'} ${nomeDoDiaDaSemana(dia).toLowerCase()} ';
  }
}
