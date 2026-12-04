import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rayon_90x_doydi_do_doma/main.dart';
import 'package:rayon_90x_doydi_do_doma/providers/game_state.dart';

void main() {
  testWidgets('Smoke test запуска игры', (WidgetTester tester) async {
    final gameState = GameState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: gameState,
        child: const RayonApp(isFirstEntry: false), // Замените на имя вашего класса из lib/main.dart, если оно другое
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
