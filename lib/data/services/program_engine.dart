import '../../domain/models/athlete_profile.dart';
import '../../domain/models/workout_plan.dart';

class ProgressionPrescription {
  const ProgressionPrescription({
    required this.exerciseName,
    required this.sets,
    required this.targetReps,
    required this.unit,
    required this.restSec,
    required this.note,
    required this.cues,
  });

  final String exerciseName;
  final int sets;
  final int targetReps;
  final String unit;
  final int restSec;
  final String note;
  final List<String> cues;
}

/// Deterministic exercise-science calculation engine:
/// - Scales working sets & regressions/progressions from 1-set maxes, BMI, goals, gear & joint flags.
/// - Generates rotating training splits and tracks per-muscle recovery.
class ProgramEngine {
  /// Evaluates starting prescription for a given movement pattern & user profile.
  static ProgressionPrescription prescribeMovement(
    String key,
    int maxReps,
    AthleteProfile profile,
  ) {
    final isEndurance = profile.primaryGoal == 'High-Rep Endurance';
    final isStrength = profile.primaryGoal == 'Max Strength';
    final isFatLoss = profile.primaryGoal == 'Fat Loss';
    final highBmi = profile.bmi >= 29.0;
    final setsBase = profile.sessionMinutes <= 20
        ? 3
        : (profile.sessionMinutes >= 45 ? 5 : 4);
    final restBase = isEndurance || isFatLoss ? 45 : (isStrength ? 105 : 75);

    if (key == 'pushup') {
      final soreWrist = profile.injuries.contains('Wrists');
      final soreShoulder = profile.injuries.contains('Shoulders');
      if (maxReps <= 0) {
        return ProgressionPrescription(
          exerciseName: soreWrist ? 'Knuckle Incline Push-Ups' : 'Incline Push-Ups',
          sets: 3,
          targetReps: 8,
          unit: 'reps',
          restSec: 75,
          note: '0 standard push-ups → safe incline ramp to build full-ROM press strength',
          cues: const ['Hands elevated on sturdy surface', 'Elbows ~45°', 'Rigid straight plank line'],
        );
      }
      if (maxReps < 10) {
        final reps = (maxReps * 0.65).round().clamp(4, 8);
        return ProgressionPrescription(
          exerciseName: soreWrist ? 'Neutral-Grip Push-Ups' : 'Strict Tempo Push-Ups',
          sets: setsBase,
          targetReps: reps,
          unit: 'reps',
          restSec: restBase,
          note: 'Building clean foundational pressing strength (65% of max)',
          cues: const ['2s controlled lower', 'Chest touches bottom', 'Full lockout at top'],
        );
      }
      if (maxReps > 30 && !isEndurance && !soreShoulder) {
        final reps = (maxReps * 0.42).round().clamp(8, 18);
        return ProgressionPrescription(
          exerciseName: soreWrist ? 'Deficit Knuckle Push-Ups' : 'Diamond / Archer Push-Ups',
          sets: setsBase,
          targetReps: reps,
          unit: 'reps',
          restSec: restBase,
          note: '30+ max detected → higher leverage variation for strength & hypertrophy',
          cues: const ['Controlled 2s eccentric', 'Keep elbows tucked', 'Pause 1s at bottom'],
        );
      }
      final ratio = isEndurance ? 0.65 : (isStrength ? 0.78 : 0.72);
      final reps = (maxReps * ratio).round().clamp(8, isEndurance ? 35 : 24);
      return ProgressionPrescription(
        exerciseName: soreWrist ? 'Knuckle / Neutral Push-Ups' : 'Standard Push-Ups',
        sets: setsBase,
        targetReps: reps,
        unit: 'reps',
        restSec: restBase,
        note: soreWrist
            ? 'Wrist-safe neutral variation at ${(ratio * 100).round()}% max'
            : 'Calibrated at ${(ratio * 100).round()}% of your $maxReps-rep max',
        cues: const ['Elbows ~45° from ribs', 'Full chest depth', 'Brace abs & glutes'],
      );
    }

    if (key == 'pullup') {
      final hasBar = profile.gear.contains('Pull-Up Bar');
      if (!hasBar) {
        final reps = maxReps <= 0 ? 10 : (maxReps * 1.4).round().clamp(10, 20);
        return ProgressionPrescription(
          exerciseName: profile.gear.contains('Resistance Bands') ? 'Band Lat Rows' : 'Towel / Table Rows',
          sets: setsBase,
          targetReps: reps,
          unit: 'reps',
          restSec: restBase,
          note: 'No pull-up bar selected → zero-bar horizontal pulling progression',
          cues: const ['Squeeze shoulder blades', 'Pull elbows behind ribs', '2s controlled lower'],
        );
      }
      if (maxReps <= 0) {
        return const ProgressionPrescription(
          exerciseName: 'Inverted Rows + 4s Negatives',
          sets: 4,
          targetReps: 5,
          unit: 'reps',
          restSec: 90,
          note: '0 pull-ups detected → eccentric strength ladder toward your first strict pull-up',
          cues: ['Jump cleanly to top', 'Lower slowly for 4 full seconds', 'Depress shoulders'],
        );
      }
      final reps = (maxReps * 0.70).round().clamp(3, 14);
      return ProgressionPrescription(
        exerciseName: maxReps > 16 ? 'Chest-to-Bar Pull-Ups' : 'Strict Pull-Ups',
        sets: setsBase,
        targetReps: reps,
        unit: 'reps',
        restSec: restBase + 15,
        note: '70% max volume for back width & pulling strength',
        cues: const ['Full dead hang start', 'Drive elbows down', 'Chin clearly above bar'],
      );
    }

    if (key == 'squat') {
      final soreKnees = profile.injuries.contains('Knees');
      final ratio = highBmi || soreKnees ? 0.55 : 0.68;
      final reps = (maxReps * ratio).round().clamp(10, 32);
      return ProgressionPrescription(
        exerciseName: soreKnees
            ? 'Controlled Box Squats'
            : (maxReps > 55 && !isEndurance ? 'Bulgarian Split Squats' : 'Bodyweight Squats'),
        sets: setsBase,
        targetReps: soreKnees ? reps : (maxReps > 55 && !isEndurance ? 14 : reps),
        unit: 'reps',
        restSec: restBase,
        note: soreKnees
            ? 'Knee-safe box depth & controlled tempo'
            : (highBmi ? 'Joint-friendly BMI-scaled leg volume' : 'Full-ROM athletic lower-body stimulus'),
        cues: const ['Knees track over toes', 'Hips drop below parallel', 'Drive through mid-foot'],
      );
    }

    // Core / Plank
    final sec = (maxReps * 0.75).round().clamp(25, 90);
    return ProgressionPrescription(
      exerciseName: 'Hollow Forearm Plank',
      sets: 3,
      targetReps: sec,
      unit: 'sec',
      restSec: 45,
      note: 'Anti-extension core strength at 75% of max hold',
      cues: const ['Posterior pelvic tilt', 'Squeeze glutes & quads', 'Steady nasal breathing'],
    );
  }

