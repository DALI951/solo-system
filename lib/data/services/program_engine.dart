import '../../domain/models/athlete_profile.dart';
import '../../domain/models/workout_plan.dart';

class ProgressionPrescription {
  const ProgressionPrescription({
    required this.exerciseName,
    required this.demoKey,
    required this.sets,
    required this.targetReps,
    required this.unit,
    required this.restSec,
    required this.note,
    required this.cues,
  });

  final String exerciseName;
  final String demoKey;
  final int sets;
  final int targetReps;
  final String unit;
  final int restSec;
  final String note;
  final List<String> cues;
}

class MovementCatalogItem {
  const MovementCatalogItem({
    required this.demoKey,
    required this.name,
    required this.muscleKey,
    required this.muscleLabel,
    required this.prKey,
    required this.cues,
  });

  final String demoKey;
  final String name;
  final String muscleKey;
  final String muscleLabel;
  final String prKey;
  final List<String> cues;
}

/// Deterministic exercise-science calculation engine:
/// - Tracks 20 anatomical muscles with real primary/synergist mapping
/// - Assigns a distinct, biomechanically accurate 3D demoKey to EVERY single movement!
class ProgramEngine {
  /// Full 18-Movement Biomechanical Library (each has its OWN unique 3D skeletal animation & 2D schematic!)
  static const List<MovementCatalogItem> movementLibrary = [
    MovementCatalogItem(
      demoKey: 'pushup',
      name: 'Standard Push-Ups',
      muscleKey: 'chest',
      muscleLabel: 'Mid/Lower Chest · Triceps · Serratus',
      prKey: 'pushup',
      cues: ['Elbows ~45° from ribs', 'Chest lowers cleanly to floor', 'Rigid straight plank line'],
    ),
    MovementCatalogItem(
      demoKey: 'incline_pushup',
      name: 'Incline Push-Ups',
      muscleKey: 'upper_chest',
      muscleLabel: 'Lower/Mid Chest · Front Delts',
      prKey: 'pushup',
      cues: ['Hands braced on sturdy bench', 'Lower chest cleanly to edge', 'Full elbow lockout at top'],
    ),
    MovementCatalogItem(
      demoKey: 'diamond_pushup',
      name: 'Diamond Push-Ups',
      muscleKey: 'upper_chest',
      muscleLabel: 'Triceps · Inner & Upper Chest',
      prKey: 'pushup',
      cues: ['Hands close beneath sternum', 'Keep elbows tight to ribs', 'Controlled 2s lower'],
    ),
    MovementCatalogItem(
      demoKey: 'pike_pushup',
      name: 'Pike Push-Ups',
      muscleKey: 'front_delts',
      muscleLabel: 'Front & Side Delts · Upper Chest · Traps',
      prKey: 'pushup',
      cues: ['Hips high in inverted V', 'Head dips forward of hands', 'Press straight back up'],
    ),
    MovementCatalogItem(
      demoKey: 'bench_dips',
      name: 'Bench / Tricep Dips',
      muscleKey: 'triceps',
      muscleLabel: 'Triceps Horseshoe · Front Delts',
      prKey: 'pushup',
      cues: ['Shoulders pressed down away from ears', 'Drop hips smoothly to 90° elbows', 'Lock out triceps hard'],
    ),
    MovementCatalogItem(
      demoKey: 'lateral_raise',
      name: 'Lateral Raises',
      muscleKey: 'side_delts',
      muscleLabel: 'Side Delts · Upper Traps',
      prKey: 'pushup',
      cues: ['Slight soft elbow bend', 'Sweep arms out to 90° height', 'Slow 2s controlled lower'],
    ),
    MovementCatalogItem(
      demoKey: 'pullup',
      name: 'Wide-Grip Pull-Ups',
      muscleKey: 'lats',
      muscleLabel: 'Lats · Mid Back · Rear Delts · Traps',
      prKey: 'pullup',
      cues: ['Full dead-hang start', 'Drive elbows wide down to ribs', 'Chin clearly clears bar'],
    ),
    MovementCatalogItem(
      demoKey: 'chinup',
      name: 'Supinated Chin-Ups',
      muscleKey: 'biceps',
      muscleLabel: 'Biceps · Forearms · Lower Lats',
      prKey: 'pullup',
      cues: ['Palms facing you shoulder-width', 'Pull elbows forward-down', 'Control the 2s eccentric'],
    ),
    MovementCatalogItem(
      demoKey: 'inverted_row',
      name: 'Inverted / Australian Rows',
      muscleKey: 'mid_back',
      muscleLabel: 'Mid Back · Rhomboids · Lats · Rear Delts',
      prKey: 'pullup',
      cues: ['Body straight supine under low bar', 'Pull sternum cleanly to bar', 'Squeeze shoulder blades 1s'],
    ),
    MovementCatalogItem(
      demoKey: 'bicep_curl',
      name: 'Strict Bicep Curls',
      muscleKey: 'biceps',
      muscleLabel: 'Biceps Brachii · Forearms',
      prKey: 'pullup',
      cues: ['Pin upper arms at ribs', 'Zero torso swing', 'Squeeze biceps hard at top'],
    ),
    MovementCatalogItem(
      demoKey: 'superman',
      name: 'Superman Back Extensions',
      muscleKey: 'lower_back',
      muscleLabel: 'Lower Back Erectors · Glutes · Rear Delts',
      prKey: 'plank',
      cues: ['Lie prone arms extended ahead', 'Lift chest & straight legs together', 'Pause 1s at arch peak'],
    ),
    MovementCatalogItem(
      demoKey: 'squat',
      name: 'Bodyweight Squats',
      muscleKey: 'quads',
      muscleLabel: 'Quads (VMO) · Glutes · Hamstrings',
      prKey: 'squat',
      cues: ['Knees track cleanly over toes', 'Hips sit back below parallel', 'Drive through mid-foot'],
    ),
    MovementCatalogItem(
      demoKey: 'bulgarian_squat',
      name: 'Bulgarian Split Squats',
      muscleKey: 'quads',
      muscleLabel: 'Quads · Glutes · Hamstrings · Obliques',
      prKey: 'squat',
      cues: ['Rear foot elevated behind on bench', 'Drop vertically to 90° front knee', 'Drive tall through front heel'],
    ),
    MovementCatalogItem(
      demoKey: 'lunge',
      name: 'Alternating Lunges',
      muscleKey: 'hamstrings',
      muscleLabel: 'Quads · Glutes · Hamstrings · Calves',
      prKey: 'squat',
      cues: ['Step smoothly into 90°/90° split', 'Keep chest tall & upright', 'Alternate left & right cleanly'],
    ),
    MovementCatalogItem(
      demoKey: 'glute_bridge',
      name: 'Glute Bridges',
      muscleKey: 'glutes',
      muscleLabel: 'Glutes · Hamstrings · Lower Back',
      prKey: 'squat',
      cues: ['Lie flat on back, knees bent', 'Drive pelvis up into straight bridge', 'Squeeze glutes 1s at peak'],
    ),
    MovementCatalogItem(
      demoKey: 'calf_raise',
      name: 'Standing Calf Raises',
      muscleKey: 'calves',
      muscleLabel: 'Calves (Gastrocnemius & Soleus)',
      prKey: 'squat',
      cues: ['Rise high onto balls of feet', 'Pause 1s at peak ankle flex', 'Slow full stretch downward'],
    ),
    MovementCatalogItem(
      demoKey: 'plank',
      name: 'Hollow Forearm Plank',
      muscleKey: 'upper_abs',
      muscleLabel: 'Upper & Lower Abs · Serratus · Obliques',
      prKey: 'plank',
      cues: ['Posterior pelvic tilt (tuck tail)', 'Squeeze glutes & quads hard', 'Steady controlled breathing'],
    ),
    MovementCatalogItem(
      demoKey: 'side_plank',
      name: 'Side Plank Hold',
      muscleKey: 'obliques',
      muscleLabel: 'External Obliques · Serratus · Side Delts',
      prKey: 'plank',
      cues: ['Stack ankles & lock hips high', 'Elbow directly beneath shoulder', 'Keep head-to-heel line straight'],
    ),
    MovementCatalogItem(
      demoKey: 'leg_raise',
      name: 'Lying Leg Raises',
      muscleKey: 'lower_abs',
      muscleLabel: 'Lower Abs · Upper Abs · Hip Flexors',
      prKey: 'plank',
      cues: ['Press lower back flat into floor', 'Lift straight legs cleanly to 90°', 'Lower slowly without arching'],
    ),
    MovementCatalogItem(
      demoKey: 'burpee',
      name: 'Conditioning Burpees',
      muscleKey: 'serratus',
      muscleLabel: 'Full-Body Conditioning · Legs · Push · Core',
      prKey: 'squat',
      cues: ['Drop cleanly into squat & plank', 'Snap feet back under hips', 'Explosive vertical jump & reach'],
    ),
  ];

