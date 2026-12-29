import 'dart:typed_data';

import '../../../core/erros/falha.dart';
import '../../../core/supabase/chamada_do_jogador.dart';
import '../domain/entidades/dia.dart';
import '../domain/entidades/missao.dart';
import '../domain/repositorios/meu_dia_repository.dart';
import 'dia_de_json.dart';
import 'envio_de_prova.dart';

/// O Meu dia de verdade: as funções do banco (US-B03, US-B04), com o passe do jogador.
class MeuDiaRepositorySupabase implements MeuDiaRepository {
  const MeuDiaRepositorySupabase(this._chamar, this._enviarProva);

  final ChamarComoJogador _chamar;
  final EnviarProva _enviarProva;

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
    Uint8List? arquivo,
  }) async {
    try {
      // Primeiro o arquivo, depois a missão: se cair no meio, a missão continua por fazer e o arquivo solto
      // é apagado pelo servidor.
      final caminho = arquivo == null ? null : await _enviarProva(prova, missaoId, arquivo);
      await _chamar('concluir_missao', {'p_ocorrencia_id': missaoId, 'p_frase': ?frase, 'p_prova': ?caminho});
    } on Falha catch (f) {
      // O servidor não aceita prova de missão já enviada: confere se foi isso.
      if (f.chave == 'envio_recusado') {
        final dia = await carregarDia(jogadorId);
        if (dia.missoes.any((m) => m.id == missaoId && !m.pendente)) return dia;
      }
      // A missão já tinha chegado e só a resposta se perdeu: basta mostrar o dia como está.
      if (f.chave != 'missao_nao_pendente') rethrow;
    }
    return carregarDia(jogadorId);
  }

  @override
  Future<Dia> escolherOpcao({required String jogadorId, required String missaoId, required int opcao}) async {
    try {
      await _chamar('escolher_opcao', {'p_ocorrencia_id': missaoId, 'p_opcao': opcao});
    } on Falha catch (f) {
      // Já foi feita (em outro celular, por exemplo): mostra o dia como está.
      if (f.chave != 'missao_nao_pendente') rethrow;
    }
    return carregarDia(jogadorId);
  }

  @override
  Future<Dia> mudarOrdem({required String jogadorId, required Periodo periodo, required List<String> missoes}) async {
    await _chamar('mudar_ordem', {'p_periodo': periodo.name, 'p_ocorrencias': missoes});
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
