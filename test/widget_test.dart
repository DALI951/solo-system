import 'package:flutter_test/flutter_test.dart';
import 'package:solo_system/data/services/program_engine.dart';
import 'package:solo_system/data/services/solo_links.dart';
import 'package:solo_system/domain/models/athlete_profile.dart';
import 'package:solo_system/domain/models/workout_plan.dart';

void main() {
  group('ProgramEngine 20-muscle & distinct biomechanical movement verification', () {
    test('0 push-ups steps down safely to Incline Push-Ups with incline_pushup demoKey', () {
      const profile = AthleteProfile(primaryGoal: 'Build Muscle');
      final rx = ProgramEngine.prescribeMovement('pushup', 0, profile);
      expect(rx.exerciseName, contains('Incline'));
      expect(rx.demoKey, 'incline_pushup');
      expect(rx.sets, 3);
      expect(rx.targetReps, 8);
    });

    test('35+ push-ups steps up to Diamond/Archer with diamond_pushup demoKey', () {
      const profile = AthleteProfile(primaryGoal: 'Build Muscle');
      final rx = ProgramEngine.prescribeMovement('pushup', 38, profile);
      expect(rx.exerciseName, contains('Diamond'));
      expect(rx.demoKey, 'diamond_pushup');
    });

    test('Wrist injury flag swaps push-ups to neutral/knuckle variation', () {
      const profile = AthleteProfile(injuries: ['Wrists']);
      final rx = ProgramEngine.prescribeMovement('pushup', 20, profile);
      expect(rx.exerciseName, contains('Knuckle'));
    });

    test('0 pull-ups with bar prescribes Inverted Rows + Negatives with inverted_row demoKey', () {
      const profile = AthleteProfile(gear: ['Bodyweight', 'Pull-Up Bar']);
      final rx = ProgramEngine.prescribeMovement('pullup', 0, profile);
      expect(rx.exerciseName, contains('Negatives'));
      expect(rx.demoKey, 'inverted_row');
    });

    test('Every exercise within each split has a UNIQUE biomechanical demoKey (never duplicated!)', () {
      const profile = AthleteProfile(heightCm: 180, weightKg: 78);
      for (var split = 0; split < 3; split++) {
        final q = ProgramEngine.generateDailyQuest(profile, dayNumber: split + 1, splitIndex: split);
        final keys = q.exercises.map((e) => e.demoKey).toList();
        expect(keys.toSet().length, keys.length, reason: 'Split $split had duplicate demoKeys: $keys');
      }
    });

    test('Recovery map tracks all 20 distinct anatomical muscle groups', () {
      final rec = ProgramEngine.defaultRecoveryMap();
      expect(rec.length, 20);
      expect(rec.keys, containsAll([
        'upper_chest', 'chest', 'front_delts', 'side_delts', 'rear_delts',
        'biceps', 'triceps', 'forearms', 'upper_abs', 'lower_abs',
        'obliques', 'serratus', 'traps', 'mid_back', 'lats',
        'lower_back', 'glutes', 'quads', 'hamstrings', 'calves',
      ]));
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

    test('SoloLinks extracts friend/challenge codes from raw codes, https URLs & custom scheme links', () {
      expect(SoloLinks.extractCode('SL-A7K9M2'), 'SL-A7K9M2');
      expect(SoloLinks.extractCode('https://modali.powerpme.com/solo-system/invite/SL-A7K9M2'), 'SL-A7K9M2');
      expect(SoloLinks.extractCode('solosystem://invite/SL-A7K9M2'), 'SL-A7K9M2');
      expect(SoloLinks.extractCode('https://modali.powerpme.com/solo-system/c/CH-8F4Q2P'), 'CH-8F4Q2P');
      expect(SoloLinks.extractCode('solosystem://challenge/CH-8F4Q2P'), 'CH-8F4Q2P');
      expect(SoloLinks.friendInviteUrl('sl-a7k9m2'), 'https://modali.powerpme.com/solo-system/invite/SL-A7K9M2');
      expect(SoloLinks.challengeInviteUrl('ch-8f4q2p'), 'https://modali.powerpme.com/solo-system/c/CH-8F4Q2P');
    });

    test('AthleteProfile.sanitizeUsername normalizes handles cleanly', () {
      expect(AthleteProfile.sanitizeUsername('@Shadow Monarch!'), 'shadow_monarch');
      expect(AthleteProfile.sanitizeUsername('  Dali_951  '), 'dali_951');
    });
  });
}
