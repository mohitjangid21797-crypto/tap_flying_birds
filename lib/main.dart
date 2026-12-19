import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'game/flappy_game_screen.dart';
import 'game/game_config.dart';
import 'game/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Unhandled error: $error\n$stack');
    return true;
  };
  runApp(const FlappyBirdApp());
}

class FlappyBirdApp extends StatefulWidget {
  const FlappyBirdApp({super.key});

  @override
  State<FlappyBirdApp> createState() => _FlappyBirdAppState();
}

class _FlappyBirdAppState extends State<FlappyBirdApp> {
  SplashBootPayload? _bootPayload;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tap Flying Bird',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: GameColors.skyTop,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 340),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        child: _bootPayload == null
            ? SplashScreen(
                key: const ValueKey('splash_3d_screen'),
                onComplete: (SplashBootPayload payload) {
                  if (!mounted || _bootPayload != null) return;
                  setState(() {
                    _bootPayload = payload;
                  });
                },
              )
            : FlappyGameScreen(
                key: const ValueKey('flappy_2130_v4'),
                bootPayload: _bootPayload,
              ),
      ),
    );
  }
}
