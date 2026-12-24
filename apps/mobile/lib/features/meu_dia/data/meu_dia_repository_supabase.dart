import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/meu_dia_repository.dart';
import 'dia_de_json.dart';

/// O Meu dia de verdade: as funções do banco (US-B03, US-B04), com o passe do jogador.
class MeuDiaRepositorySupabase implements MeuDiaRepository {
  const MeuDiaRepositorySupabase(this._chamar);

  final ChamarComoJogador _chamar;

  @override
  Future<Dia> carregarDia(String jogadorId) async {
    final json = await _chamar('meu_dia');
    // O banco responde nulo quando a sessão do jogador acabou.
    if (json == null) throw const Falha.sessaoEncerrada();
    return diaDeJson(json as Map<String, dynamic>);
  }

  @override
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
  }) async {
    if (prova == Prova.foto || prova == Prova.audio) {
      // US-J03: o envio da prova depende do armazenamento privado (US-B06).
      throw Falha('prova_em_breve', 'Mandar ${prova == Prova.foto ? 'foto' : 'áudio'} chega em breve.');
    }
    try {
      await _chamar('concluir_missao', {'p_ocorrencia_id': missaoId, 'p_frase': ?frase});
    } on Falha catch (f) {
      // A missão já tinha chegado e só a resposta se perdeu: basta mostrar o dia como está.
      if (f.chave != 'missao_nao_pendente') rethrow;
    }
    return carregarDia(jogadorId);
  }

  @override
  Future<void> marcarChefeVisto(String chefeId) => _chamar('marcar_chefe_visto', {'p_chefe_semana_id': chefeId});

  @override
  Future<Dia> pedirAjuda({required String jogadorId, required String missaoId, required int etapa}) =>
      throw const Falha('ajuda_em_breve', 'Pedir ajuda chega em breve.');

  @override
  Future<Dia> retomarMissao({required String jogadorId}) => carregarDia(jogadorId);
}
