import 'package:flutter/material.dart';

enum DungeonMode { tabata, emom, amrap, survival }

class DungeonGate {
  const DungeonGate({
    required this.id,
    required this.rankLetter,
    required this.title,
    required this.subtitle,
    required this.mode,
    required this.totalSeconds,
    required this.workSeconds,
    required this.restSeconds,
    required this.xpReward,
    required this.targetReps,
    required this.demoKey,
    required this.musclesHit,
    required this.steps,
    required this.accentColor,
  });

  final String id;
  final String rankLetter;
  final String title;
  final String subtitle;
  final DungeonMode mode;
  final int totalSeconds;
  final int workSeconds;
  final int restSeconds;
  final int xpReward;
  final int targetReps;
  final String demoKey;
  final List<String> musclesHit;
  final List<String> steps;
  final Color accentColor;

  String get modeLabel => switch (mode) {
        DungeonMode.tabata => 'TABATA HIIT',
        DungeonMode.emom => 'EMOM',
        DungeonMode.amrap => 'AMRAP',
        DungeonMode.survival => 'SURVIVAL GATE',
      };

  String get durationLabel => '${(totalSeconds / 60).ceil()} MIN';
}

/// Curated Solo Leveling Instant Dungeon Gate conditioning & boss-fight timers.
class DungeonEngine {
  static const List<DungeonGate> gates = [
    DungeonGate(
      id: 'e_gate_warmup',
      rankLetter: 'E',
      title: 'Awakening Gate: Rapid Primer',
      subtitle: '4-min dynamic full-body activation before heavy sets',
      mode: DungeonMode.tabata,
      totalSeconds: 240,
      workSeconds: 20,
      restSeconds: 10,
      xpReward: 95,
      targetReps: 40,
      demoKey: 'squat',
      musclesHit: ['quads', 'chest', 'upper_abs'],
      steps: [
        'Rounds 1–2: Controlled Bodyweight Squats',
        'Rounds 3–4: Clean Tempo Push-Ups',
        'Rounds 5–6: Alternating Lunges',
        'Rounds 7–8: Hollow Forearm Plank Hold',
      ],
      accentColor: Color(0xFF10B981),
    ),
    DungeonGate(
      id: 'c_gate_core_emom',
      rankLetter: 'C',
      title: 'Core Citadel EMOM',
      subtitle: '6-min Every-Minute-On-The-Minute abdominal armor protocol',
      mode: DungeonMode.emom,
      totalSeconds: 360,
      workSeconds: 45,
      restSeconds: 15,
      xpReward: 170,
      targetReps: 60,
      demoKey: 'leg_raise',
      musclesHit: ['upper_abs', 'lower_abs', 'obliques', 'lower_back'],
      steps: [
        'Odd Minutes: 12 Lying Leg Raises + Hollow Plank until 0:45',
        'Even Minutes: 12 Superman Extensions + Side Plank until 0:45',
        'Rest the final 15s of every minute cleanly',
      ],
      accentColor: Color(0xFF00E5FF),
    ),
    DungeonGate(
      id: 'b_gate_push_pull',
      rankLetter: 'B',
      title: 'Vanguard Push-Pull AMRAP',
      subtitle: '8-min As Many Clean Rounds As Possible upper-body circuit',
      mode: DungeonMode.amrap,
      totalSeconds: 480,
      workSeconds: 480,
      restSeconds: 0,
      xpReward: 240,
      targetReps: 90,
      demoKey: 'pushup',
      musclesHit: ['chest', 'lats', 'triceps', 'biceps', 'front_delts'],
      steps: [
        '10 Strict Push-Ups (or Incline/Diamond)',
        '10 Inverted Rows or 5 Strict Pull-Ups',
        '12 Bench Dips or Pike Push-Ups',
        'Tap +REP / +ROUND as you complete each circuit',
      ],
      accentColor: Color(0xFF3B82F6),
    ),
    DungeonGate(
      id: 'a_gate_tabata_inferno',
      rankLetter: 'A',
      title: 'A-Rank Tabata Inferno',
      subtitle: '4-min maximum-intensity burpee & squat metabolic finisher',
      mode: DungeonMode.tabata,
      totalSeconds: 240,
      workSeconds: 20,
      restSeconds: 10,
      xpReward: 260,
      targetReps: 65,
      demoKey: 'burpee',
      musclesHit: ['serratus', 'quads', 'glutes', 'chest', 'calves'],
      steps: [
        '20s All-Out Conditioning Burpees → 10s Sharp Recovery',
        '20s Fast Bodyweight Squats → 10s Sharp Recovery',
        'Alternate for 8 total rounds (4 minutes straight)',
      ],
      accentColor: Color(0xFFA855F7),
    ),
    DungeonGate(
      id: 'red_gate_100',
      rankLetter: 'S',
      title: 'RED GATE: Monarch\'s 100',
      subtitle: '12-min survival boss trial inspired by the Penalty Zone protocol',
      mode: DungeonMode.survival,
      totalSeconds: 720,
      workSeconds: 720,
      restSeconds: 0,
      xpReward: 420,
      targetReps: 100,
      demoKey: 'burpee',
      musclesHit: ['chest', 'quads', 'upper_abs', 'lower_abs', 'lats', 'glutes'],
      steps: [
        '40 Push-Ups (partition in clean sets)',
        '40 Bodyweight Squats (below parallel)',
        '20 Conditioning Burpees or Lying Leg Raises',
        'Finish all 100 reps before the Red Gate timer expires!',
      ],
      accentColor: Color(0xFFFF2E5B),
    ),
  ];
}
