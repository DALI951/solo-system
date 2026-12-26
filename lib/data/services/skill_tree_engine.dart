import '../../domain/models/athlete_profile.dart';

enum SkillNodeStatus { locked, inProgress, unlocked, mastered }

class SkillTreeNode {
  const SkillTreeNode({
    required this.id,
    required this.branch, // push | pull | legs | core
    required this.tier,
    required this.name,
    required this.demoKey,
    required this.muscleKey,
    required this.prKey,
    required this.unlockThreshold,
    required this.masteryThreshold,
    required this.unit,
    required this.requirementText,
    required this.cues,
    this.status = SkillNodeStatus.locked,
    this.progress = 0.0,
  });

  final String id;
  final String branch;
  final int tier;
  final String name;
  final String demoKey;
  final String muscleKey;
  final String prKey;
  final int unlockThreshold;
  final int masteryThreshold;
  final String unit;
  final String requirementText;
  final List<String> cues;
  final SkillNodeStatus status;
  final double progress;

  SkillTreeNode withEvaluation({
    required SkillNodeStatus status,
    required double progress,
  }) =>
      SkillTreeNode(
        id: id,
        branch: branch,
        tier: tier,
        name: name,
        demoKey: demoKey,
        muscleKey: muscleKey,
        prKey: prKey,
        unlockThreshold: unlockThreshold,
        masteryThreshold: masteryThreshold,
        unit: unit,
        requirementText: requirementText,
        cues: cues,
        status: status,
        progress: progress,
      );
}

