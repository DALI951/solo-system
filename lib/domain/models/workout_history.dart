/// Real persisted training history & daily physiological readiness check-in.
class WorkoutLogEntry {
  const WorkoutLogEntry({
    required this.id,
    required this.timestampIso,
    required this.title,
    required this.mode, // quest | dungeon | freestyle | pr
    required this.totalReps,
    required this.totalSets,
    required this.durationSec,
    required this.xpEarned,
    this.musclesHit = const [],
    this.highlightNote,
  });

  final String id;
  final String timestampIso;
  final String title;
  final String mode;
  final int totalReps;
  final int totalSets;
  final int durationSec;
  final int xpEarned;
  final List<String> musclesHit;
  final String? highlightNote;

  DateTime get timestamp => DateTime.tryParse(timestampIso) ?? DateTime.now();

  String get modeBadge => switch (mode) {
        'dungeon' => 'DUNGEON RAID',
        'pr' => 'PR BREAKTHROUGH',
        'freestyle' => 'FREESTYLE',
        _ => 'DAILY QUEST',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestampIso': timestampIso,
        'title': title,
        'mode': mode,
        'totalReps': totalReps,
        'totalSets': totalSets,
        'durationSec': durationSec,
        'xpEarned': xpEarned,
        'musclesHit': musclesHit,
        'highlightNote': highlightNote,
      };

  factory WorkoutLogEntry.fromJson(Map<String, dynamic> j) => WorkoutLogEntry(
        id: j['id'] as String? ?? 'log_${DateTime.now().millisecondsSinceEpoch}',
        timestampIso: j['timestampIso'] as String? ?? DateTime.now().toIso8601String(),
        title: j['title'] as String? ?? 'Training Session',
        mode: j['mode'] as String? ?? 'quest',
        totalReps: (j['totalReps'] as num?)?.toInt() ?? 0,
        totalSets: (j['totalSets'] as num?)?.toInt() ?? 1,
        durationSec: (j['durationSec'] as num?)?.toInt() ?? 0,
        xpEarned: (j['xpEarned'] as num?)?.toInt() ?? 0,
        musclesHit: (j['musclesHit'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        highlightNote: j['highlightNote'] as String?,
      );
}

class DailyReadinessCheck {
  const DailyReadinessCheck({
    required this.dateKey, // YYYY-MM-DD
    required this.sleepScore, // 1..5
    required this.energyScore, // 1..5
    required this.sorenessScore, // 1..5 (5 = fresh, 1 = very sore)
  });

  final String dateKey;
  final int sleepScore;
  final int energyScore;
  final int sorenessScore;

  int get scorePct {
    final weighted = (sleepScore * 0.40 + energyScore * 0.35 + sorenessScore * 0.25) / 5.0;
    return (weighted * 100).round().clamp(15, 100);
  }

  String get statusLabel {
    final s = scorePct;
    if (s >= 82) return 'PEAK CONDITION';
    if (s >= 64) return 'COMBAT READY';
    if (s >= 45) return 'MODERATE FATIGUE';
    return 'RECOVERY ADVISED';
  }

  String get recommendation {
    final s = scorePct;
    if (s >= 82) return 'Green light for PR attempts, Dungeon Raids, or progressive overload.';
    if (s >= 64) return 'Ideal readiness for today\'s full Daily Quest prescription.';
    if (s >= 45) return 'Stick to clean controlled form; avoid grinding max failure reps.';
    return 'Tap AI Adapt → Low Sleep / Recovery Mode to trim volume 25% & protect your streak.';
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'sleepScore': sleepScore,
        'energyScore': energyScore,
        'sorenessScore': sorenessScore,
      };

  factory DailyReadinessCheck.fromJson(Map<String, dynamic> j) => DailyReadinessCheck(
        dateKey: j['dateKey'] as String? ?? '',
        sleepScore: (j['sleepScore'] as num?)?.toInt() ?? 4,
        energyScore: (j['energyScore'] as num?)?.toInt() ?? 4,
        sorenessScore: (j['sorenessScore'] as num?)?.toInt() ?? 4,
      );
}
