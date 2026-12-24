import 'dart:convert';

import '../../../core/sessao/cofre.dart';
import '../domain/entidades/chefe_visto.dart';
import '../domain/repositorios/memoria_do_chefe.dart';

class MemoriaDoChefeCofre implements MemoriaDoChefe {
  const MemoriaDoChefeCofre(this._cofre);

  final Cofre _cofre;

  static String _chave(String jogadorId) => 'chefe_visto_$jogadorId';

  @override
  Future<ChefeVisto?> ler(String jogadorId) async {
    final texto = await _cofre.ler(_chave(jogadorId));
    if (texto == null) return null;
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return ChefeVisto(
      id: j['id'] as String,
      nome: j['nome'] as String,
      missoes: j['missoes'] as int,
      vidaTotal: j['vida_total'] as int,
    );
  }

  @override
  Future<void> gravar(String jogadorId, ChefeVisto v) => _cofre.gravar(
    _chave(jogadorId),
    jsonEncode({'id': v.id, 'nome': v.nome, 'missoes': v.missoes, 'vida_total': v.vidaTotal}),
  );
}
