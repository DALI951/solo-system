import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/program_engine.dart';
import '../../core/theme.dart';
import '../../core/widgets/anatomy_viewport.dart';
import '../../core/widgets/solo_hud.dart';

/// Flagship Monarch System Radar — Full-Bleed 20-Muscle 3D Anatomy +
/// Live Hunter Status Header + Morning Readiness Gauge + Chamfered Quest Dock.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.onStartWorkout,
    required this.onOpenDungeons,
    required this.onOpenStatus,
    required this.onOpenChallenges,
  });

  final SoloRepository repo;
  final void Function({String? focusDemo}) onStartWorkout;
  final VoidCallback onOpenDungeons;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenChallenges;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AnatomyViewportController _viewer = AnatomyViewportController();
  String _layerMode = 'targets'; // targets | recovery
  String _facing = 'front'; // front | back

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

  Map<String, dynamic> _buildViewerState(SoloTokens solo) {
    final quest = widget.repo.currentQuest;
    final rec = widget.repo.recoveryMap;
    final exByMuscle = {for (final e in quest.exercises) e.muscleKey: e};

    final calloutsFront = <Map<String, dynamic>>[];
    final slotsFront = [
      ('chest', 'CHEST', solo.accentHex, 0.23),
      ('front_delts', 'FRONT DELTS', solo.accentHex, 0.14),
      ('side_delts', 'SIDE DELTS', '#38bdf8', 0.16),
      ('biceps', 'BICEPS', solo.accentHex, 0.32),
      ('upper_abs', 'UPPER ABS', solo.accentHex, 0.42),
      ('lower_abs', 'LOWER ABS', solo.accentHex, 0.50),
      ('obliques', 'OBLIQUES', '#38bdf8', 0.52),
      ('quads', 'QUADS', solo.accentHex, 0.64),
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
        'color': exByMuscle.containsKey('lats') ? solo.accentHex : '#f59e0b',
        'yPct': 0.29,
      },
      {
        'key': 'triceps',
        'lbl': 'TRICEPS',
        'sub': exByMuscle.containsKey('triceps')
            ? '${exByMuscle['triceps']!.sets}×${exByMuscle['triceps']!.targetReps} Dips'
            : '${rec['triceps'] ?? 96}% Ready',
        'color': exByMuscle.containsKey('triceps') ? solo.accentHex : '#38bdf8',
        'yPct': 0.40,
      },
      {
        'key': 'glutes',
        'lbl': 'GLUTES',
        'sub': exByMuscle.containsKey('glutes')
            ? '${exByMuscle['glutes']!.sets}×${exByMuscle['glutes']!.targetReps} Bridges'
            : '${rec['glutes'] ?? 46}% Rec',
        'color': exByMuscle.containsKey('glutes') ? solo.accentHex : '#f43f5e',
        'yPct': 0.53,
      },
      {
        'key': 'calves',
        'lbl': 'CALVES',
        'sub': exByMuscle.containsKey('calves')
            ? '${exByMuscle['calves']!.sets}×${exByMuscle['calves']!.targetReps} Raises'
            : '${rec['calves'] ?? 66}% Rec',
        'color': exByMuscle.containsKey('calves') ? solo.accentHex : '#f59e0b',
        'yPct': 0.69,
      },
    ];

    final p = widget.repo.profile;
    return {
      'mode': _layerMode,
      'clothMode': p.avatarAppearance,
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

  void _openReadinessSheet() {
    final solo = context.solo;
    int sleep = widget.repo.todayReadiness?.sleepScore ?? 4;
    int energy = widget.repo.todayReadiness?.energyScore ?? 4;
    int soreness = widget.repo.todayReadiness?.sorenessScore ?? 4;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final rawPct = (((sleep * 0.4 + energy * 0.35 + soreness * 0.25) / 5.0) * 100).round();
          final color = rawPct >= 75
              ? SoloColors.emerald
              : (rawPct >= 50 ? SoloColors.amber : SoloColors.crimson);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(color: SoloColors.textDim, borderRadius: BorderRadius.circular(99)),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('[ DAILY BIOMETRIC CHECK-IN ]', style: SoloText.label(10.5, color: solo.accent)),
                          const SizedBox(height: 2),
                          Text('Combat Readiness Scan', style: SoloText.display(22)),
                        ],
                      ),
                    ),
                    ReadinessGauge(
                      progress: rawPct / 100,
                      centerText: '$rawPct%',
                      subText: 'READY',
                      color: color,
                      size: 68,
                      strokeWidth: 5.5,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ScoreRow(
                  label: 'SLEEP QUALITY',
                  value: sleep,
                  lowLabel: 'Poor',
                  highLabel: 'Deep 8h+',
                  accent: solo.accent,
                  onPick: (v) => setModal(() => sleep = v),
                ),
                const SizedBox(height: 10),
                _ScoreRow(
                  label: 'ENERGY & DRIVE',
                  value: energy,
                  lowLabel: 'Drained',
                  highLabel: 'Electric',
                  accent: solo.accent,
                  onPick: (v) => setModal(() => energy = v),
                ),
                const SizedBox(height: 10),
                _ScoreRow(
                  label: 'MUSCLE FRESHNESS',
                  value: soreness,
                  lowLabel: 'Sore',
                  highLabel: 'Fresh',
                  accent: solo.accent,
                  onPick: (v) => setModal(() => soreness = v),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TactileSystemButton(
                        label: 'CALIBRATE READINESS',
                        accentColor: color,
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await widget.repo.submitDailyReadiness(
                            sleepScore: sleep,
                            energyScore: energy,
                            sorenessScore: soreness,
                          );
                        },
                      ),
                    ),
                    if (rawPct < 55) ...[
                      const SizedBox(width: 8),
                      TactileSystemButton(
                        label: 'AI TRIM',
                        compact: true,
                        filled: false,
                        accentColor: SoloColors.amber,
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await widget.repo.submitDailyReadiness(
                            sleepScore: sleep,
                            energyScore: energy,
                            sorenessScore: soreness,
                          );
                          await widget.repo.applyAiAdaptation('energy');
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openMuscleInspector(String muscleKey) {
    final solo = context.solo;
    final quest = widget.repo.currentQuest;
    final rec = widget.repo.recoveryMap[muscleKey] ?? 95;
    final matched = quest.exercises.where((e) => e.muscleKey == muscleKey).toList();
    final isPrimary = quest.primaryMuscles.contains(muscleKey);
    final recColor = rec < 55
        ? SoloColors.crimson
        : (rec < 85 ? SoloColors.amber : SoloColors.emerald);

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
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: SoloColors.textDim, borderRadius: BorderRadius.circular(99)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPrimary ? '[ TODAY\'S PRIMARY TARGET ]' : '[ 20-MUSCLE RECOVERY SCAN ]',
                        style: SoloText.label(10.5, color: recColor),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _muscleTitles[muscleKey] ?? muscleKey.toUpperCase(),
                        style: SoloText.display(21, height: 1.1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ReadinessGauge(
                  progress: rec / 100.0,
                  centerText: '$rec%',
                  subText: 'REC',
                  color: recColor,
                  size: 64,
                  strokeWidth: 5.5,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(label: 'PERSONAL RECORD', value: prText, accent: solo.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricTile(
                    label: 'TODAY PLAN',
                    value: matched.isNotEmpty
                        ? '${matched.first.sets}×${matched.first.targetReps} ${matched.first.unit}'
                        : 'Resting',
                    accent: matched.isNotEmpty ? solo.secondary : SoloColors.textMuted,
                  ),
                ),
              ],
            ),
            if (matched.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Active Exercise: ${matched.first.name} (${matched.first.completedSets}/${matched.first.sets} sets done)',
                style: SoloText.body(12.5, color: SoloColors.textMuted),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TactileSystemButton(
                    label: '3D DEMO & TRAIN',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {
                      Navigator.pop(ctx);
                      widget.onStartWorkout(focusDemo: demoKey);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                TactileSystemButton(
                  label: 'AI SWAP',
                  filled: false,
                  compact: true,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openAiSwapSheet();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openAiSwapSheet() {
    final solo = context.solo;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('[ AI SYSTEM COACH ]', style: SoloText.label(10.5, color: solo.accent)),
            const SizedBox(height: 3),
            Text('Adapt Today\'s Session Live', style: SoloText.display(22)),
            const SizedBox(height: 4),
            Text(
              'Adjust today\'s prescription safely without breaking progressive overload or your streak.',
              style: SoloText.body(12.5, color: SoloColors.textMuted),
            ),
            const SizedBox(height: 14),
            _AiOptionTile(
              icon: Icons.healing_rounded,
              title: 'Wrist Feels Tight / Sensitive',
              subtitle: 'Swaps to neutral/knuckle pressing & forearm extensions',
              onTap: () {
                Navigator.pop(ctx);
                widget.repo.applyAiAdaptation('wrist');
              },
            ),
            const SizedBox(height: 8),
            _AiOptionTile(
              icon: Icons.bolt_rounded,
              title: 'Only Have 15 Minutes Today',
              subtitle: 'Compresses into high-density supersets (~85% stimulus)',
              onTap: () {
                Navigator.pop(ctx);
                widget.repo.applyAiAdaptation('time');
              },
            ),
            const SizedBox(height: 8),
            _AiOptionTile(
              icon: Icons.bedtime_rounded,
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
    final solo = context.solo;
    final quest = widget.repo.currentQuest;
    final prReady = widget.repo.prTrial.isTrialReady;
    final isAnatomy = widget.repo.profile.avatarAppearance == 'anatomy';
    final status = widget.repo.hunterStatus;
    final readiness = widget.repo.effectiveReadinessPct;
    final readinessColor = readiness >= 75
        ? SoloColors.emerald
        : (readiness >= 55 ? SoloColors.amber : SoloColors.crimson);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Top Tactical Hunter Status + Mode Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(
              children: [
                GestureDetector(
                  onTap: widget.onOpenStatus,
                  child: HexRankCrest(
                    rankLetter: status.rank.letter,
                    color: status.rank.color,
                    size: 46,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onOpenStatus,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'LV.${status.level}',
                              style: SoloText.mono(11, color: status.rank.color),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '• DAY ${quest.dayNumber} • 🔥${widget.repo.streakDays}D',
                              style: SoloText.label(10, color: SoloColors.textMuted, letterSpacing: 1.0),
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          quest.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SoloText.display(20, letterSpacing: 1.0, height: 1.05),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: status.levelProgress,
                            minHeight: 3.5,
                            color: solo.accent,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Readiness Pill -> Opens Morning Check-in
                GestureDetector(
                  onTap: () {
                    if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                    _openReadinessSheet();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: solo.obsidian.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: readinessColor.withValues(alpha: 0.65)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$readiness%', style: SoloText.mono(12, color: readinessColor, height: 1.0)),
                        Text(
                          widget.repo.hasCheckedInToday ? 'READY' : 'CHECK',
                          style: SoloText.label(8.5, color: SoloColors.textMuted, letterSpacing: 0.8),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Layer Toggle Row + Optional AI Note
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: solo.obsidian,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: solo.borderDim),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LayerChip(
                        label: 'TARGETS',
                        active: _layerMode == 'targets',
                        activeColor: solo.accent,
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
                const Spacer(),
                GestureDetector(
                  onTap: widget.onOpenDungeons,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: solo.secondary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: solo.secondary.withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_rounded, size: 13, color: solo.secondary),
                        const SizedBox(width: 4),
                        Text('DUNGEON GATES', style: SoloText.label(10, color: Colors.white, letterSpacing: 1.0)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (quest.aiAdaptationNote != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: SoloColors.emerald.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: SoloColors.emerald.withValues(alpha: 0.45)),
                ),
                child: Text(
                  '✦ ${quest.aiAdaptationNote}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SoloText.body(11.5, color: const Color(0xFFA7F3D0), weight: FontWeight.w600),
                ),
              ),
            ),

          // Full-Bleed Cinema 20-Muscle 3D Anatomy Stage + Floating Stage Pills
          Expanded(
            child: Stack(
              children: [
                AnatomyViewport(
                  controller: _viewer,
                  initialState: _buildViewerState(solo),
                  onMuscleTap: _openMuscleInspector,
                ),
                Positioned(
                  bottom: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: solo.obsidian.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: solo.borderDim),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StagePill(
                            label: 'FRONT',
                            active: _facing == 'front',
                            accent: solo.accent,
                            onTap: () {
                              if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                              setState(() => _facing = 'front');
                              _viewer.snapAngle('front');
                            },
                          ),
                          _StagePill(
                            label: 'BACK 180°',
                            active: _facing == 'back',
                            accent: solo.accent,
                            onTap: () {
                              if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                              setState(() => _facing = 'back');
                              _viewer.snapAngle('back');
                            },
                          ),
                          _StagePill(
                            label: isAnatomy ? 'ANATOMY' : 'SUIT X-RAY',
                            active: true,
                            accent: solo.accent,
                            onTap: () {
                              if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                              widget.repo.setAvatarAppearance(isAnatomy ? 'suit' : 'anatomy');
                            },
                          ),
                          _StagePill(
                            label: widget.repo.challenges.isEmpty
                                ? 'RIVALS'
                                : 'RANK #${widget.repo.challenges.first.myRank()}',
                            active: false,
                            accent: solo.secondary,
                            textColor: solo.secondary,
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

          // Chamfered Holographic Bottom Quest Dock (above FloatingSystemDock)
          Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.of(context).padding.bottom + 80),
            child: SystemWindowCard(
              highlighted: prReady || quest.isCleared,
              accentColor: quest.isCleared
                  ? SoloColors.emerald
                  : (prReady ? solo.secondary : solo.accent),
              chamfer: 14,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${quest.exercises.length} MOVES  •  ${quest.estimatedMinutes} MIN  •  ${quest.completedSets}/${quest.totalSets} SETS',
                              style: SoloText.mono(11, color: SoloColors.textMain),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              prReady
                                  ? '⚡ PR TRIAL UNLOCKED — TEST YOUR MAX'
                                  : 'NEXT MONTHLY PR TRIAL: ${widget.repo.prTrial.daysUntilMonthly} DAYS',
                              style: SoloText.label(
                                10,
                                color: prReady ? solo.secondary : SoloColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: quest.exercises
                            .map(
                              (e) => Container(
                                width: 14,
                                height: 5,
                                margin: const EdgeInsets.only(left: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: e.isCompleted
                                      ? solo.secondary
                                      : (e.completedSets > 0 ? solo.accent : Colors.white12),
                                  boxShadow: (e.isCompleted || e.completedSets > 0)
                                      ? [
                                          BoxShadow(
                                            color: (e.isCompleted ? solo.secondary : solo.accent)
                                                .withValues(alpha: 0.6),
                                            blurRadius: 6,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: TactileSystemButton(
                          label: quest.isCleared ? 'NEXT DAY QUEST →' : 'START DAILY QUEST',
                          icon: quest.isCleared ? Icons.fast_forward_rounded : Icons.play_arrow_rounded,
                          accentColor: quest.isCleared ? SoloColors.emerald : solo.accent,
                          onPressed: quest.isCleared
                              ? () => widget.repo.advanceToNextDayQuest()
                              : () => widget.onStartWorkout(),
                        ),
                      ),
                      const SizedBox(width: 9),
                      TactileSystemButton(
                        label: '✦ AI',
                        compact: true,
                        filled: false,
                        accentColor: solo.accent,
                        onPressed: widget.repo.isBusyAction ? null : _openAiSwapSheet,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.value,
    required this.lowLabel,
    required this.highLabel,
    required this.accent,
    required this.onPick,
  });

  final String label;
  final int value;
  final String lowLabel;
  final String highLabel;
  final Color accent;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: SoloText.label(10.5, color: SoloColors.textMain)),
            Text('$lowLabel → $highLabel', style: SoloText.body(10.5, color: SoloColors.textDim)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(5, (i) {
            final score = i + 1;
            final active = score == value;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                  onPick(score);
                },
                child: AnimatedContainer(
                  duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 140),
                  margin: EdgeInsets.only(right: i < 4 ? 6 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? accent.withValues(alpha: 0.24) : solo.obsidian,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: active ? accent : Colors.white12),
                  ),
                  child: Text(
                    '$score',
                    style: SoloText.mono(13, color: active ? Colors.white : SoloColors.textMuted),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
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
        duration: context.solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: SoloText.label(
            10,
            color: active ? SoloColors.voidBg : SoloColors.textMuted,
            letterSpacing: 1.0,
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
    required this.accent,
    required this.onTap,
    this.textColor,
  });
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.20) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: SoloText.label(
            10.5,
            color: active ? accent : (textColor ?? SoloColors.textMuted),
            letterSpacing: 0.9,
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
    final solo = context.solo;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: solo.obsidian,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: solo.borderDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SoloText.label(9.5, color: SoloColors.textMuted)),
          const SizedBox(height: 3),
          Text(value, style: SoloText.mono(13, color: accent)),
        ],
      ),
    );
  }
}

class _AiOptionTile extends StatelessWidget {
  const _AiOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: solo.obsidian,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: solo.borderDim),
        ),
        child: Row(
          children: [
            Icon(icon, color: solo.accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SoloText.body(14, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: SoloText.body(11.5, color: SoloColors.textMuted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: SoloColors.textDim),
          ],
        ),
      ),
    );
  }
}
