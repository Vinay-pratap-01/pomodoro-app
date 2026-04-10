import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../services/audio_service.dart';
import '../services/preferences_service.dart';
import '../services/dnd_service.dart';
import '../models/preset.dart';
import '../services/preset_service.dart';
import '../services/timer_service.dart';
import 'package:permission_handler/permission_handler.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Task State
  List<Task> _tasks = [];
  final TextEditingController _taskController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadTasks();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestPermissions();
    });
  }

  Future<void> _requestPermissions() async {
    // 1. Request Notification Permission
    await Permission.notification.request();

    // 2. Request DND Permission (Notification Policy)
    if (!await Permission.accessNotificationPolicy.isGranted) {
      if (!mounted) return;
      
      final goToSettings = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Do Not Disturb Access'),
          content: const Text(
              'To ensure deep focus, this app needs "Do Not Disturb" access to silence interruptions during your Pomodoro sessions.\n\nPlease grant this permission in the system settings.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Skip'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );

      if (goToSettings == true) {
        await Permission.accessNotificationPolicy.request();
      }
    }

    // 3. Request Battery Optimization exception for long sessions
    await Permission.ignoreBatteryOptimizations.request();
  }

  Future<void> _loadTasks() async {
    final tasks = await DatabaseService.instance.getTasks();
    setState(() {
      _tasks = tasks;
    });
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  Future<void> _addOrUpdateTask(String name, Preset preset, int targetLoops, {String? existingId, int completedSessions = 0, int completedLoops = 0}) async {
    final task = Task(
      id: existingId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim(),
      workPreset: preset.workDuration,
      breakPreset: preset.breakDuration,
      remainingSeconds: preset.workDuration * 60,
      isWorkPhase: true,
      targetLoops: targetLoops,
      completedLoops: existingId != null ? completedLoops : 0, // Reset mostly for new, preserve for edit if desired, though usually a hard reset
      completedSessions: existingId != null ? completedSessions : 0,
    );

    if (existingId != null) {
      await DatabaseService.instance.updateTask(task);
    } else {
      await DatabaseService.instance.insertTask(task);
    }

    _loadTasks();
  }

  Future<void> _deleteTask(Task task) async {
     await DatabaseService.instance.deleteTask(task.id);
     setState(() {
       _tasks.removeWhere((t) => t.id == task.id);
     });
     
     // Note: If the deleted task is the currently active timer, we should ideally stop it.
     if (TimerService.instance.activeTask?.id == task.id) {
        TimerService.instance.stopTimer();
     }
  }

  void _onPlayPressed(Task task) async {
    await TimerService.instance.setActiveTask(task);
    if (mounted) {
      Navigator.pushNamed(context, '/focus');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeState>(
      valueListenable: PreferencesService.instance.themeNotifier,
      builder: (context, themeState, child) {
        final hasWallpaper = themeState.wallpaperPath != null;
        return Scaffold(
          extendBodyBehindAppBar: true, 
          body: Stack(
            children: [
              if (hasWallpaper)
                Positioned.fill(
                  child: Image.asset(
                    themeState.wallpaperPath!,
                    fit: BoxFit.cover,
                  ),
                ),
              SafeArea(
                child: Column(
                  children: [
                    // Top Navigation Bar
                    ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          color: Theme.of(context).colorScheme.surface.withOpacity(0.6),
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('FocusFlow', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Theme.of(context).textTheme.bodyLarge?.color)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.settings, color: Theme.of(context).iconTheme.color?.withOpacity(0.7)),
                                    onPressed: () {
                                      Navigator.pushNamed(context, '/settings');
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            
            const SizedBox(height: 24),
            
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                itemCount: _tasks.length,
                itemBuilder: (context, index) {
                  final task = _tasks[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Dismissible(
                      key: Key(task.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.delete, color: Theme.of(context).colorScheme.onError),
                      ),
                      onDismissed: (direction) {
                        _deleteTask(task);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface.withOpacity(0.6),
                            ),
                            child: ListTile(
                              title: Text(
                                task.name,
                                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                              ),
                              subtitle: Text(
                                task.isWorkPhase ? 'Work Phase (${task.remainingSeconds ~/ 60}m)' : 'Break Phase (${task.remainingSeconds ~/ 60}m)',
                                style: TextStyle(color: task.isWorkPhase ? Colors.blue : Colors.green, fontSize: 12),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (task.completedSessions > 0)
                                        Text(
                                          '${task.completedSessions}',
                                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 16),
                                        ),
                                  if (task.completedSessions > 0)
                                        const SizedBox(width: 4),
                                  if (task.completedSessions > 0)
                                        Icon(Icons.local_pizza, color: Theme.of(context).colorScheme.primary, size: 20),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    icon: Icon(Icons.edit, color: Theme.of(context).iconTheme.color?.withOpacity(0.6), size: 24),
                                    onPressed: () => _showAddTaskSheet(existingTask: task),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.play_circle_fill, color: Theme.of(context).colorScheme.primary, size: 36),
                                    onPressed: () => _onPlayPressed(task),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ], // Close Stack children
      ), // Close Stack
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTaskSheet,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Add Task', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
    },
    );
  }

  void _showAddTaskSheet({Task? existingTask}) {
    String newTaskName = existingTask?.name ?? '';
    Preset selectedPreset = existingTask != null 
        ? Preset(name: 'Custom', workDuration: existingTask.workPreset, breakDuration: existingTask.breakPreset) 
        : PresetService.classic;
    int targetLoops = existingTask?.targetLoops ?? 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final presets = PresetService.instance.getAllPresets();
            
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('New Task', style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: newTaskName,
                    autofocus: existingTask == null,
                    style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                    decoration: InputDecoration(
                      hintText: 'Task Name',
                      hintStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5)),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onChanged: (val) => newTaskName = val,
                  ),
                  const SizedBox(height: 24),
                  Text('Select Preset', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7), fontSize: 16)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: presets.map((p) {
                      final isSelected = p == selectedPreset;
                      return ChoiceChip(
                        label: Text(p.name, style: TextStyle(color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).textTheme.bodyMedium?.color)),
                        selected: isSelected,
                        selectedColor: Theme.of(context).colorScheme.primary,
                        backgroundColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
                        onSelected: (selected) {
                          if (selected) setModalState(() => selectedPreset = p);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    icon: const Icon(Icons.add, color: Colors.blue),
                    label: const Text('Create Custom Preset', style: TextStyle(color: Colors.blue)),
                    onPressed: () async {
                       final newPreset = await _showCreatePresetDialog();
                       if (newPreset != null) {
                         setModalState(() => selectedPreset = newPreset);
                       }
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Target Loops Selector
                  Text('Target Loops', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7), fontSize: 16)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(Icons.remove, color: Theme.of(context).iconTheme.color),
                          onPressed: () {
                            if (targetLoops > 1) {
                              setModalState(() => targetLoops--);
                            }
                          },
                        ),
                        Text('$targetLoops', style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 20, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: Icon(Icons.add, color: Theme.of(context).iconTheme.color),
                          onPressed: () {
                            if (targetLoops < 10) {
                              setModalState(() => targetLoops++);
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      if (newTaskName.trim().isNotEmpty) {
                        Navigator.pop(context);
                        _addOrUpdateTask(
                           newTaskName, 
                           selectedPreset, 
                           targetLoops, 
                           existingId: existingTask?.id, 
                           completedSessions: existingTask?.completedSessions ?? 0,
                           completedLoops: existingTask?.completedLoops ?? 0,
                        );
                      }
                    },
                    child: Text(existingTask == null ? 'Add Task' : 'Save Task', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<Preset?> _showCreatePresetDialog() async {
    String name = '';
    int work = 25;
    int breakMins = 5;
    final FixedExtentScrollController workController = FixedExtentScrollController(initialItem: 24);
    final FixedExtentScrollController breakController = FixedExtentScrollController(initialItem: 4);

    return showModalBottomSheet<Preset>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 24, right: 24, top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Custom Preset', style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                autofocus: true,
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                decoration: InputDecoration(
                  hintText: 'Preset Name',
                  hintStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5)),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onChanged: (v) => name = v,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                   Text('Work (min)', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7), fontSize: 16)),
                   Text('Break (min)', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7), fontSize: 16)),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Center Selection Highlight
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: ListWheelScrollView.useDelegate(
                            controller: workController,
                            itemExtent: 48,
                            perspective: 0.005,
                            physics: const FixedExtentScrollPhysics(),
                            childDelegate: ListWheelChildBuilderDelegate(
                              childCount: 120,
                              builder: (context, index) {
                                return Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 24, fontWeight: FontWeight.bold),
                                  ),
                                );
                              }
                            ),
                            onSelectedItemChanged: (index) => work = index + 1,
                          ),
                        ),
                        Expanded(
                          child: ListWheelScrollView.useDelegate(
                            controller: breakController,
                            itemExtent: 48,
                            perspective: 0.005,
                            physics: const FixedExtentScrollPhysics(),
                            childDelegate: ListWheelChildBuilderDelegate(
                              childCount: 60,
                              builder: (context, index) {
                                return Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontSize: 24, fontWeight: FontWeight.bold),
                                  ),
                                );
                              }
                            ),
                            onSelectedItemChanged: (index) => breakMins = index + 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(double.infinity, 50),
                ),
                onPressed: () async {
                  if (name.trim().isNotEmpty) {
                    final p = Preset(name: name.trim(), workDuration: work, breakDuration: breakMins);
                    await PresetService.instance.saveCustomPreset(p);
                    if (context.mounted) Navigator.pop(context, p);
                  }
                }, 
                child: const Text('Save Preset', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      }
    );
  }
}
