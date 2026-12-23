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

/// Grupos de cor usados no app. Do `web`, o app usa o roxo da marca nas telas do Guardião.
const _gruposDeCor = [
  'kid',
  'teen',
  'web',
  'neutral',
  'reward',
  'status',
  'achievement',
  'avatar',
  'illustration',
  'hero',
];

void main() {
  final json = jsonDecode(File(_entrada).readAsStringSync()) as Map<String, dynamic>;
  final b = StringBuffer()
    ..writeln('// GERADO por tool/gerar_tokens.dart a partir de')
    ..writeln('// packages/design-tokens/ludomus-design-tokens.json. Não edite à mão.')
    ..writeln()
    ..writeln("import 'package:flutter/painting.dart';")
    ..writeln()
    ..writeln('abstract final class LmTokens {');

  final a11y = json['a11y'] as Map<String, dynamic>;
  _numeros(b, 'a11y', a11y);

  final font = json['font'] as Map<String, dynamic>;
  b.writeln("  static const String fontFamily = '${font['family']}';");
  (font['families'] as Map<String, dynamic>).forEach((k, v) {
    if (k.startsWith(r'$')) return;
    b.writeln("  static const String fontFamily${_cap(k)} = '$v';");
  });
  _numeros(b, 'dislexia', font['dislexia'] as Map<String, dynamic>);
  _numeros(b, 'fontScale', font['scale'] as Map<String, dynamic>);
  _numeros(b, 'fontSize', font['size'] as Map<String, dynamic>);
  (font['weight'] as Map<String, dynamic>).forEach((k, v) {
    b.writeln('  static const FontWeight weight${_cap(k)} = FontWeight.w$v;');
  });
  _numeros(b, 'radius', json['radius'] as Map<String, dynamic>);
  _numeros(b, 'space', json['space'] as Map<String, dynamic>);
  _numeros(b, 'opacity', json['opacity'] as Map<String, dynamic>);
  _numeros(b, 'shadow', json['shadow'] as Map<String, dynamic>);
  _duracoes(b, 'motion', json['motion'] as Map<String, dynamic>);

  final cores = json['color'] as Map<String, dynamic>;
  for (final grupo in _gruposDeCor) {
    _cores(b, grupo, cores[grupo] as Map<String, dynamic>);
  }

  // Temas da Acessibilidade: dark.kid → darkKid…, highContrastLight.all → highContrastLight…
  final temas = json['theme'] as Map<String, dynamic>;
  temas.forEach((tema, grupos) {
    if (tema.startsWith(r'$')) return;
    (grupos as Map<String, dynamic>).forEach((grupo, valores) {
      final prefixo = grupo == 'all' ? tema : '$tema${_cap(grupo)}';
      _cores(b, prefixo, valores as Map<String, dynamic>);
    });
  });

  b.writeln('}');
  File(_saida).writeAsStringSync(b.toString());
  stdout.writeln('Tokens gerados em $_saida');
}

/// Cores viram `Color`; números (ex.: borderWidth) viram `double`.
void _cores(StringBuffer b, String prefixo, Map<String, dynamic> m) {
  m.forEach((k, v) {
    if (k.startsWith(r'$')) return;
    if (v is num) {
      b.writeln('  static const double $prefixo${_cap(k)} = ${v.toDouble()};');
      return;
    }
    final hex = (v as String).substring(1).toUpperCase();
    b.writeln('  static const Color $prefixo${_cap(k)} = Color(0xFF$hex);');
  });
}

void _numeros(StringBuffer b, String prefixo, Map<String, dynamic> m) {
  m.forEach((k, v) {
    if (k.startsWith(r'$')) return;
    b.writeln('  static const double $prefixo${_cap(k)} = ${(v as num).toDouble()};');
  });
}

/// `bobMs: 2400` vira `motionBob = Duration(milliseconds: 2400)`; o que não é tempo
/// (ex.: bobRepeat, quantas vezes) vira `int`.
void _duracoes(StringBuffer b, String prefixo, Map<String, dynamic> m) {
  m.forEach((k, v) {
    if (k.startsWith(r'$')) return;
    if (!k.endsWith('Ms')) {
      b.writeln('  static const int $prefixo${_cap(k)} = $v;');
      return;
    }
    final nome = k.replaceFirst(RegExp(r'Ms$'), '');
    b.writeln('  static const Duration $prefixo${_cap(nome)} = Duration(milliseconds: $v);');
  });
}

String _cap(String s) => s[0].toUpperCase() + s.substring(1);
