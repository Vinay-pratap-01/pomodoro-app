import 'package:flutter/material.dart';
import '../services/preferences_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final List<Color> _themeColors = [
    Colors.blue,
    Colors.green,
    Colors.purple,
    Colors.orange,
    Colors.red,
    Colors.teal,
    Colors.pink,
  ];

  final List<String?> _wallpapers = [
    null, // None
    'assets/images/dark_forest.jpg',
    'assets/images/earth.jpg',
    'assets/images/car.jpg',
    'assets/images/light.jpg',
    'assets/images/dark_lines.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ValueListenableBuilder<AppThemeState>(
        valueListenable: PreferencesService.instance.themeNotifier,
        builder: (context, themeState, _) {
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              const Text(
                'Appearance',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              // Theme Mode Selector
              const Text('Theme Mode', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.settings_system_daydream)),
                  ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.wb_sunny)),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.nights_stay)),
                ],
                selected: {themeState.themeMode},
                onSelectionChanged: (Set<ThemeMode> selection) {
                  PreferencesService.instance.setThemeMode(selection.first);
                },
              ),
              
              const SizedBox(height: 32),
              
              // Seed Color Selector
              const Text('Theme Color', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _themeColors.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final color = _themeColors[index];
                    final isSelected = themeState.seedColor.value == color.value;
                    return GestureDetector(
                      onTap: () => PreferencesService.instance.setSeedColor(color),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3) : null,
                          boxShadow: [
                            if (isSelected)
                              BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, spreadRadius: 2)
                          ],
                        ),
                        child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 32),

              // Wallpaper Selector
              const Text('Homescreen Wallpaper', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _wallpapers.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final path = _wallpapers[index];
                    final isSelected = themeState.wallpaperPath == path;
                    
                    return GestureDetector(
                      onTap: () => PreferencesService.instance.setWallpaper(path),
                      child: Container(
                        width: 80,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest ?? Colors.grey[300],
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected ? Border.all(color: Theme.of(context).colorScheme.primary, width: 3) : Border.all(color: Colors.transparent, width: 3),
                          image: path != null 
                              ? DecorationImage(
                                  image: AssetImage(path),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: path == null
                            ? Icon(Icons.format_color_reset, color: Theme.of(context).iconTheme.color?.withOpacity(0.5), size: 32)
                            : null,
                      ),
                    );
                  },
                ),
              ),

              const Divider(height: 48),
              const Text(
                'Other settings moved to Fullscreen Focus View.',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          );
        },
      ),
    );
  }
}
