import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/services/audio_service.dart';
import 'providers/game_state.dart';
import 'ui/screens/main_menu_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final gameState = GameState();
  await gameState.init();

  runApp(
    ChangeNotifierProvider.value(
      value: gameState,
      child: const RayonApp(),
    ),
  );
}

class RayonApp extends StatelessWidget {
  const RayonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => AudioService().unlockOnFirstTap(),
      child: MaterialApp(
        title: 'Район 90-х: Дойди до дома',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: const MainMenuScreen(),
      ),
    );
  }
}
