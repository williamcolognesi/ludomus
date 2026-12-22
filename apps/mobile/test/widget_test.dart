import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludomus/app.dart';
import 'package:ludomus/features/meu_dia/data/meu_dia_repository_fake.dart';
import 'package:ludomus/features/meu_dia/presentation/meu_dia_providers.dart';

Widget _app() => ProviderScope(
      overrides: [
        meuDiaRepositoryProvider.overrideWithValue(MeuDiaRepositoryFake(atraso: Duration.zero)),
      ],
      child: const LudomusApp(),
    );

void main() {
  testWidgets('A Lia entra e vê o Meu dia com a estrela do dia', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lia'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Lia!'), findsOneWidget);
    expect(find.text('Faltam 2 missões para a estrela do dia.'), findsOneWidget);
    expect(find.text('Cogumelo do Depois'), findsOneWidget);
  });

  testWidgets('O Theo vê o texto da versão 11+', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Theo'));
    await tester.pumpAndSettle();

    expect(find.text('E aí, Theo?'), findsOneWidget);
  });
}
