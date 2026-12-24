import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cofre.dart';

/// Este celular, ligado a uma guilda. O token só existe aqui; no banco fica o hash.
class Aparelho {
  const Aparelho({required this.id, required this.token, required this.guildaId, required this.guildaNome});

  final String id;
  final String token;
  final String guildaId;
  final String guildaNome;

  factory Aparelho.deJson(Map<String, dynamic> j) => Aparelho(
    id: j['id'] as String,
    token: j['token'] as String,
    guildaId: j['guilda_id'] as String,
    guildaNome: j['guilda_nome'] as String,
  );

  Map<String, dynamic> paraJson() => {'id': id, 'token': token, 'guilda_id': guildaId, 'guilda_nome': guildaNome};
}

class AparelhoNotifier extends Notifier<Aparelho?> {
  static const _chave = 'aparelho';

  Cofre get _cofre => ref.read(cofreProvider);

  @override
  Aparelho? build() => null;

  /// Chamado uma vez, quando o app abre.
  Future<void> restaurar() async {
    final texto = await _cofre.ler(_chave);
    if (texto == null) return;
    try {
      state = Aparelho.deJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      await _cofre.apagar(_chave);
    }
  }

  Future<void> conectar(Aparelho aparelho) async {
    await _cofre.gravar(_chave, jsonEncode(aparelho.paraJson()));
    state = aparelho;
  }

  Future<void> esquecer() async {
    state = null;
    await _cofre.apagar(_chave);
  }
}

final aparelhoProvider = NotifierProvider<AparelhoNotifier, Aparelho?>(AparelhoNotifier.new);
