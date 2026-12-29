import 'dart:typed_data';

import '../entidades/dia.dart';
import '../entidades/missao.dart';

/// Contrato da camada de dados. O domínio não sabe se vem do Supabase ou de
/// dados de exemplo: quem decide é a injeção no `meu_dia_providers.dart`.
///
/// As ações devolvem o dia atualizado, como o servidor calculou (estrela,
/// moedas, vida do chefe). O app nunca calcula pontos.
abstract interface class MeuDiaRepository {
  Future<Dia> carregarDia(String jogadorId);

  /// [arquivo] é a foto (JPEG) ou o áudio (M4A), quando a [prova] pede.
  Future<Dia> concluirMissao({
    required String jogadorId,
    required String missaoId,
    Prova prova = Prova.nenhuma,
    String? frase,
    Uint8List? arquivo,
  });

  /// Eu escolho: [opcao] vai de 1 a 3. Dá para trocar até terminar.
  Future<Dia> escolherOpcao({required String jogadorId, required String missaoId, required int opcao});

  /// Eu escolho a ordem: [missoes] são os ids do [periodo], na ordem que o jogador quer. Vale só para hoje.
  Future<Dia> mudarOrdem({required String jogadorId, required Periodo periodo, required List<String> missoes});

  /// O jogador viu este chefe. Se ele for trocado hoje, Novidades conta.
  Future<void> marcarChefeVisto(String chefeId);

  Future<Dia> pedirAjuda({required String jogadorId, required String missaoId, required int etapa});

  Future<Dia> retomarMissao({required String jogadorId});
}
