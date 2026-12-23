import '../../../core/sessao/aparelho.dart';
import '../../../core/sessao/faixa.dart';
import '../../../core/sessao/passe.dart';
import '../../../core/sessao/preferencias.dart';
import '../../../core/supabase/funcoes.dart';
import '../domain/entidades/jogador_do_aparelho.dart';
import '../domain/repositorios/entrada_repository.dart';

/// Edge Functions da US-B07.
class EntradaRepositorySupabase implements EntradaRepository {
  const EntradaRepositorySupabase();

  @override
  Future<Aparelho> conectar(String codigo) async {
    final r = await chamarFuncao('conectar-aparelho', {'codigo': codigo, 'nome': 'Celular do jogador'});
    final guilda = r['guilda'] as Map<String, dynamic>;
    return Aparelho(
      id: r['aparelho_id'] as String,
      token: r['token'] as String,
      guildaId: guilda['id'] as String,
      guildaNome: guilda['nome'] as String,
    );
  }

  @override
  Future<List<JogadorDoAparelho>> listarJogadores(Aparelho aparelho) async {
    final r = await chamarFuncao('jogadores-do-aparelho', {'token': aparelho.token});
    return [for (final j in r['jogadores'] as List<dynamic>) jogadorDeJson(j as Map<String, dynamic>)];
  }

  static JogadorDoAparelho jogadorDeJson(Map<String, dynamic> j) => JogadorDoAparelho(
    id: j['id'] as String,
    nome: j['nome'] as String,
    faixa: Faixa.values.byName(j['versao'] as String),
    modo: ModoDeEntrada.values.byName(j['modo_entrada'] as String),
    temSegredo: j['tem_segredo'] as bool,
    preferencias: Preferencias.deJson(j['preferencias']),
  );

  @override
  Future<Passe> entrar({required Aparelho aparelho, required String jogadorId, required String segredo}) async =>
      Passe.deJson(
        await chamarFuncao('entrar-jogador', {'token': aparelho.token, 'jogador_id': jogadorId, 'segredo': segredo}),
      );
}
