import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/sessao/aparelho.dart';
import 'core/sessao/sessao_jogador.dart';
import 'core/supabase/supabase_init.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await iniciarSupabase();

  // O celular lembra a guilda e, por até 1 hora fechado, quem estava jogando.
  final container = ProviderContainer();
  await container.read(aparelhoProvider.notifier).restaurar();
  await container.read(sessaoJogadorProvider.notifier).restaurar();

  runApp(UncontrolledProviderScope(container: container, child: const LudomusApp()));
}
