import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Roda antes de todos os testes: usa as fontes de verdade, para as medidas
/// das telas serem as mesmas do celular.
Future<void> testExecutable(FutureOr<void> Function() testes) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fontes = {
    'Nunito': ['Nunito'],
    'Atkinson Hyperlegible': ['AtkinsonHyperlegible-Regular', 'AtkinsonHyperlegible-Bold'],
    'Lexend': ['Lexend'],
  };
  for (final MapEntry(key: familia, value: arquivos) in fontes.entries) {
    final fonte = FontLoader(familia);
    for (final a in arquivos) {
      fonte.addFont(rootBundle.load('assets/fonts/$a.ttf'));
    }
    await fonte.load();
  }
  await testes();
}
