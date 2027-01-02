import '../../../core/erros/falha.dart';
import '../../../core/sessao/faixa.dart';
import '../../../core/tempo/fuso.dart';
import '../domain/entidades/ideias.dart';
import '../domain/repositorios/ideias_repository.dart';

/// Ideias de exemplo, para rodar o app sem Supabase. Guarda as novas enquanto o app está aberto.
class IdeiasRepositoryFake implements IdeiasRepository {
  IdeiasRepositoryFake({
    this.atraso = const Duration(milliseconds: 300),
    this.faixa = Faixa.kid,
    this.novo = false,
    DateTime? hoje,
  }) : hoje = hoje ?? agoraEmBrasilia();

  final Duration atraso;
  final Faixa faixa;
  final bool novo;
  final DateTime hoje;

  static const _limite = 3;
  late final List<Ideia> _ideias = novo ? [] : _exemplos();

  int get _esperando => _ideias.where((i) => i.status == StatusDaIdeia.esperando).length;

  @override
  Future<MinhasIdeias> carregar() async {
    await Future<void>.delayed(atraso);
    return MinhasIdeias(
      ideias: List.of(_ideias),
      esperando: _esperando,
      limite: _limite,
      podeSugerir: _esperando < _limite,
    );
  }

  @override
  Future<void> sugerir(NovaIdeia ideia) async {
    await Future<void>.delayed(atraso);
    if (_esperando >= _limite) throw const Falha('muitas_ideias', 'Você já tem 3 ideias esperando.');
    _ideias.insert(
      0,
      Ideia(
        id: 'nova-${_ideias.length}',
        titulo: ideia.titulo,
        habilidade: ideia.habilidade,
        status: StatusDaIdeia.esperando,
        enviadaEm: hoje,
      ),
    );
  }

  List<Ideia> _exemplos() {
    final kid = faixa == Faixa.kid;
    DateTime ha(int dias) => hoje.subtract(Duration(days: dias));
    return [
      Ideia(
        id: '1',
        titulo: kid ? 'Regar as plantas' : 'Treinar violão 20 min',
        habilidade: kid ? HabilidadeDaIdeia.cuidado : HabilidadeDaIdeia.estudos,
        status: StatusDaIdeia.esperando,
        enviadaEm: hoje,
      ),
      Ideia(
        id: '2',
        titulo: kid ? 'Ajudar a fazer o bolo' : 'Cozinhar o jantar de sexta',
        habilidade: HabilidadeDaIdeia.cuidado,
        status: StatusDaIdeia.virouMissao,
        enviadaEm: ha(1),
        de: kid ? 'Mãe Ana' : 'Pai Carlos',
        missao: MissaoDaIdeia(
          situacao: SituacaoDaMissao.vaiAparecer,
          data: hoje.add(const Duration(days: 5)),
          periodo: kid ? PeriodoDaMissao.tarde : PeriodoDaMissao.noite,
          xp: kid ? 15 : 20,
          moedas: kid ? 10 : 15,
        ),
      ),
      Ideia(
        id: '3',
        titulo: kid ? 'Lavar o carro com o pai' : 'Jogar videogame 1 hora',
        habilidade: kid ? HabilidadeDaIdeia.organizacao : HabilidadeDaIdeia.estudos,
        status: StatusDaIdeia.paraDepois,
        enviadaEm: ha(3),
        de: kid ? 'Pai Carlos' : 'Mãe Ana',
        recado: kid
            ? 'Adorei a ideia! Vamos fazer juntos num dia sem chuva.'
            : 'Videogame já é seu tempo livre, não precisa virar missão. Que tal sugerir montar um jogo no Scratch?',
      ),
      Ideia(
        id: '4',
        titulo: kid ? 'Guardar os sapatos na sapateira' : 'Organizar a estante',
        habilidade: HabilidadeDaIdeia.organizacao,
        status: StatusDaIdeia.virouMissao,
        enviadaEm: ha(8),
        de: 'Mãe Ana',
        missao: MissaoDaIdeia(
          situacao: SituacaoDaMissao.noMeuDia,
          data: hoje,
          periodo: kid ? PeriodoDaMissao.manha : PeriodoDaMissao.tarde,
          xp: kid ? 10 : 15,
          moedas: kid ? 5 : 10,
        ),
      ),
    ];
  }
}
