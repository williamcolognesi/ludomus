import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/core/sessao/faixa.dart';
import 'package:ludomus/core/ui/theme/ludomus_theme.dart';

void main() {
  // Lê o estilo como a tela recebe: o Material completa o que o tema não definir.
  Future<TextTheme> estilos(WidgetTester tester, {LmPreferenciasVisuais prefs = const LmPreferenciasVisuais()}) async {
    late TextTheme t;
    await tester.pumpWidget(
      MaterialApp(
        theme: LudomusTheme.para(Faixa.kid, prefs: prefs),
        home: Builder(
          builder: (context) {
            t = Theme.of(context).textTheme;
            return const SizedBox();
          },
        ),
      ),
    );
    return t;
  }

  testWidgets('tamanho e peso das letras são os do protótipo, sem espaço extra', (tester) async {
    final t = await estilos(tester);
    final esperado = <TextStyle?, (double, FontWeight)>{
      t.displaySmall: (34, FontWeight.w900),
      t.headlineLarge: (28, FontWeight.w900),
      t.headlineMedium: (26, FontWeight.w900),
      t.headlineSmall: (24, FontWeight.w900),
      t.titleLarge: (22, FontWeight.w800),
      t.titleMedium: (18, FontWeight.w800),
      t.titleSmall: (15, FontWeight.w800),
      t.bodyLarge: (15, FontWeight.w700),
      t.bodyMedium: (14, FontWeight.w700),
      t.bodySmall: (12, FontWeight.w700),
      t.labelLarge: (14, FontWeight.w800),
      t.labelMedium: (12, FontWeight.w800),
      t.labelSmall: (11, FontWeight.w800),
    };
    for (final MapEntry(key: estilo, value: (tamanho, peso)) in esperado.entries) {
      expect((estilo!.fontSize, estilo.fontWeight, estilo.letterSpacing), (tamanho, peso, 0), reason: '$tamanho');
    }
  });

  testWidgets('a letra para dislexia abre o espaço', (tester) async {
    final t = await estilos(tester, prefs: const LmPreferenciasVisuais(fonte: LmFonte.dislexia));
    expect(t.bodyMedium!.letterSpacing, closeTo(14 * 0.04, 0.001));
  });
}
