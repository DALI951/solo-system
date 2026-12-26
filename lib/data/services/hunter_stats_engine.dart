import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/models/athlete_profile.dart';
import '../../domain/models/workout_history.dart';

class HunterRankTier {
  const HunterRankTier({
    required this.letter,
    required this.name,
    required this.minLevel,
    required this.color,
  });

  final String letter;
  final String name;
  final int minLevel;
  final Color color;
}

class SystemAchievement {
  const SystemAchievement({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.current,
    required this.target,
    required this.xpReward,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final int current;
  final int target;
  final int xpReward;

  bool get unlocked => current >= target;
  double get progress => target <= 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
}

class HunterStatusSnapshot {
  const HunterStatusSnapshot({
    required this.level,
    required this.totalXp,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    required this.rank,
    required this.nextRank,
    required this.str,
    required this.vit,
    required this.agi,
    required this.end,
    required this.foc,
    required this.combatPower,
    required this.radarNormalized,
    required this.unlockedTitles,
    required this.achievements,
  });

  final int level;
  final int totalXp;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final HunterRankTier rank;
  final HunterRankTier? nextRank;
  final int str;
  final int vit;
  final int agi;
  final int end;
  final int foc;
  final int combatPower;
  final List<double> radarNormalized; // [STR, VIT, AGI, END, FOC]
  final List<String> unlockedTitles;
  final List<SystemAchievement> achievements;

  double get levelProgress =>
      xpForNextLevel <= 0 ? 1.0 : (xpIntoLevel / xpForNextLevel).clamp(0.0, 1.0);
}

/// Real-data RPG Hunter Progression Engine.
/// Every single attribute, level, rank, title, and achievement derives deterministically
/// from verified workouts, personal records, streaks, and dungeon completions.
class HunterStatsEngine {
  static const List<HunterRankTier> ranks = [
    HunterRankTier(letter: 'E', name: 'E-RANK HUNTER', minLevel: 1, color: Color(0xFF94A3B8)),
    HunterRankTier(letter: 'D', name: 'D-RANK STRIKER', minLevel: 5, color: Color(0xFF10B981)),
    HunterRankTier(letter: 'C', name: 'C-RANK VANGUARD', minLevel: 12, color: Color(0xFF00E5FF)),
    HunterRankTier(letter: 'B', name: 'B-RANK COMMANDER', minLevel: 22, color: Color(0xFF3B82F6)),
    HunterRankTier(letter: 'A', name: 'A-RANK ELITE', minLevel: 35, color: Color(0xFFA855F7)),
    HunterRankTier(letter: 'S', name: 'S-RANK SOVEREIGN', minLevel: 50, color: Color(0xFFF5B731)),
    HunterRankTier(letter: 'N', name: 'NATIONAL AUTHORITY', minLevel: 70, color: Color(0xFFFF4D6D)),
    HunterRankTier(letter: 'M', name: 'SHADOW MONARCH', minLevel: 95, color: Color(0xFFB87AFF)),
  ];

  /// XP required to advance from [level] to [level + 1].
  static int xpRequiredForLevel(int level) => 120 + (level - 1) * 45;

  static (int level, int xpInto, int xpNeeded) levelFromXp(int totalXp) {
    var xp = math.max(0, totalXp);
    var lvl = 1;
    while (lvl < 150) {
      final need = xpRequiredForLevel(lvl);
      if (xp < need) return (lvl, xp, need);
      xp -= need;
      lvl += 1;
    }
    return (150, xp, xpRequiredForLevel(150));
  }

  static HunterRankTier rankForLevel(int level) {
    HunterRankTier current = ranks.first;
    for (final r in ranks) {
      if (level >= r.minLevel) current = r;
    }
    return current;
  }

  static HunterRankTier? nextRankForLevel(int level) {
    for (final r in ranks) {
      if (r.minLevel > level) return r;
    }
    return null;
  }

  /// Computes XP earned for a single logged set.
  static int xpForLoggedSet({required int reps, required bool isPrBroken}) {
    final base = 18 + (reps.clamp(1, 120) * 0.6).round();
    return isPrBroken ? base + 120 : base;
  }

  static HunterStatusSnapshot evaluate({
    required AthleteProfile profile,
    required int totalXp,
    required int streakDays,
    required int totalWorkoutsCompleted,
    required int totalLifetimeReps,
    required int totalLifetimeSets,
    required List<WorkoutLogEntry> history,
    required Set<String> completedDungeonIds,
    required int acceptedFriendsCount,
  }) {
    final (level, xpInto, xpNeed) = levelFromXp(totalXp);
    final rank = rankForLevel(level);
    final nextRank = nextRankForLevel(level);

    final pushPr = profile.prs['pushup'] ?? 0;
    final pullPr = profile.prs['pullup'] ?? 0;
    final squatPr = profile.prs['squat'] ?? 0;
    final plankPr = profile.prs['plank'] ?? 0;

    // Real physiological attribute formulas (transparent & non-arbitrary)
    final str = (10 + pushPr * 1.4 + pullPr * 3.8 + level * 1.2).round().clamp(10, 999);
    final vit = (10 + squatPr * 1.1 + totalWorkoutsCompleted * 3.2 + level * 1.1).round().clamp(10, 999);
    final agi = (10 + streakDays * 4.0 + completedDungeonIds.length * 14 + (totalLifetimeReps / 35)).round().clamp(10, 999);
    final end = (10 + plankPr * 0.85 + (totalLifetimeReps / 24) + level * 1.0).round().clamp(10, 999);
    final foc = (10 + streakDays * 5.0 + totalWorkoutsCompleted * 4.0 + history.length * 1.5).round().clamp(10, 999);

    final combatPower = str + vit + agi + end + foc;

    // Normalize radar to visually clear, honest benchmark ceilings
    final radarNormalized = <double>[
      (str / 180.0).clamp(0.14, 1.0),
      (vit / 180.0).clamp(0.14, 1.0),
      (agi / 180.0).clamp(0.14, 1.0),
      (end / 180.0).clamp(0.14, 1.0),
      (foc / 180.0).clamp(0.14, 1.0),
    ];

    final titles = <String>['Awakened Hunter'];
    if (totalWorkoutsCompleted >= 1 || totalLifetimeSets >= 3) titles.add('System Initiate');
    if (streakDays >= 7) titles.add('Unbroken Will');
    if (pushPr >= 40) titles.add('Iron Vanguard');
    if (pullPr >= 12) titles.add('Gravity Defier');
    if (squatPr >= 75) titles.add('Titan Legs');
    if (plankPr >= 120) titles.add('Core Fortress');
    if (totalLifetimeReps >= 1000) titles.add('Century Striker');
    if (completedDungeonIds.contains('red_gate_100')) titles.add('Red Gate Survivor');
    if (level >= 22) titles.add('Gate Commander');
    if (level >= 50) titles.add('S-Rank Sovereign');
    if (level >= 95) titles.add('Shadow Monarch');

    final prCount = history.where((h) => h.mode == 'pr').length;
    final achievements = <SystemAchievement>[
      SystemAchievement(
        id: 'first_set',
        title: 'First Awakening',
        subtitle: 'Log your first working set inside the System',
        icon: Icons.bolt_rounded,
        current: totalLifetimeSets,
        target: 1,
        xpReward: 50,
      ),
      SystemAchievement(
        id: 'quest_3',
        title: 'Consistent Hunter',
        subtitle: 'Clear 3 complete Daily Quests',
        icon: Icons.task_alt_rounded,
        current: totalWorkoutsCompleted,
        target: 3,
        xpReward: 150,
      ),
      SystemAchievement(
        id: 'streak_7',
        title: '7-Day Unbroken',
        subtitle: 'Maintain a 7-day active training streak',
        icon: Icons.local_fire_department_rounded,
        current: streakDays,
        target: 7,
        xpReward: 250,
      ),
      SystemAchievement(
        id: 'streak_30',
        title: 'Iron Discipline',
        subtitle: 'Maintain a 30-day unbroken streak',
        icon: Icons.whatshot_rounded,
        current: streakDays,
        target: 30,
        xpReward: 600,
      ),
      SystemAchievement(
        id: 'reps_500',
        title: 'Volume Engine',
        subtitle: 'Accumulate 500 verified lifetime reps',
        icon: Icons.speed_rounded,
        current: totalLifetimeReps,
        target: 500,
        xpReward: 200,
      ),
      SystemAchievement(
        id: 'reps_2500',
        title: 'Monarch Output',
        subtitle: 'Accumulate 2,500 verified lifetime reps',
        icon: Icons.auto_awesome_rounded,
        current: totalLifetimeReps,
        target: 2500,
        xpReward: 500,
      ),
      SystemAchievement(
        id: 'push_35',
        title: 'Push-Up Vanguard',
        subtitle: 'Reach a 35-rep single-set Push-Up PR',
        icon: Icons.fitness_center_rounded,
        current: pushPr,
        target: 35,
        xpReward: 250,
      ),
      SystemAchievement(
        id: 'pull_12',
        title: 'Sky Puller',
        subtitle: 'Reach a 12-rep single-set Pull-Up PR',
        icon: Icons.vertical_align_top_rounded,
        current: pullPr,
        target: 12,
        xpReward: 300,
      ),
      SystemAchievement(
        id: 'squat_70',
        title: 'Pillar of Steel',
        subtitle: 'Reach a 70-rep single-set Squat PR',
        icon: Icons.accessibility_new_rounded,
        current: squatPr,
        target: 70,
        xpReward: 250,
      ),
      SystemAchievement(
        id: 'plank_120',
        title: 'Core Fortress',
        subtitle: 'Hold a strict Hollow Plank for 120 seconds',
        icon: Icons.shield_rounded,
        current: plankPr,
        target: 120,
        xpReward: 250,
      ),
      SystemAchievement(
        id: 'pr_breaker',
        title: 'Limit Breaker',
        subtitle: 'Log a PR Breakthrough in PR Trial Mode',
        icon: Icons.trending_up_rounded,
        current: prCount,
        target: 1,
        xpReward: 200,
      ),
      SystemAchievement(
        id: 'dungeon_1',
        title: 'Gate Raider',
        subtitle: 'Clear any Instant Dungeon Raid protocol',
        icon: Icons.timer_rounded,
        current: completedDungeonIds.length,
        target: 1,
        xpReward: 200,
      ),
      SystemAchievement(
        id: 'red_gate',
        title: 'Red Gate Survivor',
        subtitle: 'Survive & clear the S-Rank Red Gate: Monarch\'s 100',
        icon: Icons.warning_amber_rounded,
        current: completedDungeonIds.contains('red_gate_100') ? 1 : 0,
        target: 1,
        xpReward: 500,
      ),
      SystemAchievement(
        id: 'rival_link',
        title: 'Guild Rivalry',
        subtitle: 'Connect with at least 1 real training friend',
        icon: Icons.groups_rounded,
        current: acceptedFriendsCount,
        target: 1,
        xpReward: 150,
      ),
    ];

    return HunterStatusSnapshot(
      level: level,
      totalXp: totalXp,
      xpIntoLevel: xpInto,
      xpForNextLevel: xpNeed,
      rank: rank,
      nextRank: nextRank,
      str: str,
      vit: vit,
      agi: agi,
      end: end,
      foc: foc,
      combatPower: combatPower,
      radarNormalized: radarNormalized,
      unlockedTitles: titles,
      achievements: achievements,
    );
  }
}
