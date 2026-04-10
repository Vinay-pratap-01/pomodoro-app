class Task {
  final String id;
  final String name;
  int completedSessions;
  int workPreset;
  int breakPreset;
  int remainingSeconds;
  bool isWorkPhase;
  int targetLoops;
  int completedLoops;

  Task({
    required this.id,
    required this.name,
    this.completedSessions = 0,
    this.workPreset = 25,
    this.breakPreset = 5,
    this.remainingSeconds = 1500,
    this.isWorkPhase = true,
    this.targetLoops = 1,
    this.completedLoops = 0,
  });
}
