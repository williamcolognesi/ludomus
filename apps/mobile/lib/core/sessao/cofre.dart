import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/env.dart';

/// Armazenamento protegido do celular, para o token do aparelho e o passe do jogador.
abstract interface class Cofre {
  Future<String?> ler(String chave);
  Future<void> gravar(String chave, String valor);
  Future<void> apagar(String chave);
}

class CofreDoCelular implements Cofre {
  const CofreDoCelular([this._armazenamento = const FlutterSecureStorage()]);

  final FlutterSecureStorage _armazenamento;

  /// Separa os dados de exemplo, do Supabase local e de produção.
  static String _nome(String chave) => '$chave@${Env.temSupabase ? Env.supabaseUrl : 'exemplo'}';

  /// Se o sistema não consegue abrir o que foi guardado, é como se não houvesse nada:
  /// o celular pede para conectar de novo.
  @override
  Future<String?> ler(String chave) async {
    try {
      return await _armazenamento.read(key: _nome(chave));
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> gravar(String chave, String valor) => _armazenamento.write(key: _nome(chave), value: valor);

  @override
  Future<void> apagar(String chave) => _armazenamento.delete(key: _nome(chave));
}

/// Para testes.
class CofreEmMemoria implements Cofre {
  final Map<String, String> dados = {};

  @override
  Future<String?> ler(String chave) async => dados[chave];

  @override
  Future<void> gravar(String chave, String valor) async => dados[chave] = valor;

  @override
  Future<void> apagar(String chave) async => dados.remove(chave);
}

final cofreProvider = Provider<Cofre>((ref) => const CofreDoCelular());
