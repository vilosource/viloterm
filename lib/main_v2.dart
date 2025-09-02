import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'core/services/app_initializer.dart';
import 'screens/app_shell_v2.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize the application architecture
  final appInitializer = AppInitializer.instance;
  await appInitializer.initialize();
  
  // Initialize window manager for desktop
  await windowManager.ensureInitialized();
  
  WindowOptions windowOptions = const WindowOptions(
    size: Size(1400, 900),
    minimumSize: Size(800, 600),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal,
    title: 'ViloTerm - Plugin Architecture',
  );
  
  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(
    const ProviderScope(
      child: ViloTermAppV2(),
    ),
  );
}

class ViloTermAppV2 extends StatelessWidget {
  const ViloTermAppV2({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ViloTerm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'monospace',
      ),
      home: const AppShellV2(),
    );
  }
}