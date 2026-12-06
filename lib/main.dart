import 'package:flutter/material.dart';
import 'config/app_config.dart';
import 'screens/desk_home_screen.dart';
import 'state/desk_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DotDeskApp());
}

class DotDeskApp extends StatefulWidget {
  const DotDeskApp({super.key, this.controller});

  final DeskController? controller;

  @override
  State<DotDeskApp> createState() => _DotDeskAppState();
}

class _DotDeskAppState extends State<DotDeskApp> {
  late final DeskController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? DeskController();
    _controller.init();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE06D53),
      surface: const Color(0xFFFFF7EB),
    );

    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFFFF7EB),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF3E2723),
            foregroundColor: const Color(0xFFFFF7EB),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF3E2723),
            side: const BorderSide(color: Color(0xFF3E2723), width: 1.6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.initialized) {
            return const Scaffold(
              backgroundColor: Color(0xFFFFF7EB),
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFFE06D53)),
              ),
            );
          }
          return DeskHomeScreen(controller: _controller);
        },
      ),
    );
  }
}
