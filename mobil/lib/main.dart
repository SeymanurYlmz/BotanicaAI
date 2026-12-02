import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/analysis_flow_controller.dart';
import 'state/app_state.dart';

/// HomeShell'in sekme degistirmesine AnalysisScreen'den erismek icin global key.
final GlobalKey<HomeShellState> shellKey = GlobalKey<HomeShellState>();

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()..init()),
        ChangeNotifierProvider(create: (_) => AnalysisFlowController()),
      ],
      child: const BotanicaApp(),
    ),
  );
}

class BotanicaApp extends StatelessWidget {
  const BotanicaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, app, _) {
        return MaterialApp(
          title: 'BotanicAI',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: const ColorScheme(
              brightness: Brightness.light,
              // Tasarim paleti: koyu yesil + nane beyazi
              primary: Color(0xFF1B4332),        // ana butonlar, vurgular
              onPrimary: Colors.white,
              secondary: Color(0xFF40916C),       // ikincil yesil
              onSecondary: Colors.white,
              surface: Colors.white,              // kartlar
              onSurface: Color(0xFF1A2E22),       // yazilar
              error: Color(0xFFB3261E),
              onError: Colors.white,
            ),
            scaffoldBackgroundColor: const Color(0xFFF1F6F1), // sayfa zemini
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE3EDE4)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE3EDE4)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: Color(0xFFE3EDE4)),
              ),
              isDense: true,
            ),
          ),
          home:
              app.isLoggedIn ? HomeShell(key: shellKey) : const LoginScreen(),
        );
      },
    );
  }
}
