import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/fullscreen_focus_screen.dart';
import 'services/audio_service.dart';
import 'services/preferences_service.dart';
import 'services/preset_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PreferencesService.instance.init();
  await PresetService.instance.init();
  await AudioService.instance.init();
  runApp(const PomodoroApp());
}

class PomodoroApp extends StatelessWidget {
  const PomodoroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeState>(
      valueListenable: PreferencesService.instance.themeNotifier,
      builder: (context, themeState, child) {
        return MaterialApp(
          title: 'FocusFlow',
          debugShowCheckedModeBanner: false,
          themeMode: themeState.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.white,
            primaryColor: themeState.seedColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: themeState.seedColor,
              brightness: Brightness.light,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.black87),
              titleTextStyle: TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.w600),
            ),
            textTheme: const TextTheme(
              displayLarge: TextStyle(color: Colors.black87, fontSize: 80, fontWeight: FontWeight.w200),
              bodyLarge: TextStyle(color: Colors.black87, fontSize: 18),
              bodyMedium: TextStyle(color: Colors.black54, fontSize: 16),
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Colors.black,
            primaryColor: themeState.seedColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: themeState.seedColor,
              brightness: Brightness.dark,
            ).copyWith(
              surface: Colors.black, // keep surface black to preserve deep dark appearance
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.black,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
              titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
            ),
            textTheme: const TextTheme(
              displayLarge: TextStyle(color: Colors.white, fontSize: 80, fontWeight: FontWeight.w200),
              bodyLarge: TextStyle(color: Colors.white, fontSize: 18),
              bodyMedium: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            useMaterial3: true,
          ),
          initialRoute: '/',
          routes: {
            '/': (context) => const MainTabController(),
            '/settings': (context) => const SettingsScreen(),
            '/focus': (context) => const FullscreenFocusScreen(),
          },
        );
      },
    );
  }
}

class MainTabController extends StatefulWidget {
  const MainTabController({super.key});

  @override
  State<MainTabController> createState() => _MainTabControllerState();
}

class _MainTabControllerState extends State<MainTabController> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeScreen(),
    const AnalyticsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.timer),
            label: 'Focus',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }
}
