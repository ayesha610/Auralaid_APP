import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_route_observer.dart';
import 'services/pi_bridge_service.dart';
import 'theme/app_theme_controller.dart';
import 'theme/bionic_theme.dart';
import 'screens/welcome_screen.dart'; // Starts here now

void main() {
  runApp(const AuralaidApp());
}

class AuralaidApp extends StatelessWidget {
  const AuralaidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PiBridgeService>.value(
          value: PiBridgeService.instance,
        ),
        ChangeNotifierProvider<AppThemeController>(
          create: (_) => AppThemeController(),
        ),
      ],
      child: Consumer<AppThemeController>(
        builder: (_, themeController, __) => MaterialApp(
          title: 'Auralaid',
          debugShowCheckedModeBanner: false,
          theme: BionicTheme.lightTheme,
          darkTheme: BionicTheme.darkTheme,
          themeMode: themeController.themeMode,
          navigatorObservers: [appRouteObserver],
          home: const WelcomeScreen(), // Landing Page
        ),
      ),
    );
  }
}
