class Preset {
  final String name;
  final int workDuration; // in minutes
  final int breakDuration; // in minutes

  const Preset({
    required this.name,
    required this.workDuration,
    required this.breakDuration,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'workDuration': workDuration,
        'breakDuration': breakDuration,
      };

  factory Preset.fromJson(Map<String, dynamic> json) => Preset(
        name: json['name'] as String,
        workDuration: json['workDuration'] as int,
        breakDuration: json['breakDuration'] as int,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Preset &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          workDuration == other.workDuration &&
          breakDuration == other.breakDuration;

  @override
  int get hashCode => name.hashCode ^ workDuration.hashCode ^ breakDuration.hashCode;
}