  static String bestDemoForMuscle(String muscleKey) => switch (muscleKey) {
        'upper_chest' => 'diamond_pushup',
        'chest' => 'pushup',
        'front_delts' => 'pike_pushup',
        'side_delts' => 'lateral_raise',
        'rear_delts' => 'inverted_row',
        'biceps' => 'bicep_curl',
        'triceps' => 'bench_dips',
        'forearms' => 'chinup',
        'upper_abs' => 'plank',
        'lower_abs' => 'leg_raise',
        'obliques' => 'side_plank',
        'serratus' => 'pushup',
        'traps' => 'pullup',
        'mid_back' => 'inverted_row',
        'lats' => 'pullup',
        'lower_back' => 'superman',
        'glutes' => 'glute_bridge',
        'quads' => 'squat',
        'hamstrings' => 'lunge',
        'calves' => 'calf_raise',
        _ => 'pushup',
      };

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
          demoKey: 'incline_pushup',
          sets: 3,
          targetReps: 8,
          unit: 'reps',
          restSec: 75,
          note: '0 standard push-ups → safe incline ramp to build full-ROM press strength',
          cues: const ['Hands elevated on sturdy bench', 'Elbows ~45°', 'Rigid straight plank line'],
        );
      }
      if (maxReps < 10) {
        final reps = (maxReps * 0.65).round().clamp(4, 8);
        return ProgressionPrescription(
          exerciseName: soreWrist ? 'Neutral-Grip Push-Ups' : 'Strict Tempo Push-Ups',
          demoKey: 'pushup',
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
          demoKey: 'diamond_pushup',
          sets: setsBase,
          targetReps: reps,
          unit: 'reps',
          restSec: restBase,
          note: '30+ max detected → higher leverage variation for strength & hypertrophy',
          cues: const ['Hands close beneath sternum', 'Keep elbows tucked', 'Pause 1s at bottom'],
        );
      }
      final ratio = isEndurance ? 0.65 : (isStrength ? 0.78 : 0.72);
      final reps = (maxReps * ratio).round().clamp(8, isEndurance ? 35 : 24);
      return ProgressionPrescription(
        exerciseName: soreWrist ? 'Knuckle / Neutral Push-Ups' : 'Standard Push-Ups',
        demoKey: 'pushup',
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
          exerciseName: profile.gear.contains('Resistance Bands') ? 'Band Lat Rows' : 'Inverted / Table Rows',
          demoKey: 'inverted_row',
          sets: setsBase,
          targetReps: reps,
          unit: 'reps',
          restSec: restBase,
          note: 'No pull-up bar selected → zero-bar horizontal pulling progression',
          cues: const ['Squeeze shoulder blades', 'Pull sternum to bar', '2s controlled lower'],
        );
      }
      if (maxReps <= 0) {
        return const ProgressionPrescription(
          exerciseName: 'Inverted Rows + 4s Negatives',
          demoKey: 'inverted_row',
          sets: 4,
          targetReps: 6,
          unit: 'reps',
          restSec: 90,
          note: '0 pull-ups detected → horizontal row + eccentric ladder toward your first strict pull-up',
          cues: ['Body straight under low bar', 'Pull chest cleanly up', 'Lower slowly for 4s'],
        );
      }
      final reps = (maxReps * 0.70).round().clamp(3, 14);
      return ProgressionPrescription(
        exerciseName: maxReps > 16 ? 'Chest-to-Bar Pull-Ups' : 'Strict Pull-Ups',
        demoKey: 'pullup',
        sets: setsBase,
        targetReps: reps,
        unit: 'reps',
        restSec: restBase + 15,
        note: '70% max volume for back width & pulling strength',
        cues: const ['Full dead hang start', 'Drive elbows wide down', 'Chin clearly above bar'],
      );
    }

    if (key == 'squat') {
      final soreKnees = profile.injuries.contains('Knees');
      final ratio = highBmi || soreKnees ? 0.55 : 0.68;
      final reps = (maxReps * ratio).round().clamp(10, 32);
      final useBulgarian = !soreKnees && maxReps > 55 && !isEndurance;
      return ProgressionPrescription(
        exerciseName: soreKnees
            ? 'Controlled Box Squats'
            : (useBulgarian ? 'Bulgarian Split Squats' : 'Bodyweight Squats'),
        demoKey: useBulgarian ? 'bulgarian_squat' : 'squat',
        sets: setsBase,
        targetReps: useBulgarian ? 14 : reps,
        unit: 'reps',
        restSec: restBase,
        note: soreKnees
            ? 'Knee-safe box depth & controlled tempo'
            : (highBmi ? 'Joint-friendly BMI-scaled leg volume' : 'Full-ROM athletic lower-body stimulus'),
        cues: useBulgarian
            ? const ['Rear foot elevated on bench', 'Drop vertically to 90°', 'Drive through front heel']
            : const ['Knees track over toes', 'Hips drop below parallel', 'Drive through mid-foot'],
      );
    }

    // Core / Plank
    final sec = (maxReps * 0.75).round().clamp(25, 90);
    return ProgressionPrescription(
      exerciseName: 'Hollow Forearm Plank',
      demoKey: 'plank',
      sets: 3,
      targetReps: sec,
      unit: 'sec',
      restSec: 45,
      note: 'Anti-extension core strength at 75% of max hold',
      cues: const ['Posterior pelvic tilt', 'Squeeze glutes & quads', 'Steady nasal breathing'],
    );
  }

  /// Generates a complete Daily Quest where EVERY exercise has its OWN distinct, accurate 3D demoKey!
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
      // Day A: Upper Push & Core (5 distinct biomechanical movements!)
      final soreShoulder = profile.injuries.contains('Shoulders');
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'UPPER PUSH & CORE',
        primaryMuscles: const ['chest', 'upper_chest', 'front_delts', 'triceps', 'upper_abs', 'obliques'],
        secondaryMuscles: const ['side_delts', 'serratus', 'lower_abs', 'forearms'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_push_1',
            demoKey: pushRx.demoKey,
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
            demoKey: soreShoulder ? 'lateral_raise' : 'pike_pushup',
            prKey: 'pushup',
            name: soreShoulder ? 'Controlled Lateral Raises' : 'Pike Push-Ups',
            muscleKey: soreShoulder ? 'side_delts' : 'front_delts',
            sets: 3,
            targetReps: soreShoulder ? 14 : (pushRx.targetReps * 0.68).round().clamp(6, 15),
            unit: 'reps',
            restSec: pushRx.restSec,
            cues: soreShoulder
                ? const ['Soft elbow bend', 'Raise cleanly to 90° height', 'Zero shrugging']
                : const ['Hips high in inverted V', 'Head dips forward of hands', 'Press straight back up'],
          ),
          PlannedExercise(
            id: 'ex_push_3',
            demoKey: 'bench_dips',
            prKey: 'pushup',
            name: 'Bench / Tricep Dips',
            muscleKey: 'triceps',
            sets: 3,
            targetReps: (pushRx.targetReps * 0.85).round().clamp(8, 20),
            unit: 'reps',
            restSec: 60,
            cues: const ['Keep shoulders down away from ears', 'Lower hips to 90° elbows', 'Lock out triceps hard'],
          ),
          PlannedExercise(
            id: 'ex_push_4',
            demoKey: 'plank',
            prKey: 'plank',
            name: coreRx.exerciseName,
            muscleKey: 'upper_abs',
            sets: coreRx.sets,
            targetReps: coreRx.targetReps,
            unit: coreRx.unit,
            restSec: coreRx.restSec,
            cues: coreRx.cues,
          ),
          PlannedExercise(
            id: 'ex_push_5',
            demoKey: 'side_plank',
            prKey: 'plank',
            name: 'Side Plank Hold (Each Side)',
            muscleKey: 'obliques',
            sets: 2,
            targetReps: (coreRx.targetReps * 0.65).round().clamp(20, 50),
            unit: 'sec',
            restSec: 40,
            cues: const ['Stack feet & lift hips high', 'Elbow directly under shoulder', 'Brace obliques tight'],
          ),
        ],
      );
    } else if (split == 1) {
      // Day B: Pull, Back, Arms & Lower Abs (4 distinct biomechanical movements!)
      final hasBar = profile.gear.contains('Pull-Up Bar');
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'BACK, ARMS & POSTERIOR',
        primaryMuscles: const ['lats', 'mid_back', 'traps', 'biceps', 'lower_back', 'lower_abs'],
        secondaryMuscles: const ['rear_delts', 'forearms', 'upper_abs', 'glutes'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_pull_1',
            demoKey: pullRx.demoKey,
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
            demoKey: hasBar ? 'chinup' : 'bicep_curl',
            prKey: 'pullup',
            name: hasBar ? 'Supinated Chin-Ups' : 'Strict Bicep Curls',
            muscleKey: 'biceps',
            sets: 3,
            targetReps: hasBar ? (pullRx.targetReps * 0.9).round().clamp(4, 14) : 14,
            unit: 'reps',
            restSec: 65,
            cues: hasBar
                ? const ['Supinated grip shoulder-width', 'Drive elbows forward-down', 'Control 2s descent']
                : const ['Pin elbows tightly at ribs', 'Zero body swing', 'Squeeze peak biceps 1s'],
          ),
          PlannedExercise(
            id: 'ex_pull_3',
            demoKey: 'superman',
            prKey: 'plank',
            name: 'Superman Back Extensions',
            muscleKey: 'lower_back',
            sets: 3,
            targetReps: 14,
            unit: 'reps',
            restSec: 45,
            cues: const ['Lie flat prone arms extended', 'Lift chest & straight legs together', 'Pause 1s at arch peak'],
          ),
          PlannedExercise(
            id: 'ex_pull_4',
            demoKey: 'leg_raise',
            prKey: 'plank',
            name: 'Lying Leg Raises',
            muscleKey: 'lower_abs',
            sets: 3,
            targetReps: 14,
            unit: 'reps',
            restSec: 45,
            cues: const ['Keep lower back pressed flat', 'Raise straight legs to 90°', 'Lower slowly under control'],
          ),
        ],
      );
    } else {
      // Day C: Legs, Glutes, Calves & Conditioning (5 distinct biomechanical movements!)
      final soreKnees = profile.injuries.contains('Knees');
      return DailyQuest(
        dayNumber: dayNumber,
        splitIndex: split,
        title: 'LEGS & CONDITIONING',
        primaryMuscles: const ['quads', 'hamstrings', 'glutes', 'calves', 'upper_abs'],
        secondaryMuscles: const ['lower_back', 'obliques', 'lower_abs', 'serratus'],
        estimatedMinutes: profile.sessionMinutes,
        exercises: [
          PlannedExercise(
            id: 'ex_leg_1',
            demoKey: legRx.demoKey,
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
            demoKey: 'lunge',
            prKey: 'squat',
            name: 'Alternating Forward Lunges',
            muscleKey: 'hamstrings',
            sets: 3,
            targetReps: 16,
            unit: 'reps',
            restSec: 60,
            cues: const ['Step cleanly into 90°/90° knees', 'Keep torso tall & balanced', 'Drive through front foot'],
          ),
          PlannedExercise(
            id: 'ex_leg_3',
            demoKey: 'glute_bridge',
            prKey: 'squat',
            name: 'Glute Bridges',
            muscleKey: 'glutes',
            sets: 3,
            targetReps: 16,
            unit: 'reps',
            restSec: 50,
            cues: const ['Lie flat supine, knees bent', 'Drive hips high into straight bridge', 'Pause 1s squeezing glutes'],
          ),
          PlannedExercise(
            id: 'ex_leg_4',
            demoKey: 'calf_raise',
            prKey: 'squat',
            name: 'Standing Calf Raises',
            muscleKey: 'calves',
            sets: 3,
            targetReps: 22,
            unit: 'reps',
            restSec: 40,
            cues: const ['Rise high onto balls of feet', 'Pause 1s at peak contraction', 'Controlled full lower'],
          ),
          PlannedExercise(
            id: 'ex_leg_5',
            demoKey: soreKnees ? 'plank' : 'burpee',
            prKey: soreKnees ? 'plank' : 'squat',
            name: soreKnees ? coreRx.exerciseName : 'Conditioning Burpees',
            muscleKey: 'upper_abs',
            sets: 3,
            targetReps: soreKnees ? coreRx.targetReps : 10,
            unit: soreKnees ? 'sec' : 'reps',
            restSec: 55,
            cues: soreKnees
                ? coreRx.cues
                : const ['Drop cleanly into plank', 'Snap feet forward under hips', 'Explosive vertical jump'],
          ),
        ],
      );
    }
  }

  /// Complete 20-Muscle Recovery Map
  static Map<String, int> defaultRecoveryMap() => {
        'upper_chest': 98,
        'chest': 98,
        'front_delts': 94,
        'side_delts': 95,
        'rear_delts': 82,
        'biceps': 92,
        'triceps': 96,
        'forearms': 90,
        'upper_abs': 95,
        'lower_abs': 94,
        'obliques': 93,
        'serratus': 96,
        'traps': 78,
        'mid_back': 76,
        'lats': 72,
        'lower_back': 84,
        'glutes': 46,
        'quads': 40,
        'hamstrings': 44,
        'calves': 66,
      };
}
