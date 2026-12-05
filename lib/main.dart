import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/services/audio_service.dart';
import 'providers/game_state.dart';
import 'ui/screens/game_screen.dart';
import 'ui/screens/main_menu_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  } catch (_) {}

  final gameState = GameState();
  try {
    await gameState.init().timeout(const Duration(seconds: 2));
  } catch (_) {}

  final isFirstEntry = !gameState.tutorialCompleted;
  if (isFirstEntry) {
    gameState.startRunAtLevel(1);
  }

  runApp(
    ChangeNotifierProvider.value(
      value: gameState,
      child: RayonApp(isFirstEntry: isFirstEntry),
    ),
  );
}

class RayonApp extends StatelessWidget {
  final bool isFirstEntry;

  const RayonApp({super.key, required this.isFirstEntry});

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
        home: isFirstEntry
            ? const GameScreen(isFirstTutorial: true)
            : const MainMenuScreen(),
      ),
    );
  }
}
