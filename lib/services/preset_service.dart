import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/preset.dart';

class PresetService {
  static final PresetService instance = PresetService._init();
  SharedPreferences? _prefs;

  static const String _customPresetsKey = 'custom_presets';

  static const Preset classic = Preset(name: 'Classic (25/5)', workDuration: 25, breakDuration: 5);
  static const Preset extended = Preset(name: 'Extended (50/10)', workDuration: 50, breakDuration: 10);

  PresetService._init();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  List<Preset> getDefaultPresets() {
    return [classic, extended];
  }

  List<Preset> getCustomPresets() {
    final String? presetsJson = _prefs?.getString(_customPresetsKey);
    if (presetsJson == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(presetsJson);
      return decoded.map((e) => Preset.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      print('Error decoding custom presets: $e');
      return [];
    }
  }

  List<Preset> getAllPresets() {
    return [...getDefaultPresets(), ...getCustomPresets()];
  }

  Future<void> saveCustomPreset(Preset preset) async {
    final currentPresets = getCustomPresets();
    if (!currentPresets.contains(preset)) {
      currentPresets.add(preset);
      final String encoded = jsonEncode(currentPresets.map((e) => e.toJson()).toList());
      await _prefs?.setString(_customPresetsKey, encoded);
    }
  }

  Future<void> deleteCustomPreset(Preset preset) async {
    final currentPresets = getCustomPresets();
    currentPresets.removeWhere((p) => p == preset);
    final String encoded = jsonEncode(currentPresets.map((e) => e.toJson()).toList());
    await _prefs?.setString(_customPresetsKey, encoded);
  }
}
