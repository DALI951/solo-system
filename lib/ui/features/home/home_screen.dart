import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/program_engine.dart';
import '../../core/theme.dart';
import '../../core/widgets/anatomy_viewport.dart';

/// Flagship Layout 02 — Floating Callout Radar with Cinema 20-Muscle 3D Anatomy
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.onStartWorkout,
    required this.onOpenChallenges,
  });

  final SoloRepository repo;
  final void Function({String? focusDemo}) onStartWorkout;
  final VoidCallback onOpenChallenges;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AnatomyViewportController _viewer = AnatomyViewportController();
  String _layerMode = 'targets'; // targets | recovery
  String _facing = 'front';      // front | back

  static const Map<String, String> _muscleTitles = {
    'upper_chest': 'Upper Chest (Clavicular Pecs)',
    'chest': 'Mid & Lower Chest (Pectoralis Major)',
    'front_delts': 'Front Delts (Anterior Deltoid)',
    'side_delts': 'Side Delts (Lateral Deltoid)',
    'rear_delts': 'Rear Delts (Posterior Deltoid)',
    'biceps': 'Biceps Brachii',
    'triceps': 'Triceps Brachii (Horseshoe)',
    'forearms': 'Forearms & Brachioradialis',
    'upper_abs': 'Upper Abs (Rectus Abdominis)',
    'lower_abs': 'Lower Abs & Hip Flexors',
    'obliques': 'External Obliques',
    'serratus': 'Serratus Anterior',
    'traps': 'Upper & Mid Trapezius',
    'mid_back': 'Rhomboids & Infraspinatus',
    'lats': 'Latissimus Dorsi (Lats)',
    'lower_back': 'Lower Back (Erector Spinae)',
    'glutes': 'Gluteus Maximus & Medius',
    'quads': 'Quadriceps (VMO & Sweep)',
    'hamstrings': 'Hamstrings (Biceps Femoris)',
    'calves': 'Calves (Gastrocnemius & Soleus)',
  };

  Map<String, dynamic> _buildViewerState() {
    final quest = widget.repo.currentQuest;
    final rec = widget.repo.recoveryMap;
    final exByMuscle = {for (final e in quest.exercises) e.muscleKey: e};

    final calloutsFront = <Map<String, dynamic>>[];
    final slotsFront = [
      ('chest', 'CHEST', '#00e5ff', 0.23),
      ('front_delts', 'FRONT DELTS', '#00e5ff', 0.14),
      ('side_delts', 'SIDE DELTS', '#38bdf8', 0.16),
      ('biceps', 'BICEPS', '#00e5ff', 0.32),
      ('upper_abs', 'UPPER ABS', '#00e5ff', 0.42),
      ('lower_abs', 'LOWER ABS', '#00e5ff', 0.50),
      ('obliques', 'OBLIQUES', '#38bdf8', 0.52),
      ('quads', 'QUADS', '#00e5ff', 0.64),
    ];
    for (final (key, lbl, color, yPct) in slotsFront) {
      final ex = exByMuscle[key];
      if (ex != null && calloutsFront.length < 4) {
        calloutsFront.add({
          'key': key,
          'lbl': lbl,
          'sub': '${ex.sets}×${ex.targetReps}${ex.unit == "sec" ? "s" : ""} ${ex.name.split(" ").first}',
          'color': ex.isCompleted ? '#a855f7' : color,
          'yPct': yPct,
        });
      }
    }
    if (calloutsFront.length < 3) {
      calloutsFront.add({
        'key': 'serratus',
        'lbl': 'SERRATUS',
        'sub': 'Ready • ${rec['serratus'] ?? 96}%',
        'color': '#38bdf8',
        'yPct': 0.34,
      });
    }

    final calloutsBack = <Map<String, dynamic>>[
      {'key': 'traps', 'lbl': 'TRAPS', 'sub': '${rec['traps'] ?? 78}% Ready', 'color': '#94a3b8', 'yPct': 0.16},
      {
        'key': 'lats',
        'lbl': 'LATS',
        'sub': exByMuscle.containsKey('lats')
            ? '${exByMuscle['lats']!.sets}×${exByMuscle['lats']!.targetReps} ${exByMuscle['lats']!.name.split(" ").first}'
            : '${rec['lats'] ?? 72}% Rec',
        'color': exByMuscle.containsKey('lats') ? '#00e5ff' : '#f59e0b',
        'yPct': 0.29,
      },
      {
        'key': 'triceps',
        'lbl': 'TRICEPS',
        'sub': exByMuscle.containsKey('triceps')
            ? '${exByMuscle['triceps']!.sets}×${exByMuscle['triceps']!.targetReps} Dips'
            : '${rec['triceps'] ?? 96}% Ready',
        'color': exByMuscle.containsKey('triceps') ? '#00e5ff' : '#38bdf8',
        'yPct': 0.40,
      },
      {
        'key': 'glutes',
        'lbl': 'GLUTES',
        'sub': exByMuscle.containsKey('glutes')
            ? '${exByMuscle['glutes']!.sets}×${exByMuscle['glutes']!.targetReps} Bridges'
            : '${rec['glutes'] ?? 46}% Rec',
        'color': exByMuscle.containsKey('glutes') ? '#00e5ff' : '#f43f5e',
        'yPct': 0.53,
      },
      {
        'key': 'calves',
        'lbl': 'CALVES',
        'sub': exByMuscle.containsKey('calves')
            ? '${exByMuscle['calves']!.sets}×${exByMuscle['calves']!.targetReps} Raises'
            : '${rec['calves'] ?? 66}% Rec',
        'color': exByMuscle.containsKey('calves') ? '#00e5ff' : '#f59e0b',
        'yPct': 0.69,
      },
    ];

    final p = widget.repo.profile;
    return {
      'mode': _layerMode,
      'clothMode': p.avatarAppearance, // anatomy | suit (X-Ray)
      'sex': p.sex,
      'exercise': 'idle',
      'showCallouts': true,
      'prMode': widget.repo.prTrial.isTrialReady,
      'primary': quest.primaryMuscles,
      'secondary': quest.secondaryMuscles,
      'completed': quest.completedMuscles,
      'recoveryMap': rec,
      'calloutsFront': calloutsFront,
      'calloutsBack': calloutsBack,
      'morph': p.proportions.toJson(),
    };
  }

  void _openMuscleInspector(String muscleKey) {
    final quest = widget.repo.currentQuest;
    final rec = widget.repo.recoveryMap[muscleKey] ?? 95;
    final matched = quest.exercises.where((e) => e.muscleKey == muscleKey).toList();
    final isPrimary = quest.primaryMuscles.contains(muscleKey);
    final recColor = rec < 55
        ? SoloColors.crimson
        : (rec < 85 ? SoloColors.amber : SoloColors.emerald);

    // Every single one of the 20 muscles maps directly to its TRUE matching 3D exercise!
    final demoKey = matched.isNotEmpty
        ? matched.first.demoKey
        : ProgramEngine.bestDemoForMuscle(muscleKey);

    String prText = 'Push-Up PR: ${widget.repo.profile.prs['pushup'] ?? 20}';
    if (muscleKey == 'quads' || muscleKey == 'glutes' || muscleKey == 'hamstrings' || muscleKey == 'calves') {
      prText = 'Squat PR: ${widget.repo.profile.prs['squat'] ?? 40}';
    } else if (muscleKey == 'lats' || muscleKey == 'mid_back' || muscleKey == 'traps' || muscleKey == 'rear_delts' || muscleKey == 'biceps' || muscleKey == 'forearms') {
      prText = 'Pull-Up PR: ${widget.repo.profile.prs['pullup'] ?? 5}';
    } else if (muscleKey == 'upper_abs' || muscleKey == 'lower_abs' || muscleKey == 'obliques' || muscleKey == 'lower_back') {
      prText = 'Plank PR: ${widget.repo.profile.prs['plank'] ?? 60}s';
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SoloColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SoloColors.borderBright),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SoloColors.textDim,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${isPrimary ? "TODAY'S PRIMARY TARGET" : "20-MUSCLE RECOVERY SCAN"}  •  $rec% RECOVERED',
              style: TextStyle(
                color: recColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _muscleTitles[muscleKey] ?? muscleKey.toUpperCase(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: SoloColors.textMain,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(label: 'PERSONAL RECORD', value: prText, accent: SoloColors.cyan),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'TODAY PLAN',
                    value: matched.isNotEmpty
                        ? '${matched.first.sets}×${matched.first.targetReps} ${matched.first.unit}'
                        : 'Resting',
                    accent: matched.isNotEmpty ? SoloColors.violet : SoloColors.textMuted,
                  ),
                ),
              ],
            ),
            if (matched.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Exercise: ${matched.first.name} (${matched.first.completedSets}/${matched.first.sets} sets done)',
                style: const TextStyle(color: SoloColors.textMuted, fontSize: 13),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onStartWorkout(focusDemo: demoKey);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('3D DEMO & TRAIN'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SoloColors.cyan,
                      foregroundColor: SoloColors.voidBg,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.8),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openAiSwapSheet();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SoloColors.cyan,
                    side: const BorderSide(color: SoloColors.borderBright),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  ),
                  child: const Text('AI SWAP', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openAiSwapSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SoloColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SoloColors.borderBright),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AI SYSTEM COACH',
              style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4),
            ),
            const SizedBox(height: 4),
            const Text(
              'Adapt Today\'s Session Live',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Adjust today\'s exercises safely without breaking your progressive overload or streak.',
              style: TextStyle(color: SoloColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            _AiOptionTile(
              title: 'Wrist Feels Tight / Sensitive',
              subtitle: 'Swaps to neutral/knuckle pressing & forearm extensions',
              onTap: () {
                Navigator.pop(ctx);
                widget.repo.applyAiAdaptation('wrist');
              },
            ),
            const SizedBox(height: 8),
            _AiOptionTile(
              title: 'Only Have 15 Minutes Today',
              subtitle: 'Compresses into high-density supersets (keeps ~85% stimulus)',
              onTap: () {
                Navigator.pop(ctx);
                widget.repo.applyAiAdaptation('time');
              },
            ),
            const SizedBox(height: 8),
            _AiOptionTile(
              title: 'Low Sleep / Feeling Drained',
              subtitle: 'Trims volume 25% & adds +20s rest to protect recovery',
              onTap: () {
                Navigator.pop(ctx);
                widget.repo.applyAiAdaptation('energy');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quest = widget.repo.currentQuest;
    final prReady = widget.repo.prTrial.isTrialReady;
    final isAnatomy = widget.repo.profile.avatarAppearance == 'anatomy';

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DAY ${quest.dayNumber}  •  ${widget.repo.streakDays}D STREAK  •  20 MUSCLES',
                        style: const TextStyle(
                          color: SoloColors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        quest.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: SoloColors.obsidian,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LayerChip(
                        label: 'TARGETS',
                        active: _layerMode == 'targets',
                        activeColor: SoloColors.cyan,
                        onTap: () => setState(() => _layerMode = 'targets'),
                      ),
                      _LayerChip(
                        label: 'RECOVERY',
                        active: _layerMode == 'recovery',
                        activeColor: SoloColors.crimson,
                        onTap: () => setState(() => _layerMode = 'recovery'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (quest.aiAdaptationNote != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: SoloColors.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: SoloColors.emerald.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '✦ ${quest.aiAdaptationNote}',
                  style: const TextStyle(color: Color(0xFFA7F3D0), fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),

          // Full-Bleed Cinema 20-Muscle 3D Anatomy Centerpiece + Dynamic Callouts
          Expanded(
            child: Stack(
              children: [
                AnatomyViewport(
                  controller: _viewer,
                  initialState: _buildViewerState(),
                  onMuscleTap: _openMuscleInspector,
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: SoloColors.obsidian.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StagePill(
                            label: 'FRONT',
                            active: _facing == 'front',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _facing = 'front');
                              _viewer.snapAngle('front');
                            },
                          ),
                          _StagePill(
                            label: 'BACK 180°',
                            active: _facing == 'back',
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _facing = 'back');
                              _viewer.snapAngle('back');
                            },
                          ),
                          _StagePill(
                            label: isAnatomy ? 'ANATOMY' : 'SUIT X-RAY',
                            active: true,
                            textColor: SoloColors.cyan,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.repo.setAvatarAppearance(isAnatomy ? 'suit' : 'anatomy');
                            },
                          ),
                          _StagePill(
                            label: widget.repo.challenges.isEmpty
                                ? 'RIVALS'
                                : 'RANK #${widget.repo.challenges.first.myRank()}',
                            active: false,
                            textColor: const Color(0xFFD8B4FE),
                            onTap: widget.onOpenChallenges,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Floating Glass Bottom Quest Dock (Layout 02)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SoloColors.panel.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SoloColors.borderDim),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${quest.exercises.length} Exercises  •  ${quest.estimatedMinutes} min  •  ${quest.completedSets}/${quest.totalSets} sets',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            prReady
                                ? '⚡ PR TRIAL UNLOCKED (Monthly / Easy Streak)'
                                : 'NEXT MONTHLY PR TRIAL: ${widget.repo.prTrial.daysUntilMonthly} DAYS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: prReady ? SoloColors.violet : SoloColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: quest.exercises
                          .map(
                            (e) => Container(
                              width: 12,
                              height: 4,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: e.isCompleted
                                    ? SoloColors.violet
                                    : (e.completedSets > 0 ? SoloColors.cyan : Colors.white12),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: quest.isCleared
                            ? () => widget.repo.advanceToNextDayQuest()
                            : () => widget.onStartWorkout(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: quest.isCleared
                              ? SoloColors.violet
                              : SoloColors.cyan.withValues(alpha: 0.22),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                            side: BorderSide(
                              color: quest.isCleared ? SoloColors.violet : SoloColors.cyan,
                            ),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            letterSpacing: 1.3,
                          ),
                        ),
                        child: Text(quest.isCleared ? 'NEXT DAY QUEST →' : 'START DAILY QUEST'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    InkWell(
                      onTap: widget.repo.isBusyAction ? null : _openAiSwapSheet,
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: SoloColors.panelElevated,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Text(
                          '✦ AI',
                          style: TextStyle(
                            color: SoloColors.cyan,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  const _LayerChip({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? SoloColors.voidBg : SoloColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}

class _StagePill extends StatelessWidget {
  const _StagePill({
    required this.label,
    required this.active,
    required this.onTap,
    this.textColor,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? SoloColors.cyan.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? SoloColors.cyan : (textColor ?? SoloColors.textMuted),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value, required this.accent});
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: SoloColors.obsidian,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SoloColors.borderDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: SoloColors.textMuted, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(color: accent, fontSize: 13.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _AiOptionTile extends StatelessWidget {
  const _AiOptionTile({required this.title, required this.subtitle, required this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: SoloColors.obsidian,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SoloColors.borderDim),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
