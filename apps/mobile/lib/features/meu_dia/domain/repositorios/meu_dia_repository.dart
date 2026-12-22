import '../entidades/dia.dart';

/// Contrato da camada de dados. O domínio não sabe se vem do Supabase ou de
/// dados de exemplo: quem decide é a injeção no `meu_dia_providers.dart`.
///
/// As ações devolvem o dia atualizado, como o servidor calculou (estrela,
/// moedas, vida do chefe). O app nunca calcula pontos.
abstract interface class MeuDiaRepository {
  Future<Dia> carregarDia(String jogadorId);

  Future<Dia> concluirMissao({required String jogadorId, required String missaoId});

  Future<Dia> pedirAjuda({required String jogadorId, required String missaoId, required int etapa});

  Future<Dia> retomarMissao({required String jogadorId});
}