  /// Generates a complete Daily Quest tailored to profile, dayNumber & split rotation.
  static DailyQuest generateDailyQuest(
    AthleteProfile profile, {
    required int dayNumber,
    required int splitIndex,
  }) {
    final split = splitIndex % 3;
    final pushRx = prescribeMovement('pushup', profile.prs['pushup'] ?? 20, profile);
    final pullRx = prescribeMovement('pullup', profile.prs['pullup'] ?? 6, profile);
    final legRx = prescribeMovement('squat', profile.prs['squat'] ?? 40, profile);
    final coreRx = prescribeMovement('plank', profile.prs['plank'] ?? 60, profile);

    if (split == 0) {
      // Day A: Upper Push & Core
      final soreShoulder = profile.injuries.contains('Shoulders');
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'UPPER PUSH & CORE',
        primaryMuscles: const ['chest', 'front_delts', 'triceps', 'abs'],
        secondaryMuscles: const ['obliques', 'forearms'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_push_1',
            demoKey: 'pushup',
            prKey: 'pushup',
            name: pushRx.exerciseName,
            muscleKey: 'chest',
            sets: pushRx.sets,
            targetReps: pushRx.targetReps,
            unit: pushRx.unit,
            restSec: pushRx.restSec,
            cues: pushRx.cues,
          ),
          PlannedExercise(
            id: 'ex_push_2',
            demoKey: 'pushup',
            prKey: 'pushup',
            name: soreShoulder ? 'Scapular Wall Slides + Incline Press' : 'Pike Push-Ups',
            muscleKey: 'front_delts',
            sets: 3,
            targetReps: soreShoulder ? 12 : (pushRx.targetReps * 0.7).round().clamp(6, 15),
            unit: 'reps',
            restSec: pushRx.restSec,
            cues: const ['Hips high in inverted V', 'Head travels forward of hands', 'Press straight back up'],
          ),
          PlannedExercise(
            id: 'ex_push_3',
            demoKey: 'pushup',
            prKey: 'pushup',
            name: 'Close-Grip / Bench Dips',
            muscleKey: 'triceps',
            sets: 3,
            targetReps: (pushRx.targetReps * 0.85).round().clamp(8, 20),
            unit: 'reps',
            restSec: 60,
            cues: const ['Keep shoulders down away from ears', 'Lower to 90° elbows', 'Lock out triceps hard'],
          ),
          PlannedExercise(
            id: 'ex_push_4',
            demoKey: 'plank',
            prKey: 'plank',
            name: coreRx.exerciseName,
            muscleKey: 'abs',
            sets: coreRx.sets,
            targetReps: coreRx.targetReps,
            unit: coreRx.unit,
            restSec: coreRx.restSec,
            cues: coreRx.cues,
          ),
        ],
      );
    } else if (split == 1) {
      // Day B: Pull & Posterior Chain
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'BACK, ARMS & CORE',
        primaryMuscles: const ['lats', 'traps', 'biceps', 'forearms'],
        secondaryMuscles: const ['lower_back', 'abs'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_pull_1',
            demoKey: 'pullup',
            prKey: 'pullup',
            name: pullRx.exerciseName,
            muscleKey: 'lats',
            sets: pullRx.sets,
            targetReps: pullRx.targetReps,
            unit: pullRx.unit,
            restSec: pullRx.restSec,
            cues: pullRx.cues,
          ),
          PlannedExercise(
            id: 'ex_pull_2',
            demoKey: 'pullup',
            prKey: 'pullup',
            name: profile.gear.contains('Pull-Up Bar') ? 'Chin-Up Holds / Bicep Rows' : 'Isometric Towel Curls',
            muscleKey: 'biceps',
            sets: 3,
            targetReps: (pullRx.targetReps * 1.1).round().clamp(6, 15),
            unit: 'reps',
            restSec: 60,
            cues: const ['Supinated grip', 'Zero body swing', 'Control the 2s descent'],
          ),
          PlannedExercise(
            id: 'ex_pull_3',
            demoKey: 'plank',
            prKey: 'plank',
            name: coreRx.exerciseName,
            muscleKey: 'abs',
            sets: coreRx.sets,
            targetReps: coreRx.targetReps,
            unit: coreRx.unit,
            restSec: coreRx.restSec,
            cues: coreRx.cues,
          ),
        ],
      );
    } else {
      // Day C: Legs & Conditioning
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'LEGS & CONDITIONING',
        primaryMuscles: const ['quads', 'glutes', 'hamstrings', 'calves'],
        secondaryMuscles: const ['abs', 'lower_back'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_leg_1',
            demoKey: 'squat',
            prKey: 'squat',
            name: legRx.exerciseName,
            muscleKey: 'quads',
            sets: legRx.sets,
            targetReps: legRx.targetReps,
            unit: legRx.unit,
            restSec: legRx.restSec,
            cues: legRx.cues,
          ),
          PlannedExercise(
            id: 'ex_leg_2',
            demoKey: 'squat',
            prKey: 'squat',
            name: 'Single-Leg Glute Bridges',
            muscleKey: 'glutes',
            sets: 3,
            targetReps: 14,
            unit: 'reps',
            restSec: 60,
            cues: const ['Drive through heel', 'Pause 1s at top hip extension', 'Keep ribs tucked'],
          ),
          PlannedExercise(
            id: 'ex_leg_3',
            demoKey: 'plank',
            prKey: 'plank',
            name: coreRx.exerciseName,
            muscleKey: 'abs',
            sets: coreRx.sets,
            targetReps: coreRx.targetReps,
            unit: coreRx.unit,
            restSec: coreRx.restSec,
            cues: coreRx.cues,
          ),
        ],
      );
    }
  }

  static Map<String, int> defaultRecoveryMap() => {
        'chest': 98,
        'front_delts': 94,
        'triceps': 96,
        'biceps': 92,
        'forearms': 90,
        'abs': 95,
        'obliques': 93,
        'traps': 78,
        'lats': 72,
        'lower_back': 84,
        'glutes': 46,
        'quads': 40,
        'hamstrings': 44,
        'calves': 66,
      };
}