/// Calistree-inspired Interactive Calisthenics Skill Tree Engine
/// mapping every progression branch directly to real 3D biomechanical clips.
class SkillTreeEngine {
  static const List<SkillTreeNode> _catalog = [
    // PUSH BRANCH
    SkillTreeNode(
      id: 'push_1',
      branch: 'push',
      tier: 1,
      name: 'Incline Push-Ups',
      demoKey: 'incline_pushup',
      muscleKey: 'upper_chest',
      prKey: 'pushup',
      unlockThreshold: 0,
      masteryThreshold: 10,
      unit: 'reps',
      requirementText: 'Starter • Master at 10 Push-Up PR',
      cues: ['Hands braced on sturdy bench', 'Rigid torso', 'Full elbow lockout'],
    ),
    SkillTreeNode(
      id: 'push_2',
      branch: 'push',
      tier: 2,
      name: 'Standard Push-Ups',
      demoKey: 'pushup',
      muscleKey: 'chest',
      prKey: 'pushup',
      unlockThreshold: 8,
      masteryThreshold: 25,
      unit: 'reps',
      requirementText: 'Unlock at 8 PR • Master at 25 PR',
      cues: ['Elbows ~45° from ribs', 'Chest lowers to floor', 'Full brace'],
    ),
    SkillTreeNode(
      id: 'push_3',
      branch: 'push',
      tier: 3,
      name: 'Bench / Tricep Dips',
      demoKey: 'bench_dips',
      muscleKey: 'triceps',
      prKey: 'pushup',
      unlockThreshold: 15,
      masteryThreshold: 32,
      unit: 'reps',
      requirementText: 'Unlock at 15 Push PR • Master at 32 PR',
      cues: ['Shoulders packed down', '90° elbow bend', 'Lock triceps hard'],
    ),
    SkillTreeNode(
      id: 'push_4',
      branch: 'push',
      tier: 4,
      name: 'Diamond Push-Ups',
      demoKey: 'diamond_pushup',
      muscleKey: 'upper_chest',
      prKey: 'pushup',
      unlockThreshold: 25,
      masteryThreshold: 45,
      unit: 'reps',
      requirementText: 'Unlock at 25 Push PR • Master at 45 PR',
      cues: ['Hands close under sternum', 'Elbows tight', 'Controlled 2s lower'],
    ),
    SkillTreeNode(
      id: 'push_5',
      branch: 'push',
      tier: 5,
      name: 'Pike Press Mastery',
      demoKey: 'pike_pushup',
      muscleKey: 'front_delts',
      prKey: 'pushup',
      unlockThreshold: 35,
      masteryThreshold: 60,
      unit: 'reps',
      requirementText: 'Unlock at 35 Push PR • Master at 60 PR',
      cues: ['High inverted-V hips', 'Head forward of hands', 'Press vertical'],
    ),

    // PULL BRANCH
    SkillTreeNode(
      id: 'pull_1',
      branch: 'pull',
      tier: 1,
      name: 'Inverted Rows',
      demoKey: 'inverted_row',
      muscleKey: 'mid_back',
      prKey: 'pullup',
      unlockThreshold: 0,
      masteryThreshold: 3,
      unit: 'reps',
      requirementText: 'Starter • Master at 3 Pull-Up PR',
      cues: ['Straight body under bar', 'Pull sternum to bar', 'Squeeze scapulae'],
    ),
    SkillTreeNode(
      id: 'pull_2',
      branch: 'pull',
      tier: 2,
      name: 'Strict Bicep Curls',
      demoKey: 'bicep_curl',
      muscleKey: 'biceps',
      prKey: 'pullup',
      unlockThreshold: 2,
      masteryThreshold: 6,
      unit: 'reps',
      requirementText: 'Unlock at 2 Pull PR • Master at 6 PR',
      cues: ['Elbows pinned to ribs', 'Zero torso swing', 'Hard peak squeeze'],
    ),
    SkillTreeNode(
      id: 'pull_3',
      branch: 'pull',
      tier: 3,
      name: 'Supinated Chin-Ups',
      demoKey: 'chinup',
      muscleKey: 'biceps',
      prKey: 'pullup',
      unlockThreshold: 4,
      masteryThreshold: 10,
      unit: 'reps',
      requirementText: 'Unlock at 4 Pull PR • Master at 10 PR',
      cues: ['Palms facing you', 'Elbows forward-down', '2s controlled descent'],
    ),
    SkillTreeNode(
      id: 'pull_4',
      branch: 'pull',
      tier: 4,
      name: 'Wide-Grip Pull-Ups',
      demoKey: 'pullup',
      muscleKey: 'lats',
      prKey: 'pullup',
      unlockThreshold: 8,
      masteryThreshold: 16,
      unit: 'reps',
      requirementText: 'Unlock at 8 Pull PR • Master at 16 PR',
      cues: ['Dead-hang start', 'Drive elbows wide', 'Chin cleanly clears bar'],
    ),
    SkillTreeNode(
      id: 'pull_5',
      branch: 'pull',
      tier: 5,
      name: 'Chest-to-Bar Pull-Ups',
      demoKey: 'pullup',
      muscleKey: 'lats',
      prKey: 'pullup',
      unlockThreshold: 14,
      masteryThreshold: 22,
      unit: 'reps',
      requirementText: 'Unlock at 14 Pull PR • Master at 22 PR',
      cues: ['Explosive hollow pull', 'Touch sternum to bar', 'Zero kipping'],
    ),

    // LEGS BRANCH
    SkillTreeNode(
      id: 'legs_1',
      branch: 'legs',
      tier: 1,
      name: 'Bodyweight Squats',
      demoKey: 'squat',
      muscleKey: 'quads',
      prKey: 'squat',
      unlockThreshold: 0,
      masteryThreshold: 25,
      unit: 'reps',
      requirementText: 'Starter • Master at 25 Squat PR',
      cues: ['Knees track over toes', 'Below parallel', 'Drive through mid-foot'],
    ),
    SkillTreeNode(
      id: 'legs_2',
      branch: 'legs',
      tier: 2,
      name: 'Glute Bridges',
      demoKey: 'glute_bridge',
      muscleKey: 'glutes',
      prKey: 'squat',
      unlockThreshold: 15,
      masteryThreshold: 35,
      unit: 'reps',
      requirementText: 'Unlock at 15 Squat PR • Master at 35 PR',
      cues: ['Drive heels down', 'Full hip lockout', '1s peak glute squeeze'],
    ),
    SkillTreeNode(
      id: 'legs_3',
      branch: 'legs',
      tier: 3,
      name: 'Alternating Lunges',
      demoKey: 'lunge',
      muscleKey: 'hamstrings',
      prKey: 'squat',
      unlockThreshold: 25,
      masteryThreshold: 50,
      unit: 'reps',
      requirementText: 'Unlock at 25 Squat PR • Master at 50 PR',
      cues: ['90°/90° split depth', 'Tall upright torso', 'Controlled knee touch'],
    ),
    SkillTreeNode(
      id: 'legs_4',
      branch: 'legs',
      tier: 4,
      name: 'Bulgarian Split Squats',
      demoKey: 'bulgarian_squat',
      muscleKey: 'quads',
      prKey: 'squat',
      unlockThreshold: 40,
      masteryThreshold: 70,
      unit: 'reps',
      requirementText: 'Unlock at 40 Squat PR • Master at 70 PR',
      cues: ['Rear foot elevated', 'Drop straight down', 'Drive via front heel'],
    ),
    SkillTreeNode(
      id: 'legs_5',
      branch: 'legs',
      tier: 5,
      name: 'Explosive Calf & Power',
      demoKey: 'calf_raise',
      muscleKey: 'calves',
      prKey: 'squat',
      unlockThreshold: 60,
      masteryThreshold: 100,
      unit: 'reps',
      requirementText: 'Unlock at 60 Squat PR • Master at 100 PR',
      cues: ['Full ankle plantarflexion', '1s top pause', 'Slow full stretch'],
    ),

    // CORE BRANCH
    SkillTreeNode(
      id: 'core_1',
      branch: 'core',
      tier: 1,
      name: 'Hollow Forearm Plank',
      demoKey: 'plank',
      muscleKey: 'upper_abs',
      prKey: 'plank',
      unlockThreshold: 0,
      masteryThreshold: 45,
      unit: 'sec',
      requirementText: 'Starter • Master at 45s Plank PR',
      cues: ['Posterior pelvic tilt', 'Squeeze glutes & quads', 'Steady breathing'],
    ),
    SkillTreeNode(
      id: 'core_2',
      branch: 'core',
      tier: 2,
      name: 'Side Plank Fortress',
      demoKey: 'side_plank',
      muscleKey: 'obliques',
      prKey: 'plank',
      unlockThreshold: 35,
      masteryThreshold: 75,
      unit: 'sec',
      requirementText: 'Unlock at 35s Plank PR • Master at 75s PR',
      cues: ['Stack ankles', 'Lift hips high', 'Elbow directly under shoulder'],
    ),
    SkillTreeNode(
      id: 'core_3',
      branch: 'core',
      tier: 3,
      name: 'Lying Leg Raises',
      demoKey: 'leg_raise',
      muscleKey: 'lower_abs',
      prKey: 'plank',
      unlockThreshold: 55,
      masteryThreshold: 95,
      unit: 'sec',
      requirementText: 'Unlock at 55s Plank PR • Master at 95s PR',
      cues: ['Lower back glued to floor', 'Straight legs to 90°', 'Slow eccentric'],
    ),
    SkillTreeNode(
      id: 'core_4',
      branch: 'core',
      tier: 4,
      name: 'Superman Extensions',
      demoKey: 'superman',
      muscleKey: 'lower_back',
      prKey: 'plank',
      unlockThreshold: 75,
      masteryThreshold: 120,
      unit: 'sec',
      requirementText: 'Unlock at 75s Plank PR • Master at 120s PR',
      cues: ['Lift chest & straight legs', 'Squeeze posterior chain', '1s hold'],
    ),
    SkillTreeNode(
      id: 'core_5',
      branch: 'core',
      tier: 5,
      name: 'Conditioning Burpees',
      demoKey: 'burpee',
      muscleKey: 'serratus',
      prKey: 'plank',
      unlockThreshold: 95,
      masteryThreshold: 150,
      unit: 'sec',
      requirementText: 'Unlock at 95s Plank PR • Master at 150s PR',
      cues: ['Crisp plank snap', 'Full chest push', 'Explosive vertical leap'],
    ),
  ];

