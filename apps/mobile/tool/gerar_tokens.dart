// Gera lib/core/ui/tokens/ludomus_tokens.g.dart a partir de
// packages/design-tokens/ludomus-design-tokens.json.
//
// Uso (dentro de apps/mobile):  dart run tool/gerar_tokens.dart
//
// Rode de novo sempre que o JSON dos tokens mudar. Nunca edite o .g.dart à mão.
import 'dart:convert';
import 'dart:io';

const _entrada = '../../packages/design-tokens/ludomus-design-tokens.json';
const _saida = 'lib/core/ui/tokens/ludomus_tokens.g.dart';

/// Grupos de cor usados no app (o tema `web` é só do painel).
const _gruposDeCor = ['kid', 'teen', 'reward', 'status', 'hero'];

void main() {
  final json = jsonDecode(File(_entrada).readAsStringSync()) as Map<String, dynamic>;
  final b = StringBuffer()
    ..writeln('// GERADO por tool/gerar_tokens.dart a partir de')
    ..writeln('// packages/design-tokens/ludomus-design-tokens.json. Não edite à mão.')
    ..writeln()
    ..writeln("import 'package:flutter/painting.dart';")
    ..writeln()
    ..writeln('abstract final class LmTokens {');

  final font = json['font'] as Map<String, dynamic>;
  b.writeln("  static const String fontFamily = '${font['family']}';");
  _numeros(b, 'fontSize', font['size'] as Map<String, dynamic>);
  (font['weight'] as Map<String, dynamic>).forEach((k, v) {
    b.writeln('  static const FontWeight weight${_cap(k)} = FontWeight.w$v;');
  });
  _numeros(b, 'radius', json['radius'] as Map<String, dynamic>);
  _numeros(b, 'space', json['space'] as Map<String, dynamic>);

  final cores = json['color'] as Map<String, dynamic>;
  for (final grupo in _gruposDeCor) {
    (cores[grupo] as Map<String, dynamic>).forEach((k, v) {
      if (k.startsWith(r'$')) return;
      final hex = (v as String).substring(1).toUpperCase();
      b.writeln('  static const Color $grupo${_cap(k)} = Color(0xFF$hex);');
    });
  }
  b.writeln('}');
  File(_saida).writeAsStringSync(b.toString());
  stdout.writeln('Tokens gerados em $_saida');
}

void _numeros(StringBuffer b, String prefixo, Map<String, dynamic> m) {
  m.forEach((k, v) {
    if (k.startsWith(r'$')) return;
    b.writeln('  static const double $prefixo${_cap(k)} = ${(v as num).toDouble()};');
  });
}

String _cap(String s) => s[0].toUpperCase() + s.substring(1);
