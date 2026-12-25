enum EffortRating { tooEasy, solid, maxedOut }

class PlannedExercise {
  const PlannedExercise({
    required this.id,
    required this.demoKey,
    required this.prKey,
    required this.name,
    required this.muscleKey,
    required this.sets,
    required this.targetReps,
    required this.unit,
    required this.restSec,
    required this.cues,
    this.completedSets = 0,
    this.totalLoggedReps = 0,
    this.easySetsCount = 0,
  });

  final String id;
  final String demoKey; // 18 distinct 3D biomechanical demo keys
  final String prKey;   // pushup | pullup | squat | plank
  final String name;
  final String muscleKey;
  final int sets;
  final int targetReps;
  final String unit; // reps | sec
  final int restSec;
  final List<String> cues;
  final int completedSets;
  final int totalLoggedReps;
  final int easySetsCount;

  bool get isCompleted => completedSets >= sets;

  PlannedExercise copyWith({
    String? demoKey,
    String? name,
    int? sets,
    int? targetReps,
    int? restSec,
    List<String>? cues,
    int? completedSets,
    int? totalLoggedReps,
    int? easySetsCount,
  }) =>
      PlannedExercise(
        id: id,
        demoKey: demoKey ?? this.demoKey,
        prKey: prKey,
        name: name ?? this.name,
        muscleKey: muscleKey,
        sets: sets ?? this.sets,
        targetReps: targetReps ?? this.targetReps,
        unit: unit,
        restSec: restSec ?? this.restSec,
        cues: cues ?? this.cues,
        completedSets: completedSets ?? this.completedSets,
        totalLoggedReps: totalLoggedReps ?? this.totalLoggedReps,
        easySetsCount: easySetsCount ?? this.easySetsCount,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'demoKey': demoKey,
        'prKey': prKey,
        'name': name,
        'muscleKey': muscleKey,
        'sets': sets,
        'targetReps': targetReps,
        'unit': unit,
        'restSec': restSec,
        'cues': cues,
        'completedSets': completedSets,
        'totalLoggedReps': totalLoggedReps,
        'easySetsCount': easySetsCount,
      };

  factory PlannedExercise.fromJson(Map<String, dynamic> j) => PlannedExercise(
        id: j['id'] as String,
        demoKey: j['demoKey'] as String? ?? 'pushup',
        prKey: j['prKey'] as String? ?? 'pushup',
        name: j['name'] as String,
        muscleKey: j['muscleKey'] as String? ?? 'chest',
        sets: (j['sets'] as num).toInt(),
        targetReps: (j['targetReps'] as num).toInt(),
        unit: j['unit'] as String? ?? 'reps',
        restSec: (j['restSec'] as num?)?.toInt() ?? 60,
        cues: (j['cues'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        completedSets: (j['completedSets'] as num?)?.toInt() ?? 0,
        totalLoggedReps: (j['totalLoggedReps'] as num?)?.toInt() ?? 0,
        easySetsCount: (j['easySetsCount'] as num?)?.toInt() ?? 0,
      );
}

class DailyQuest {
  const DailyQuest({
    required this.dayNumber,
    required this.splitIndex,
    required this.title,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.exercises,
    required this.estimatedMinutes,
    this.aiAdaptationNote,
  });

  final int dayNumber;
  final int splitIndex;
  final String title;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<PlannedExercise> exercises;
  final int estimatedMinutes;
  final String? aiAdaptationNote;

  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);
  int get completedSets => exercises.fold(0, (a, e) => a + e.completedSets);
  int get targetVolume => exercises.fold(0, (a, e) => a + (e.sets * e.targetReps));
  bool get isCleared => exercises.isNotEmpty && exercises.every((e) => e.isCompleted);

  List<String> get completedMuscles =>
      exercises.where((e) => e.isCompleted).map((e) => e.muscleKey).toSet().toList();

  DailyQuest copyWith({
    int? dayNumber,
    int? splitIndex,
    String? title,
    List<String>? primaryMuscles,
    List<String>? secondaryMuscles,
    List<PlannedExercise>? exercises,
    int? estimatedMinutes,
    String? aiAdaptationNote,
    bool clearNote = false,
  }) =>
      DailyQuest(
        dayNumber: dayNumber ?? this.dayNumber,
        splitIndex: splitIndex ?? this.splitIndex,
        title: title ?? this.title,
        primaryMuscles: primaryMuscles ?? this.primaryMuscles,
        secondaryMuscles: secondaryMuscles ?? this.secondaryMuscles,
        exercises: exercises ?? this.exercises,
        estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
        aiAdaptationNote: clearNote ? null : (aiAdaptationNote ?? this.aiAdaptationNote),
      );

  Map<String, dynamic> toJson() => {
        'dayNumber': dayNumber,
        'splitIndex': splitIndex,
        'title': title,
        'primaryMuscles': primaryMuscles,
        'secondaryMuscles': secondaryMuscles,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'estimatedMinutes': estimatedMinutes,
        'aiAdaptationNote': aiAdaptationNote,
      };

  factory DailyQuest.fromJson(Map<String, dynamic> j) => DailyQuest(
        dayNumber: (j['dayNumber'] as num?)?.toInt() ?? 1,
        splitIndex: (j['splitIndex'] as num?)?.toInt() ?? 0,
        title: j['title'] as String? ?? 'UPPER PUSH & CORE',
        primaryMuscles: (j['primaryMuscles'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        secondaryMuscles: (j['secondaryMuscles'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        exercises: (j['exercises'] as List<dynamic>? ?? [])
            .map((e) => PlannedExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
        estimatedMinutes: (j['estimatedMinutes'] as num?)?.toInt() ?? 30,
        aiAdaptationNote: j['aiAdaptationNote'] as String?,
      );
}

class PrTrialState {
  const PrTrialState({
    required this.lastPrDateIso,
    this.consecutiveEasyLogs = 0,
    this.earlyTrialUnlocked = false,
  });

  final String lastPrDateIso;
  final int consecutiveEasyLogs;
  final bool earlyTrialUnlocked;

  int get daysUntilMonthly {
    final last = DateTime.tryParse(lastPrDateIso) ?? DateTime.now();
    final elapsed = DateTime.now().difference(last).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  bool get isTrialReady => earlyTrialUnlocked || daysUntilMonthly == 0;

  PrTrialState copyWith({
    String? lastPrDateIso,
    int? consecutiveEasyLogs,
    bool? earlyTrialUnlocked,
  }) =>
      PrTrialState(
        lastPrDateIso: lastPrDateIso ?? this.lastPrDateIso,
        consecutiveEasyLogs: consecutiveEasyLogs ?? this.consecutiveEasyLogs,
        earlyTrialUnlocked: earlyTrialUnlocked ?? this.earlyTrialUnlocked,
      );

  Map<String, dynamic> toJson() => {
        'lastPrDateIso': lastPrDateIso,
        'consecutiveEasyLogs': consecutiveEasyLogs,
        'earlyTrialUnlocked': earlyTrialUnlocked,
      };

  factory PrTrialState.fromJson(Map<String, dynamic> j) => PrTrialState(
        lastPrDateIso:
            j['lastPrDateIso'] as String? ?? DateTime.now().subtract(const Duration(days: 25)).toIso8601String(),
        consecutiveEasyLogs: (j['consecutiveEasyLogs'] as num?)?.toInt() ?? 0,
        earlyTrialUnlocked: j['earlyTrialUnlocked'] as bool? ?? false,
      );
}
