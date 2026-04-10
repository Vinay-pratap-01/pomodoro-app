import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../services/timer_service.dart';
import '../services/audio_service.dart';
import '../services/dnd_service.dart';
import '../services/preferences_service.dart';

class FullscreenFocusScreen extends StatefulWidget {
  const FullscreenFocusScreen({super.key});

  @override
  State<FullscreenFocusScreen> createState() => _FullscreenFocusScreenState();
}

class _FullscreenFocusScreenState extends State<FullscreenFocusScreen> {
  final List<Map<String, String>> _audioTracks = [
    {'name': 'White Noise', 'path': 'assets/audio/white_noise.ogg'},
    {'name': 'Rain Drops', 'path': 'assets/audio/rain.ogg'},
    {'name': 'Deep Forest', 'path': 'assets/audio/forest.ogg'},
    {'name': 'Campfire', 'path': 'assets/audio/fire.ogg'},
    {'name': 'Coffee Shop', 'path': 'assets/audio/cafe.ogg'},
    {'name': 'Classroom', 'path': 'assets/audio/classroom.ogg'},
    {'name': 'Ocean Waves', 'path': 'assets/audio/ocean.ogg'},
    {'name': 'Windy Night', 'path': 'assets/audio/wind.ogg'},
  ];

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  void _showSoundSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            double currentVolume = AudioService.instance.volume;
            
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Ambient Atmosphere', style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // Volume Slider
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      children: [
                        Icon(Icons.volume_down, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
                        Expanded(
                          child: Slider(
                            value: currentVolume,
                            activeColor: Theme.of(context).colorScheme.primary,
                            inactiveColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                            onChanged: (val) {
                              setModalState(() {
                                currentVolume = val;
                              });
                              AudioService.instance.setVolume(val);
                            },
                          ),
                        ),
                        Icon(Icons.volume_up, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
                      ],
                    ),
                  ),
                  Divider(color: Theme.of(context).dividerColor, height: 32),
                  
                  Expanded(
                    child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _audioTracks.length,
                  itemBuilder: (context, index) {
                    final track = _audioTracks[index];
                    return ListTile(
                      leading: Icon(Icons.music_note, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
                      title: Text(track['name']!, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                      onTap: () async {
                        await AudioService.instance.setAsset(track['path']!);
                        if (TimerService.instance.isWorkPhase.value && TimerService.instance.isRunning.value) {
                          AudioService.instance.play();
                        }
                        if (mounted) Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final timerService = TimerService.instance;
    final activeTask = timerService.activeTask;

    if (activeTask == null) {
      return const Scaffold(body: Center(child: Text('No active task.')));
    }

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Close Button
            Positioned(
              top: 16,
              left: 16,
              child: IconButton(
                icon: Icon(Icons.close, color: Theme.of(context).iconTheme.color?.withOpacity(0.6), size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            
            // Timer Content
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 48.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: timerService.isWorkPhase,
                    builder: (context, isWorkPhase, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        decoration: BoxDecoration(
                          color: isWorkPhase ? Colors.blue.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: isWorkPhase ? Colors.blue : Colors.green),
                        ),
                        child: Text(
                          isWorkPhase ? 'FOCUSING' : 'ON BREAK',
                          style: TextStyle(
                            color: isWorkPhase ? Colors.blue[300] : Colors.green[300],
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  
                  // Gigantic Timer
                  ValueListenableBuilder<int>(
                    valueListenable: timerService.remainingSeconds,
                    builder: (context, remainingAuth, _) {
                      int min = remainingAuth ~/ 60;
                      int sec = remainingAuth % 60;
                      String time = '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            time,
                            style: TextStyle(
                              fontSize: 120,
                              fontWeight: FontWeight.w200,
                              color: Theme.of(context).textTheme.displayLarge?.color,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 32),
                  Text(
                    activeTask.name,
                    style: TextStyle(fontSize: 28, color: Theme.of(context).textTheme.headlineMedium?.color, fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: timerService.completedLoopsNotifier,
                    builder: (context, completedLoops, _) {
                      return Text(
                        'Loop ${completedLoops + 1} of ${activeTask.targetLoops}',
                        style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7), fontWeight: FontWeight.w400, letterSpacing: 1.5),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 48),
                  
                  // Play/Pause Action Row
                  ValueListenableBuilder<bool>(
                    valueListenable: timerService.isRunning,
                    builder: (context, isRunning, _) {
                      return ValueListenableBuilder<int>(
                        valueListenable: timerService.remainingSeconds,
                        builder: (context, remainingAuth, _) {
                          bool isFullTime = remainingAuth == (timerService.isWorkPhase.value ? activeTask.workPreset * 60 : activeTask.breakPreset * 60);
                          bool isIdle = !isRunning && isFullTime && timerService.isWorkPhase.value;

                           if (isIdle) {
                             // State A: Idle
                             return GestureDetector(
                               onTap: () => timerService.startTimer(),
                               child: Container(
                                 width: 96,
                                 height: 96,
                                 decoration: BoxDecoration(
                                   shape: BoxShape.circle,
                                   color: Theme.of(context).colorScheme.primary,
                                 ),
                                 child: Icon(
                                   Icons.play_arrow,
                                   size: 48,
                                   color: Theme.of(context).colorScheme.onPrimary,
                                 ),
                               ),
                             );
                          }
                          
                          if (isRunning) {
                             // State B: Running
                             return GestureDetector(
                               onTap: () => timerService.pauseTimer(),
                               child: Container(
                                 width: 96,
                                 height: 96,
                                 decoration: BoxDecoration(
                                   shape: BoxShape.circle,
                                   color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                                 ),
                                 child: Icon(
                                   Icons.pause,
                                   size: 48,
                                   color: Theme.of(context).colorScheme.primary,
                                 ),
                               ),
                             );
                          }

                          // State C: Paused (Mid-Session)
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () => timerService.startTimer(),
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  child: Icon(
                                    Icons.play_arrow,
                                    size: 40,
                                    color: Theme.of(context).colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              GestureDetector(
                                onTap: () => timerService.stopTimer(),
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  child: Icon(
                                    Icons.stop,
                                    size: 32,
                                    color: Theme.of(context).colorScheme.onError,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
            
          // Bottom Bar Controls
            Positioned(
              bottom: 32,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  StatefulBuilder(
                    builder: (context, setState) {
                      bool dnd = PreferencesService.instance.isDndEnabled;
                      return IconButton(
                        icon: Icon(dnd ? Icons.do_not_disturb_on : Icons.do_not_disturb_off),
                        color: dnd ? Theme.of(context).colorScheme.error : Theme.of(context).iconTheme.color?.withOpacity(0.6),
                        iconSize: 32,
                        onPressed: () async {
                           await PreferencesService.instance.setDndEnabled(!dnd);
                           setState((){});
                           if (PreferencesService.instance.isDndEnabled && timerService.isRunning.value && timerService.isWorkPhase.value) {
                             DndService.instance.enableDnd();
                           } else {
                             DndService.instance.disableDnd();
                           }
                        },
                      );
                    }
                  ),
                  IconButton(
                    icon: Icon(Icons.waves, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
                    iconSize: 32,
                    onPressed: _showSoundSelector,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
