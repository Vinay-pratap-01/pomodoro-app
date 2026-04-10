import 'package:flutter/services.dart';

class DndService {
  static final DndService instance = DndService._init();
  static const MethodChannel _channel = MethodChannel('com.pomodoro/dnd');

  DndService._init();

  Future<void> enableDnd() async {
    try {
      await _channel.invokeMethod('setDndOn');
    } catch (e) {
      print('Failed to enable DND: $e');
    }
  }

  Future<void> disableDnd() async {
    try {
      await _channel.invokeMethod('setDndOff');
    } catch (e) {
      print('Failed to disable DND: $e');
    }
  }
}
