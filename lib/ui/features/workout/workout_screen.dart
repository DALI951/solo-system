import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/program_engine.dart';
import '../../../domain/models/workout_plan.dart';
import '../../core/theme.dart';
import '../../core/widgets/anatomy_viewport.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    super.key,
    required this.repo,
    this.initialDemoKey,
  });

  final SoloRepository repo;
  final String? initialDemoKey;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final AnatomyViewportController _viewer = AnatomyViewportController();
  int _selectedIdx = 0;
  int _repsInput = 16;
  EffortRating _effort = EffortRating.solid;
  bool _slowMo = false;
  bool _mode2D = false;
  bool _prAttemptMode = false;

  // Optional free-preview movement from the 18-Movement Library or tapping a resting muscle!
  MovementCatalogItem? _previewMove;

  int _restRemaining = 0;
  Timer? _restTimer;

  @override
  void initState() {
    super.initState();
    _applyFocusDemo(widget.initialDemoKey);
  }

  @override
  void didUpdateWidget(covariant WorkoutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDemoKey != null && widget.initialDemoKey != oldWidget.initialDemoKey) {
      _applyFocusDemo(widget.initialDemoKey);
    }
  }

  void _applyFocusDemo(String? focusKey) {
    final exs = widget.repo.currentQuest.exercises;
    if (exs.isEmpty) return;
    if (focusKey != null && focusKey.isNotEmpty) {
      final found = exs.indexWhere((e) => e.demoKey == focusKey);
      if (found >= 0) {
        _selectedIdx = found;
        _previewMove = null;
      } else {
        // Jump directly to that exact movement in the 18-movement library!
        final libFound = ProgramEngine.movementLibrary.where((m) => m.demoKey == focusKey);
        if (libFound.isNotEmpty) {
          _previewMove = libFound.first;
        }
      }
    }
    if (_selectedIdx >= exs.length) _selectedIdx = 0;
    final ex = exs[_selectedIdx];
    _repsInput = _prAttemptMode
        ? (widget.repo.profile.prs[ex.prKey] ?? ex.targetReps) + 2
        : ex.targetReps;
  }

  void _startRest(int sec) {
    _restTimer?.cancel();
    setState(() => _restRemaining = sec);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_restRemaining <= 1) {
        t.cancel();
        HapticFeedback.mediumImpact();
        setState(() => _restRemaining = 0);
      } else {
        setState(() => _restRemaining -= 1);
      }
    });
  }

  void _openMovementLibrary() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SoloColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SoloColors.borderBright),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: SoloColors.textDim, borderRadius: BorderRadius.circular(99)),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '18 BIOMECHANICAL 3D MOVEMENTS',
                          style: TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                        ),
                        SizedBox(height: 2),
                        Text('Tap any exercise to inspect its 3D form', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: ProgramEngine.movementLibrary.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final item = ProgramEngine.movementLibrary[i];
                  final active = _previewMove?.demoKey == item.demoKey;
                  return InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _previewMove = item);
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        color: active ? SoloColors.cyan.withValues(alpha: 0.16) : SoloColors.obsidian,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: active ? SoloColors.cyan : SoloColors.borderDim),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(item.muscleLabel, style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5)),
                              ],
                            ),
                          ),
                          const Icon(Icons.play_circle_outline_rounded, color: SoloColors.cyan, size: 22),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exs = widget.repo.currentQuest.exercises;
    if (exs.isEmpty) {
      return const Center(child: Text('No exercises scheduled today.'));
    }
    if (_selectedIdx >= exs.length) _selectedIdx = 0;
    final ex = exs[_selectedIdx];
    final currentPr = widget.repo.profile.prs[ex.prKey] ?? ex.targetReps;
    final prReady = widget.repo.prTrial.isTrialReady;

    final activeDemoKey = _previewMove?.demoKey ?? ex.demoKey;
    final activeTitle = _previewMove?.name ?? ex.name;
    final activeCues = _previewMove?.cues ?? ex.cues;
    final p = widget.repo.profile;

    final viewerState = {
      'mode': 'targets',
      'clothMode': p.avatarAppearance,
      'sex': p.sex,
      'exercise': activeDemoKey,
      'slowMo': _slowMo,
      'mode2D': _mode2D,
      'prMode': _prAttemptMode,
      'showCallouts': false,
      'morph': p.proportions.toJson(),
    };

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _previewMove != null
                          ? '3D FORM LIBRARY PREVIEW'
                          : (_prAttemptMode
                              ? '⚡ PR TRIAL MODE ACTIVE'
                              : 'ACTIVE QUEST • EXERCISE ${_selectedIdx + 1}/${exs.length}'),
                      style: TextStyle(
                        color: _prAttemptMode ? SoloColors.violet : SoloColors.cyan,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeTitle,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _openMovementLibrary,
                icon: const Icon(Icons.view_list_rounded, size: 16),
                label: const Text('18 MOVES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SoloColors.cyan,
                  side: const BorderSide(color: SoloColors.borderBright),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Exercise Switcher Pills for Today's Quest
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: exs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (ctx, i) {
                final item = exs[i];
                final active = _previewMove == null && i == _selectedIdx;
                return ChoiceChip(
                  label: Text(
                    '${item.isCompleted ? "✓ " : ""}${item.name.split(" ").first} (${item.completedSets}/${item.sets})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? SoloColors.voidBg : SoloColors.textMain,
                    ),
                  ),
                  selected: active,
                  selectedColor: SoloColors.cyan,
                  backgroundColor: SoloColors.panel,
                  side: BorderSide(
                    color: item.isCompleted ? SoloColors.violet : SoloColors.borderDim,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _previewMove = null;
                      _selectedIdx = i;
                      _repsInput = _prAttemptMode
                          ? (widget.repo.profile.prs[item.prKey] ?? item.targetReps) + 2
                          : item.targetReps;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Cinema 3D Skinned Demo Stage (with 0.5x Slow-Mo + 2D Biomechanics + Correct/Mistake Form)
          Container(
            height: 336,
            decoration: BoxDecoration(
              color: SoloColors.obsidian,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _prAttemptMode ? SoloColors.violet : SoloColors.borderBright,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                AnatomyViewport(
                  controller: _viewer,
                  initialState: viewerState,
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: SoloColors.obsidian.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SoloColors.borderDim),
                    ),
                    child: Text(
                      'PR: $currentPr ${ex.unit}',
                      style: TextStyle(
                        color: _prAttemptMode ? SoloColors.violet : SoloColors.cyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    children: [
                      _DemoToggle(
                        label: '0.5× SLOW',
                        active: _slowMo,
                        onTap: () => setState(() => _slowMo = !_slowMo),
                      ),
                      const SizedBox(width: 6),
                      _DemoToggle(
                        label: _mode2D ? '2D ON' : '3D / 2D',
                        active: _mode2D,
                        onTap: () => setState(() => _mode2D = !_mode2D),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  right: 10,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: activeCues
                        .map(
                          (c) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: SoloColors.obsidian.withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: SoloColors.borderDim),
                            ),
                            child: Text(
                              '✓ $c',
                              style: const TextStyle(fontSize: 10.5, color: Color(0xFFCDEEFF)),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),

          if (_previewMove != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => setState(() => _previewMove = null),
              icon: const Icon(Icons.arrow_back_rounded, size: 17),
              label: Text('RETURN TO TODAY\'S QUEST (${ex.name.toUpperCase()})'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SoloColors.cyan,
                side: const BorderSide(color: SoloColors.borderBright),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ],

          const SizedBox(height: 12),

          if (prReady)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: SoloColors.violetDeep.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SoloColors.violet),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '⚡ PR TRIAL UNLOCKED',
                          style: TextStyle(
                            color: Color(0xFFE9D5FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Toggle PR Mode to test your true 1-set max & notify rivals.',
                          style: TextStyle(color: SoloColors.textMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _prAttemptMode,
                    activeThumbColor: SoloColors.violet,
                    onChanged: (v) {
                      setState(() {
                        _prAttemptMode = v;
                        _repsInput = v ? currentPr + 2 : ex.targetReps;
                      });
                    },
                  ),
                ],
              ),
            ),

          // Guided Set-by-Set Tracker Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SoloColors.panel,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: SoloColors.borderDim),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'SET ${(ex.completedSets + 1).clamp(1, ex.sets)} OF ${ex.sets}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    if (_restRemaining > 0)
                      GestureDetector(
                        onTap: () {
                          _restTimer?.cancel();
                          setState(() => _restRemaining = 0);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: SoloColors.amber.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: SoloColors.amber),
                          ),
                          child: Text(
                            'REST 0:${_restRemaining.toString().padLeft(2, "0")}  (TAP SKIP)',
                            style: const TextStyle(
                              color: SoloColors.amber,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        'TARGET: ${ex.targetReps} ${ex.unit}',
                        style: const TextStyle(
                          color: SoloColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: SoloColors.obsidian,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _StepBtn(
                        icon: Icons.remove,
                        onTap: () => setState(() => _repsInput = (_repsInput - 1).clamp(1, 300)),
                      ),
                      Column(
                        children: [
                          Text(
                            '$_repsInput',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, height: 1),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${ex.unit.toUpperCase()} COMPLETED',
                            style: const TextStyle(
                              color: SoloColors.cyan,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      _StepBtn(
                        icon: Icons.add,
                        onTap: () => setState(() => _repsInput = (_repsInput + 1).clamp(1, 300)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SET EFFORT FEEDBACK',
                      style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Easy Streak: ${widget.repo.prTrial.consecutiveEasyLogs}/3',
                      style: TextStyle(
                        color: widget.repo.prTrial.consecutiveEasyLogs >= 3
                            ? SoloColors.violet
                            : SoloColors.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _EffortBtn(
                      label: 'Too Easy',
                      active: _effort == EffortRating.tooEasy,
                      color: SoloColors.emerald,
                      onTap: () => setState(() => _effort = EffortRating.tooEasy),
                    ),
                    const SizedBox(width: 8),
                    _EffortBtn(
                      label: 'Solid',
                      active: _effort == EffortRating.solid,
                      color: SoloColors.cyan,
                      onTap: () => setState(() => _effort = EffortRating.solid),
                    ),
                    const SizedBox(width: 8),
                    _EffortBtn(
                      label: 'Maxed Out',
                      active: _effort == EffortRating.maxedOut,
                      color: SoloColors.crimson,
                      onTap: () => setState(() => _effort = EffortRating.maxedOut),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: widget.repo.isBusyAction
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            setState(() => _previewMove = null);
                            await widget.repo.logSet(
                              exerciseIndex: _selectedIdx,
                              repsDone: _repsInput,
                              effort: _effort,
                              isPrTrialAttempt: _prAttemptMode,
                            );
                            if (!mounted) return;
                            if (_prAttemptMode) {
                              setState(() => _prAttemptMode = false);
                            } else {
                              _startRest(ex.restSec);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _prAttemptMode
                          ? SoloColors.violet
                          : SoloColors.cyan.withValues(alpha: 0.24),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                        side: BorderSide(
                          color: _prAttemptMode ? SoloColors.violet : SoloColors.cyan,
                        ),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.1),
                    ),
                    child: Text(
                      _prAttemptMode
                          ? '⚡ LOG PR & NOTIFY RIVALS'
                          : 'COMPLETE SET & START REST',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoToggle extends StatelessWidget {
  const _DemoToggle({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? SoloColors.cyan : SoloColors.obsidian.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: SoloColors.borderBright),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? SoloColors.voidBg : SoloColors.textMain,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: SoloColors.cyan.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: SoloColors.borderBright),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _EffortBtn extends StatelessWidget {
  const _EffortBtn({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.22) : SoloColors.obsidian,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? color : Colors.white12),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? color : SoloColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
