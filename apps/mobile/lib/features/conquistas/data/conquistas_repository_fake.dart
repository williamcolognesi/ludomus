import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/conquistas.dart';
import '../domain/repositorios/conquistas_repository.dart';

/// Conquistas de exemplo, para rodar o app sem Supabase.
class ConquistasRepositoryFake implements ConquistasRepository {
  const ConquistasRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    this.faixa = Faixa.kid,
    this.novo = false,
  });

  final Duration atraso;
  final Faixa faixa;
  final bool novo;

  @override
  Future<Conquistas> carregar() async {
    await Future<void>.delayed(atraso);
    final agora = agoraEmBrasilia();
    final kid = faixa == Faixa.kid;
    DateTime ha(int dias) => agora.subtract(Duration(days: dias));

    Habilidade habilidade(CodigoDaHabilidade codigo, String nome, int nivel, int xp) => Habilidade(
      codigo: codigo,
      nome: nome,
      nivel: novo ? 1 : nivel,
      xp: novo ? 0 : xp,
      xpDoProximo: 50 * (novo ? 1 : nivel),
    );
    Medalha medalha(CodigoDaMedalha codigo, String nome, {int? dias, int? faltam, int? meta}) => Medalha(
      codigo: codigo,
      nome: nome,
      ganhaEm: novo || dias == null ? null : ha(dias),
      faltam: novo ? meta : faltam,
    );

    return Conquistas(
      nivel: novo ? 1 : 4,
      estrelas: novo ? 0 : 12,
      novo: novo,
      recado: novo
          ? null
          : RecadoDoGuardiao(
              texto: kid
                  ? 'Vi que você arrumou a cama a semana toda! Estou muito orgulhosa de você.'
                  : 'Mandou bem na matemática essa semana. Deu pra ver o esforço.',
              em: ha(1),
              de: kid ? 'Mãe Ana' : 'Pai Carlos',
            ),
      seiFazer: [
        if (!novo) ...[
          MissaoSozinho(titulo: kid ? 'Tomar banho' : 'Arrumar o quarto', desde: ha(12)),
          MissaoSozinho(titulo: kid ? 'Escovar os dentes' : 'Organizar a mochila', desde: ha(2)),
        ],
      ],
      quaseLa: novo ? null : QuaseLa(titulo: kid ? 'Arrumar a cama' : 'Ler 10 páginas', vezes: kid ? 11 : 12, de: 14),
      habilidades: [
        habilidade(CodigoDaHabilidade.estudos, kid ? 'Estudos' : 'Intelecto', 3, 140),
        habilidade(CodigoDaHabilidade.cuidado, kid ? 'Cuidado' : 'Vigor', 2, 90),
        habilidade(CodigoDaHabilidade.organizacao, kid ? 'Organização' : 'Ordem', 4, 170),
      ],
      medalhas: [
        medalha(CodigoDaMedalha.primeiraMissao, 'Primeira missão', dias: 43),
        medalha(CodigoDaMedalha.seteEstrelas, '7 estrelas', dias: 30, meta: 7),
        medalha(CodigoDaMedalha.primeiroChefe, 'Primeiro chefe', dias: 9),
        medalha(CodigoDaMedalha.ideiaAprovada, 'Ideia aprovada', dias: 20),
        medalha(CodigoDaMedalha.semanaCheia, 'Semana cheia', dias: 25),
        medalha(CodigoDaMedalha.dezEstudos, kid ? '10 de estudos' : '10 de intelecto', faltam: 3, meta: 10),
        medalha(CodigoDaMedalha.cinquenta, '50 missões', faltam: 12, meta: 50),
        medalha(CodigoDaMedalha.cacadorChefes, 'Caçador de chefes', faltam: 2, meta: 4),
      ],
      chefes: [
        if (!novo) ...[
          ChefeVencido(codigo: 'cogumelo', nome: 'Cogumelo do Depois', em: ha(9), vezes: 1),
          ChefeVencido(codigo: 'monstro', nome: 'Monstro da Bagunça', em: ha(2), vezes: 1),
        ],
      ],
      totalDeChefes: 4,
      melhorSemana: novo ? null : 6,
      melhorMes: novo ? null : (mes: DateTime.utc(agora.year, agora.month - 1), missoes: 58),
    );
  }
}
