import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/task.dart';
import 'database_service.dart';
import 'audio_service.dart';
import 'dnd_service.dart';
import 'preferences_service.dart';

class TimerService {
  static final TimerService instance = TimerService._init();

  TimerService._init();

  Task? _activeTask;
  Timer? _timer;
  DateTime? _currentPhaseStartTime;
  
  final ValueNotifier<int> remainingSeconds = ValueNotifier<int>(0);
  final ValueNotifier<bool> isRunning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isWorkPhase = ValueNotifier<bool>(true);
  final ValueNotifier<int> completedLoopsNotifier = ValueNotifier<int>(0);

  Task? get activeTask => _activeTask;

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'pomodoro_timer',
        channelName: 'Pomodoro Timer',
        channelDescription: 'Keeps the timer active in the background.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  Future<void> setActiveTask(Task task) async {
    if (_activeTask?.id == task.id) return;

    if (isRunning.value) {
      pauseTimer();
    }

    await saveActiveTaskState();

    _activeTask = task;
    remainingSeconds.value = task.remainingSeconds;
    isWorkPhase.value = task.isWorkPhase;
    completedLoopsNotifier.value = task.completedLoops;
  }

  Future<void> saveActiveTaskState() async {
    if (_activeTask != null) {
      _activeTask!.remainingSeconds = remainingSeconds.value;
      _activeTask!.isWorkPhase = isWorkPhase.value;
      await DatabaseService.instance.updateTask(_activeTask!);
    }
  }

  Future<void> startTimer() async {
    if (_activeTask == null || isRunning.value) return;

    isRunning.value = true;
    _initForegroundTask();

    if (isWorkPhase.value) {
      if (_currentPhaseStartTime == null) {
        _currentPhaseStartTime = DateTime.now();
      }
      AudioService.instance.play();
      if (PreferencesService.instance.isDndEnabled) {
        DndService.instance.enableDnd();
      }
    }

    await _startForegroundService();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (remainingSeconds.value > 0) {
        remainingSeconds.value--;
        FlutterForegroundTask.updateService(
          notificationTitle: _activeTask!.name,
          notificationText: 'Time remaining: $_formattedTime',
        );
        
        // Save state occasionally so a crash doesn't wipe progress
        if (remainingSeconds.value % 10 == 0) {
           await saveActiveTaskState();
        }
        
      } else {
        await _onTimerComplete();
      }
    });
  }

  void pauseTimer() {
    if (!isRunning.value) return;

    _timer?.cancel();
    AudioService.instance.pause();
    DndService.instance.disableDnd();
    FlutterForegroundTask.stopService();
    
    saveActiveTaskState();
    
    isRunning.value = false;
  }

  Future<void> stopTimer() async {
    _timer?.cancel();
    AudioService.instance.pause();
    DndService.instance.disableDnd();
    FlutterForegroundTask.stopService();
    
    isRunning.value = false;

    if (_activeTask != null) {
      if (isWorkPhase.value && _currentPhaseStartTime != null) {
         final endTime = DateTime.now();
         final durationSeconds = endTime.difference(_currentPhaseStartTime!).inSeconds;
         if (durationSeconds > 0) {
             await DatabaseService.instance.insertFocusSession(
                _activeTask!.id, _currentPhaseStartTime!, endTime, durationSeconds);
         }
      }
      _currentPhaseStartTime = null;
      isWorkPhase.value = true;
      remainingSeconds.value = _activeTask!.workPreset * 60;
      await saveActiveTaskState();
    }
  }

  Future<void> _startForegroundService() async {
    if (await FlutterForegroundTask.isRunningService) return;
    
    await FlutterForegroundTask.startService(
      notificationTitle: _activeTask?.name ?? 'Pomodoro Focus',
      notificationText: 'Time remaining: $_formattedTime',
    );
  }

  Future<void> _onTimerComplete() async {
    _timer?.cancel();
    isRunning.value = false;
    
    if (_activeTask != null) {
      if (isWorkPhase.value) {
        _activeTask!.completedSessions++;
        await DatabaseService.instance.insertSession(_activeTask!.id, _activeTask!.workPreset);

        if (_currentPhaseStartTime != null) {
           final endTime = DateTime.now();
           final durationSeconds = endTime.difference(_currentPhaseStartTime!).inSeconds;
           if (durationSeconds > 0) {
             await DatabaseService.instance.insertFocusSession(
                _activeTask!.id, _currentPhaseStartTime!, endTime, durationSeconds);
           }
           _currentPhaseStartTime = null;
        }
        
        // Transition to BREAK (No loop count increment yet)
        isWorkPhase.value = false;
        remainingSeconds.value = _activeTask!.breakPreset * 60;
        
        AudioService.instance.pause();
        AudioService.instance.playAlert('assets/audio/chime.ogg');
        DndService.instance.disableDnd();
        
        await saveActiveTaskState();
        startTimer(); // Autonomous start to break
      } else {
        // BREAK Complete. One full cycle finished. Update Loops.
        _activeTask!.completedLoops++;
        completedLoopsNotifier.value = _activeTask!.completedLoops;
        
        // Form Boundary Check
        if (_activeTask!.completedLoops >= _activeTask!.targetLoops) {
           _activeTask!.completedLoops = 0; // Reset for replay
           completedLoopsNotifier.value = 0;
           await saveActiveTaskState();
           await stopTimer(); // Halt all automation & reset to work
        } else {
           // Transition to WORK for next auto-loop
           isWorkPhase.value = true;
           remainingSeconds.value = _activeTask!.workPreset * 60;
           
           AudioService.instance.playAlert('assets/audio/gong.ogg');
           AudioService.instance.play();
           if (PreferencesService.instance.isDndEnabled) {
             DndService.instance.enableDnd();
           }
           
           await saveActiveTaskState();
           startTimer(); // Autonomous start to work
        }
      }
    }
  }

  String get _formattedTime {
    int minutes = remainingSeconds.value ~/ 60;
    int seconds = remainingSeconds.value % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void dispose() {
    _timer?.cancel();
    remainingSeconds.dispose();
    isRunning.dispose();
    isWorkPhase.dispose();
    completedLoopsNotifier.dispose();
  }
}
