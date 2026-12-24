import 'package:clock/clock.dart';

import '../../../core/erros/falha.dart';
import '../../../core/sessao/aparelho.dart';
import '../../../core/sessao/faixa.dart';
import '../../../core/sessao/passe.dart';
import '../domain/entidades/jogador_do_aparelho.dart';
import '../domain/repositorios/entrada_repository.dart';

/// Guilda Souza de exemplo, com os mesmos ids do `supabase/seed.sql`.
/// Qualquer código de 6 letras e números conecta o celular.
class EntradaRepositoryFake implements EntradaRepository {
  EntradaRepositoryFake({this.atraso = const Duration(milliseconds: 300), List<JogadorDoAparelho>? jogadores})
    : jogadores = jogadores ?? const [lia, theo];

  static const lia = JogadorDoAparelho(
    id: 'c0000000-0000-4000-8000-000000000001',
    nome: 'Lia',
    faixa: Faixa.kid,
    modo: ModoDeEntrada.figuras,
    temSegredo: true,
  );
  static const theo = JogadorDoAparelho(
    id: 'c0000000-0000-4000-8000-000000000002',
    nome: 'Theo',
    faixa: Faixa.teen,
    modo: ModoDeEntrada.pin,
    temSegredo: true,
  );
  static final _segredos = {lia.id: 'estrela,sol,bola', theo.id: '1234'};

  final Duration atraso;
  final List<JogadorDoAparelho> jogadores;

  @override
  Future<Aparelho> conectar(String codigo) async {
    await Future<void>.delayed(atraso);
    return const Aparelho(
      id: 'exemplo',
      token: 'exemplo',
      guildaId: 'b0000000-0000-4000-8000-000000000001',
      guildaNome: 'Guilda Souza',
    );
  }

  @override
  Future<List<JogadorDoAparelho>> listarJogadores(Aparelho aparelho) async {
    await Future<void>.delayed(atraso);
    return jogadores;
  }

  @override
  Future<Passe> entrar({required Aparelho aparelho, required String jogadorId, required String segredo}) async {
    await Future<void>.delayed(atraso);
    if (_segredos[jogadorId] != segredo) throw const Falha('segredo_errado', 'Não é esse. Tente de novo.');
    return Passe(
      accessToken: 'exemplo',
      sessaoId: 'exemplo',
      expiraEm: clock.now().toUtc().add(const Duration(hours: 1)),
    );
  }
}