  static List<SkillTreeNode> evaluateBranch(String branch, AthleteProfile profile) {
    final nodes = _catalog.where((n) => n.branch == branch).toList()
      ..sort((a, b) => a.tier.compareTo(b.tier));

    return nodes.map((node) {
      final pr = profile.prs[node.prKey] ?? 0;
      if (pr >= node.masteryThreshold) {
        return node.withEvaluation(status: SkillNodeStatus.mastered, progress: 1.0);
      }
      if (pr >= node.unlockThreshold) {
        final span = (node.masteryThreshold - node.unlockThreshold).clamp(1, 999);
        final pct = ((pr - node.unlockThreshold) / span).clamp(0.05, 0.99);
        return node.withEvaluation(
          status: pr > node.unlockThreshold ? SkillNodeStatus.inProgress : SkillNodeStatus.unlocked,
          progress: pct,
        );
      }
      final pct = node.unlockThreshold <= 0 ? 0.0 : (pr / node.unlockThreshold).clamp(0.0, 0.95);
      return node.withEvaluation(status: SkillNodeStatus.locked, progress: pct);
    }).toList();
  }

  static (int mastered, int total) masterySummary(AthleteProfile profile) {
    var mastered = 0;
    for (final b in const ['push', 'pull', 'legs', 'core']) {
      for (final n in evaluateBranch(b, profile)) {
        if (n.status == SkillNodeStatus.mastered) mastered += 1;
      }
    }
    return (mastered, _catalog.length);
  }
}
