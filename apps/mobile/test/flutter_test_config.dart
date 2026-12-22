import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Roda antes de todos os testes: usa a Nunito de verdade, para as medidas
/// das telas serem as mesmas do celular.
Future<void> testExecutable(FutureOr<void> Function() testes) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader('Nunito')..addFont(rootBundle.load('assets/fonts/Nunito.ttf'))).load();
  await testes();
}
