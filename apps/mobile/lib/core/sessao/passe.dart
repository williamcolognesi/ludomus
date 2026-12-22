/// Passe do jogador: vale 1 hora e é renovado com o app aberto. O jogador não tem conta.
class Passe {
  const Passe({required this.accessToken, required this.sessaoId, required this.expiraEm});

  final String accessToken;
  final String sessaoId;
  final DateTime expiraEm;

  /// Resposta das Edge Functions `entrar-jogador` e `renovar-jogador`.
  factory Passe.deJson(Map<String, dynamic> j) => Passe(
    accessToken: j['access_token'] as String,
    sessaoId: j['sessao_id'] as String,
    expiraEm: DateTime.fromMillisecondsSinceEpoch((j['expires_at'] as int) * 1000, isUtc: true),
  );

  Map<String, dynamic> paraJson() => {
    'access_token': accessToken,
    'sessao_id': sessaoId,
    'expires_at': expiraEm.millisecondsSinceEpoch ~/ 1000,
  };

  bool venceu(DateTime agora) => !agora.isBefore(expiraEm);
}
