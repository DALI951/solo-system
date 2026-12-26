import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solo_system/data/services/dungeon_engine.dart';
import 'package:solo_system/data/services/hunter_stats_engine.dart';
import 'package:solo_system/data/services/program_engine.dart';
import 'package:solo_system/data/services/skill_tree_engine.dart';
import 'package:solo_system/data/services/solo_links.dart';
import 'package:solo_system/domain/models/athlete_profile.dart';
import 'package:solo_system/domain/models/workout_history.dart';
import 'package:solo_system/domain/models/workout_plan.dart';
import 'package:solo_system/ui/core/theme.dart';
import 'package:solo_system/ui/core/widgets/solo_hud.dart';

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

  group('v2.0.0 Monarch HUD Progression, Skill Trees, Dungeons & Theme tests', () {
    test('HunterStatsEngine scales level, ranks, radar attributes, titles & achievements deterministically', () {
      const beginner = AthleteProfile(prs: {'pushup': 10, 'pullup': 2, 'squat': 20, 'plank': 40});
      final s0 = HunterStatsEngine.evaluate(
        profile: beginner,
        totalXp: 0,
        streakDays: 0,
        totalWorkoutsCompleted: 0,
        totalLifetimeReps: 0,
        totalLifetimeSets: 0,
        history: const [],
        completedDungeonIds: const {},
        acceptedFriendsCount: 0,
      );
      expect(s0.level, 1);
      expect(s0.rank.letter, 'E');
      expect(s0.radarNormalized.length, 5);
      expect(s0.achievements.length, 14);

      const elite = AthleteProfile(prs: {'pushup': 55, 'pullup': 18, 'squat': 95, 'plank': 150});
      final sElite = HunterStatsEngine.evaluate(
        profile: elite,
        totalXp: 16000,
        streakDays: 32,
        totalWorkoutsCompleted: 40,
        totalLifetimeReps: 3200,
        totalLifetimeSets: 180,
        history: const [
          WorkoutLogEntry(
            id: '1',
            timestampIso: '2026-12-26T10:00:00Z',
            title: 'Push-Up PR',
            mode: 'pr',
            totalReps: 55,
            totalSets: 1,
            durationSec: 60,
            xpEarned: 200,
          ),
        ],
        completedDungeonIds: const {'red_gate_100'},
        acceptedFriendsCount: 3,
      );
      expect(sElite.level, greaterThan(15));
      expect(sElite.combatPower, greaterThan(s0.combatPower));
      expect(sElite.unlockedTitles, containsAll(['Iron Vanguard', 'Gravity Defier', 'Red Gate Survivor']));
      expect(sElite.achievements.where((a) => a.unlocked).length, greaterThanOrEqualTo(10));
    });

    test('SkillTreeEngine evaluates all 4 calisthenics branches cleanly', () {
      const profile = AthleteProfile(prs: {'pushup': 30, 'pullup': 8, 'squat': 50, 'plank': 80});
      for (final branch in const ['push', 'pull', 'legs', 'core']) {
        final nodes = SkillTreeEngine.evaluateBranch(branch, profile);
        expect(nodes.length, 5);
        expect(nodes.first.status, SkillNodeStatus.mastered);
      }
      final (mastered, total) = SkillTreeEngine.masterySummary(profile);
      expect(total, 20);
      expect(mastered, greaterThanOrEqualTo(4));
    });

    test('DungeonEngine provides 5 valid instant gates including S-Rank Red Gate', () {
      expect(DungeonEngine.gates.length, 5);
      expect(DungeonEngine.gates.any((g) => g.id == 'red_gate_100' && g.rankLetter == 'S'), isTrue);
      for (final g in DungeonEngine.gates) {
        expect(g.totalSeconds, greaterThan(0));
        expect(g.xpReward, greaterThan(0));
      }
    });

    test('DailyReadinessCheck computes bounded readiness score and recommendation', () {
      const peak = DailyReadinessCheck(dateKey: '2026-12-26', sleepScore: 5, energyScore: 5, sorenessScore: 5);
      expect(peak.scorePct, 100);
      expect(peak.statusLabel, 'PEAK CONDITION');

      const low = DailyReadinessCheck(dateKey: '2026-12-26', sleepScore: 1, energyScore: 1, sorenessScore: 1);
      expect(low.scorePct, 20);
      expect(low.statusLabel, 'RECOVERY ADVISED');
    });

    test('AthleteProfile backward-compatibly hydrates legacy v1.x JSON without v2 fields', () {
      final legacy = AthleteProfile.fromJson({
        'displayName': 'Sung',
        'heightCm': 182,
        'weightKg': 78,
        'prs': {'pushup': 45, 'pullup': 14, 'squat': 80, 'plank': 120},
      });
      expect(legacy.displayName, 'Sung');
      expect(legacy.themePreset, 'systemCyan');
      expect(legacy.reducedMotion, isFalse);
      expect(legacy.hapticsEnabled, isTrue);
      expect(legacy.equippedTitle, 'Awakened Hunter');
    });

    test('All 4 SoloThemePresets build valid ThemeData with SoloTokens extension', () {
      for (final preset in SoloThemePreset.values) {
        final td = buildSoloTheme(preset: preset, reducedMotion: true, hapticsEnabled: false);
        final ext = td.extension<SoloTokens>();
        expect(ext, isNotNull);
        expect(ext!.preset, preset);
        expect(ext.reducedMotion, isTrue);
        expect(ext.hapticsEnabled, isFalse);
      }
    });

    testWidgets('Monarch HUD CustomPainters & FloatingSystemDock render cleanly without overflow', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildSoloTheme(preset: SoloThemePreset.shadowMonarch, reducedMotion: true),
          home: Scaffold(
            body: HolographicBackdrop(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SystemWindowCard(
                      highlighted: true,
                      child: Row(
                        children: [
                          const HexRankCrest(rankLetter: 'S', color: Color(0xFFF5B731)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TactileSystemButton(label: 'START DAILY QUEST', onPressed: () {}),
                          ),
                        ],
                      ),
                    ),
                    const ReadinessGauge(progress: 0.85, centerText: '85%', subText: 'READY'),
                    const HunterRadarChart(
                      values: [0.8, 0.7, 0.6, 0.9, 0.75],
                      labels: ['STR', 'VIT', 'AGI', 'END', 'FOC'],
                    ),
                    const ActivityHeatmapGrid(dailyRepsMap: {'2026-12-26': 120}),
                    const VolumeBarChart(bars: [('Mon', 40), ('Tue', 85), ('Wed', 110)]),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: FloatingSystemDock(selectedIndex: 0, onSelect: (_) {}),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('START DAILY QUEST'), findsOneWidget);
      expect(find.text('85%'), findsOneWidget);
      expect(find.text('STATUS'), findsOneWidget);
    });
  });
}
