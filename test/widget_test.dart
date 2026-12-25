import 'package:flutter_test/flutter_test.dart';
import 'package:solo_system/data/services/program_engine.dart';
import 'package:solo_system/domain/models/athlete_profile.dart';
import 'package:solo_system/domain/models/workout_plan.dart';

void main() {
  group('ProgramEngine exercise-science scaling', () {
    test('0 push-ups steps down safely to Incline Push-Ups', () {
      const profile = AthleteProfile(primaryGoal: 'Build Muscle');
      final rx = ProgramEngine.prescribeMovement('pushup', 0, profile);
      expect(rx.exerciseName, contains('Incline'));
      expect(rx.sets, 3);
      expect(rx.targetReps, 8);
    });

    test('35+ push-ups steps up to harder Diamond/Archer variation for Build Muscle', () {
      const profile = AthleteProfile(primaryGoal: 'Build Muscle');
      final rx = ProgramEngine.prescribeMovement('pushup', 38, profile);
      expect(rx.exerciseName, contains('Diamond'));
    });

    test('Wrist injury flag swaps push-ups to neutral/knuckle variation', () {
      const profile = AthleteProfile(injuries: ['Wrists']);
      final rx = ProgramEngine.prescribeMovement('pushup', 20, profile);
      expect(rx.exerciseName, contains('Knuckle'));
    });

    test('0 pull-ups with bar prescribes Inverted Rows + Negatives', () {
      const profile = AthleteProfile(gear: ['Bodyweight', 'Pull-Up Bar']);
      final rx = ProgramEngine.prescribeMovement('pullup', 0, profile);
      expect(rx.exerciseName, contains('Negatives'));
    });

    test('Generates valid DailyQuest with primary muscles and exercises', () {
      const profile = AthleteProfile(heightCm: 180, weightKg: 78);
      final q = ProgramEngine.generateDailyQuest(profile, dayNumber: 1, splitIndex: 0);
      expect(q.title, 'UPPER PUSH & CORE');
      expect(q.primaryMuscles, contains('chest'));
      expect(q.exercises.length, greaterThanOrEqualTo(3));
    });

    test('PR trial triggers when monthly cadence or early breakthrough unlocked', () {
      final notDue = PrTrialState(
        lastPrDateIso: DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
        consecutiveEasyLogs: 1,
        earlyTrialUnlocked: false,
      );
      expect(notDue.isTrialReady, isFalse);

      final early = notDue.copyWith(consecutiveEasyLogs: 3, earlyTrialUnlocked: true);
      expect(early.isTrialReady, isTrue);

      final monthly = PrTrialState(
        lastPrDateIso: DateTime.now().subtract(const Duration(days: 31)).toIso8601String(),
      );
      expect(monthly.isTrialReady, isTrue);
    });
  });
}
