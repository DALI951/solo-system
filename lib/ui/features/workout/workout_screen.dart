import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/dungeon_engine.dart';
import '../../../data/services/program_engine.dart';
import '../../../domain/models/workout_plan.dart';
import '../../core/theme.dart';
import '../../core/widgets/anatomy_viewport.dart';
import '../../core/widgets/solo_hud.dart';

/// Multi-Mode Combat Arena:
/// 0. DAILY QUEST (3D/2D Demos, Isometric Hold Timer, Quick Presets, Global Rest, Quick Swap)
/// 1. DUNGEON GATES (EMOM / AMRAP / Tabata / S-Rank Red Gate interactive timers)
/// 2. 20-MOVE CODEX (Searchable, muscle-filterable 3D Library + Freestyle Set Logger)
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    super.key,
    required this.repo,
    this.initialDemoKey,
    this.requestedMode = 0,
    this.requestNonce = 0,
  });

  final SoloRepository repo;
  final String? initialDemoKey;
  final int requestedMode;
  final int requestNonce;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final AnatomyViewportController _viewer = AnatomyViewportController();
  final TextEditingController _codexSearchCtrl = TextEditingController();

  int _mode = 0; // 0 = Daily Quest, 1 = Dungeon Gates, 2 = 20-Move Codex
  int _selectedIdx = 0;
  int _repsInput = 16;
  EffortRating _effort = EffortRating.solid;
  bool _slowMo = false;
  bool _mode2D = false;
  bool _prAttemptMode = false;

  // Session telemetry stopwatch
  int _sessionSec = 0;
  int _sessionReps = 0;
  Timer? _sessionTimer;

  // Isometric Hold Timer (for Plank / Side Plank exercises)
  int _holdElapsedSec = 0;
  bool _holdRunning = false;
  Timer? _holdTimer;

  // Codex / Freestyle state
  MovementCatalogItem _codexSelected = ProgramEngine.movementLibrary.first;
  String _codexFilter = 'ALL';
  int _freestyleReps = 12;

  // Active Dungeon Gate combat timer state
  DungeonGate? _activeGate;
  int _gateRemainingSec = 0;
  int _gateElapsedSec = 0;
  int _gateReps = 0;
  bool _gateRunning = false;
  Timer? _gateTimer;

  @override
  void initState() {
    super.initState();
    _mode = widget.requestedMode;
    _applyFocusDemo(widget.initialDemoKey);
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _sessionSec += 1);
    });
  }

  @override
  void didUpdateWidget(covariant WorkoutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestNonce != oldWidget.requestNonce) {
      setState(() => _mode = widget.requestedMode);
      _applyFocusDemo(widget.initialDemoKey);
    } else if (widget.initialDemoKey != null && widget.initialDemoKey != oldWidget.initialDemoKey) {
      _applyFocusDemo(widget.initialDemoKey);
    }
  }

  void _applyFocusDemo(String? focusKey) {
    final exs = widget.repo.currentQuest.exercises;
    if (focusKey != null && focusKey.isNotEmpty) {
      final libFound = ProgramEngine.movementLibrary.where((m) => m.demoKey == focusKey);
      if (libFound.isNotEmpty) {
        _codexSelected = libFound.first;
      }
      final found = exs.indexWhere((e) => e.demoKey == focusKey);
      if (found >= 0) {
        _selectedIdx = found;
      } else if (libFound.isNotEmpty && _mode == 0) {
        _mode = 2; // Jump to 20-Move Codex if tapping a non-quest muscle
      }
    }
    if (exs.isNotEmpty) {
      if (_selectedIdx >= exs.length) _selectedIdx = 0;
      final ex = exs[_selectedIdx];
      _repsInput = _prAttemptMode
          ? (widget.repo.profile.prs[ex.prKey] ?? ex.targetReps) + 2
          : ex.targetReps;
    }
  }

  // ---- Isometric Hold Timer ----
  void _toggleHoldTimer() {
    if (_holdRunning) {
      _holdTimer?.cancel();
      setState(() {
        _holdRunning = false;
        if (_holdElapsedSec > 0) _repsInput = _holdElapsedSec.clamp(5, 600);
      });
    } else {
      if (context.solo.hapticsEnabled) HapticFeedback.mediumImpact();
      setState(() => _holdRunning = true);
      _holdTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _holdElapsedSec += 1;
          _repsInput = _holdElapsedSec.clamp(1, 600);
        });
      });
    }
  }

  void _resetHoldTimer() {
    _holdTimer?.cancel();
    setState(() {
      _holdRunning = false;
      _holdElapsedSec = 0;
    });
  }

  // ---- Active Dungeon Gate Timer (Cancellable + Haptic Phase Transitions) ----
  void _enterGate(DungeonGate gate) {
    _gateTimer?.cancel();
    if (context.solo.hapticsEnabled) HapticFeedback.heavyImpact();
    setState(() {
      _activeGate = gate;
      _gateRemainingSec = gate.totalSeconds;
      _gateElapsedSec = 0;
      _gateReps = 0;
      _gateRunning = true;
    });
    _startGateTicker();
  }

  void _startGateTicker() {
    _gateTimer?.cancel();
    _gateTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _activeGate == null) {
        t.cancel();
        return;
      }
      if (!_gateRunning) return;
      if (_gateRemainingSec <= 1) {
        t.cancel();
        if (context.solo.hapticsEnabled) HapticFeedback.heavyImpact();
        setState(() {
          _gateRemainingSec = 0;
          _gateRunning = false;
        });
        _finishActiveGate();
      } else {
        setState(() {
          _gateRemainingSec -= 1;
          _gateElapsedSec += 1;
        });
        final g = _activeGate!;
        if (g.restSeconds > 0) {
          final cycle = g.workSeconds + g.restSeconds;
          final pos = _gateElapsedSec % cycle;
          if (pos == 0 || pos == g.workSeconds) {
            if (context.solo.hapticsEnabled) HapticFeedback.mediumImpact();
          }
        }
      }
    });
  }

  void _abortActiveGate() {
    _gateTimer?.cancel();
    setState(() {
      _activeGate = null;
      _gateRunning = false;
      _gateRemainingSec = 0;
      _gateElapsedSec = 0;
      _gateReps = 0;
    });
    widget.repo.showBanner('GATE ABORTED', 'Dungeon timer stopped cleanly.', violet: false);
  }

  Future<void> _finishActiveGate() async {
    final gate = _activeGate;
    if (gate == null) return;
    _gateTimer?.cancel();
    final reps = _gateReps > 0 ? _gateReps : gate.targetReps;
    final elapsed = _gateElapsedSec > 0 ? _gateElapsedSec : gate.totalSeconds;
    setState(() {
      _activeGate = null;
      _gateRunning = false;
      _sessionReps += reps;
    });
    await widget.repo.completeDungeonRaid(
      gate: gate,
      repsCompleted: reps,
      elapsedSec: elapsed,
    );
  }

  void _openQuickSwapSheet(int exerciseIndex) {
    final solo = context.solo;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.90,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: SoloColors.textDim, borderRadius: BorderRadius.circular(99)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ QUICK EXERCISE SWAP ]', style: SoloText.label(10, color: solo.accent)),
                    Text('Replace Exercise in Today\'s Quest', style: SoloText.display(20)),
                  ],
                ),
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
                  return InkWell(
                    onTap: () async {
                      Navigator.pop(ctx);
                      await widget.repo.swapQuestExercise(exerciseIndex, item);
                    },
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        color: solo.obsidian,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: solo.borderDim),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: SoloText.display(16.5)),
                                Text(item.muscleLabel, style: SoloText.body(11.5, color: SoloColors.textMuted)),
                              ],
                            ),
                          ),
                          Icon(Icons.swap_horiz_rounded, color: solo.accent),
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
    _sessionTimer?.cancel();
    _holdTimer?.cancel();
    _gateTimer?.cancel();
    _codexSearchCtrl.dispose();
    super.dispose();
  }

  String _fmtMmSs(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final bottomInset = MediaQuery.of(context).padding.bottom + 94;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(14, 10, 14, bottomInset),
        children: [
          // Top Mode Selector (DAILY QUEST | DUNGEON GATES | 20-MOVE CODEX)
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: solo.obsidian,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: solo.borderDim),
            ),
            child: Row(
              children: [
                _ModeTab(label: 'DAILY QUEST', active: _mode == 0, onTap: () => setState(() => _mode = 0)),
                _ModeTab(label: 'DUNGEONS', active: _mode == 1, onTap: () => setState(() => _mode = 1)),
                _ModeTab(label: '20 CODEX', active: _mode == 2, onTap: () => setState(() => _mode = 2)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (_mode == 0) _buildDailyQuestArena(solo),
          if (_mode == 1) _buildDungeonArena(solo),
          if (_mode == 2) _buildCodexArena(solo),
        ],
      ),
    );
  }

  Widget _buildDailyQuestArena(SoloTokens solo) {
    final exs = widget.repo.currentQuest.exercises;
    if (exs.isEmpty) {
      return const Center(child: Text('No exercises scheduled today.'));
    }
    if (_selectedIdx >= exs.length) _selectedIdx = 0;
    final ex = exs[_selectedIdx];
    final currentPr = widget.repo.profile.prs[ex.prKey] ?? ex.targetReps;
    final prReady = widget.repo.prTrial.isTrialReady;
    final p = widget.repo.profile;
    final restRem = widget.repo.restRemainingSec;
    final estKcal = (_sessionReps * 0.42 + _sessionSec * 0.04).round();

    final viewerState = {
      'mode': 'targets',
      'clothMode': p.avatarAppearance,
      'sex': p.sex,
      'exercise': ex.demoKey,
      'slowMo': _slowMo,
      'mode2D': _mode2D,
      'prMode': _prAttemptMode,
      'showCallouts': false,
      'morph': p.proportions.toJson(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live Session Telemetry Strip
        Row(
          children: [
            _TelemetryChip(icon: Icons.schedule_rounded, label: _fmtMmSs(_sessionSec), color: solo.accent),
            const SizedBox(width: 7),
            _TelemetryChip(icon: Icons.bolt_rounded, label: '$_sessionReps REPS', color: solo.secondary),
            const SizedBox(width: 7),
            _TelemetryChip(icon: Icons.local_fire_department_rounded, label: '~$estKcal KCAL', color: SoloColors.amber),
            const Spacer(),
            GestureDetector(
              onTap: () => _openQuickSwapSheet(_selectedIdx),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: solo.obsidian,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: solo.borderBright),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 14, color: solo.accent),
                    const SizedBox(width: 4),
                    Text('SWAP', style: SoloText.label(10, color: solo.accent)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Title
        Text(
          _prAttemptMode
              ? '[ ⚡ PR BREAKTHROUGH TRIAL ACTIVE ]'
              : '[ EXERCISE ${_selectedIdx + 1}/${exs.length} • ${ex.muscleKey.toUpperCase()} ]',
          style: SoloText.label(10.5, color: _prAttemptMode ? solo.secondary : solo.accent),
        ),
        Text(ex.name, style: SoloText.display(23, height: 1.05)),
        const SizedBox(height: 8),

        // Exercise Switcher Chips
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: exs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 7),
            itemBuilder: (ctx, i) {
              final item = exs[i];
              final active = i == _selectedIdx;
              return ChoiceChip(
                label: Text(
                  '${item.isCompleted ? "✓ " : ""}${item.name.split(" ").first} (${item.completedSets}/${item.sets})',
                  style: SoloText.body(
                    11.5,
                    weight: FontWeight.w700,
                    color: active ? SoloColors.voidBg : SoloColors.textMain,
                  ),
                ),
                selected: active,
                selectedColor: solo.accent,
                backgroundColor: solo.panel,
                side: BorderSide(
                  color: item.isCompleted ? SoloColors.emerald : solo.borderDim,
                ),
                onSelected: (_) {
                  _resetHoldTimer();
                  setState(() {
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
        const SizedBox(height: 11),

        // Cinema 3D Skinned Demo Stage
        _build3dStage(
          solo: solo,
          viewerState: viewerState,
          prBadge: 'PR: $currentPr ${ex.unit}',
          cues: ex.cues,
          accentOverride: _prAttemptMode ? solo.secondary : null,
        ),
        const SizedBox(height: 12),

        // PR Trial Banner when unlocked
        if (prReady)
          SystemWindowCard(
            margin: const EdgeInsets.only(bottom: 12),
            accentColor: solo.secondary,
            highlighted: _prAttemptMode,
            chamfer: 10,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('[ ⚡ PR TRIAL UNLOCKED ]', style: SoloText.label(10.5, color: solo.secondary)),
                      Text(
                        'Test your 1-set max & broadcast to Rivals.',
                        style: SoloText.body(11.5, color: SoloColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _prAttemptMode,
                  activeThumbColor: solo.secondary,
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

        // Built-in Isometric Hold Timer when exercise uses seconds (Plank / Side Plank)
        if (ex.unit == 'sec')
          SystemWindowCard(
            margin: const EdgeInsets.only(bottom: 12),
            accentColor: solo.accent,
            chamfer: 11,
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                ReadinessGauge(
                  progress: (_holdElapsedSec / ex.targetReps.clamp(1, 300)).clamp(0.0, 1.0),
                  centerText: '${_holdElapsedSec}s',
                  subText: 'HOLD',
                  color: _holdRunning ? SoloColors.emerald : solo.accent,
                  size: 68,
                  strokeWidth: 5.5,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ISOMETRIC HOLD TIMER', style: SoloText.label(10, color: solo.accent)),
                      Text(
                        'Target: ${ex.targetReps}s — auto-fills your set log.',
                        style: SoloText.body(11.5, color: SoloColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TactileSystemButton(
                              label: _holdRunning ? 'PAUSE' : 'START HOLD',
                              compact: true,
                              accentColor: _holdRunning ? SoloColors.amber : SoloColors.emerald,
                              onPressed: _toggleHoldTimer,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TactileSystemButton(
                            label: 'RESET',
                            compact: true,
                            filled: false,
                            onPressed: _resetHoldTimer,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Guided Set-by-Set Tracker Card
        SystemWindowCard(
          chamfer: 14,
          highlighted: restRem > 0,
          accentColor: restRem > 0 ? SoloColors.amber : solo.accent,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SET ${(ex.completedSets + 1).clamp(1, ex.sets)} OF ${ex.sets}',
                    style: SoloText.display(18, letterSpacing: 1.2),
                  ),
                  if (restRem > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => widget.repo.adjustGlobalRestTimer(-15),
                          child: _RestAdjustBtn(label: '-15s'),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: SoloColors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: SoloColors.amber),
                          ),
                          child: Text(
                            _fmtMmSs(restRem),
                            style: SoloText.mono(12, color: SoloColors.amber),
                          ),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () => widget.repo.adjustGlobalRestTimer(15),
                          child: _RestAdjustBtn(label: '+15s'),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: widget.repo.cancelGlobalRestTimer,
                          child: _RestAdjustBtn(label: 'SKIP', color: SoloColors.crimson),
                        ),
                      ],
                    )
                  else
                    Text(
                      'TARGET: ${ex.targetReps} ${ex.unit.toUpperCase()}',
                      style: SoloText.mono(11.5, color: SoloColors.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Precision Tabular Rep Stepper + Quick Presets
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: solo.obsidian,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: solo.borderDim),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StepBtn(
                          icon: Icons.remove,
                          accent: solo.accent,
                          onTap: () => setState(() => _repsInput = (_repsInput - 1).clamp(1, 400)),
                        ),
                        Column(
                          children: [
                            Text('$_repsInput', style: SoloText.mono(34, color: Colors.white, height: 1.0)),
                            const SizedBox(height: 2),
                            Text(
                              '${ex.unit.toUpperCase()} COMPLETED',
                              style: SoloText.label(10, color: solo.accent),
                            ),
                          ],
                        ),
                        _StepBtn(
                          icon: Icons.add,
                          accent: solo.accent,
                          onTap: () => setState(() => _repsInput = (_repsInput + 1).clamp(1, 400)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _QuickPresetChip(
                          label: '-5',
                          onTap: () => setState(() => _repsInput = (_repsInput - 5).clamp(1, 400)),
                        ),
                        const SizedBox(width: 6),
                        _QuickPresetChip(
                          label: 'TARGET (${ex.targetReps})',
                          accent: solo.accent,
                          onTap: () => setState(() => _repsInput = ex.targetReps),
                        ),
                        const SizedBox(width: 6),
                        _QuickPresetChip(
                          label: '+5',
                          onTap: () => setState(() => _repsInput = (_repsInput + 5).clamp(1, 400)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('SET EFFORT FEEDBACK', style: SoloText.label(10, color: SoloColors.textMuted)),
                  Text(
                    'Easy Streak: ${widget.repo.prTrial.consecutiveEasyLogs}/3',
                    style: SoloText.mono(
                      10.5,
                      color: widget.repo.prTrial.consecutiveEasyLogs >= 3
                          ? solo.secondary
                          : SoloColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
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
                    color: solo.accent,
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
                child: TactileSystemButton(
                  label: _prAttemptMode
                      ? '⚡ LOG PR & NOTIFY RIVALS'
                      : 'COMPLETE SET & START REST',
                  accentColor: _prAttemptMode ? solo.secondary : solo.accent,
                  loading: widget.repo.isBusyAction,
                  onPressed: widget.repo.isBusyAction
                      ? null
                      : () async {
                          if (solo.hapticsEnabled) HapticFeedback.mediumImpact();
                          final logged = _repsInput;
                          _resetHoldTimer();
                          await widget.repo.logSet(
                            exerciseIndex: _selectedIdx,
                            repsDone: logged,
                            effort: _effort,
                            isPrTrialAttempt: _prAttemptMode,
                          );
                          if (!mounted) return;
                          setState(() => _sessionReps += logged);
                          if (_prAttemptMode) {
                            setState(() => _prAttemptMode = false);
                          } else {
                            widget.repo.startGlobalRestTimer(ex.restSec, label: ex.name);
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDungeonArena(SoloTokens solo) {
    final active = _activeGate;
    if (active != null) {
      final cycle = active.workSeconds + active.restSeconds;
      final isRestPhase = active.restSeconds > 0 && (_gateElapsedSec % cycle) >= active.workSeconds;
      final phaseColor = isRestPhase ? SoloColors.amber : active.accentColor;
      final progress = active.totalSeconds <= 0
          ? 0.0
          : (1.0 - (_gateRemainingSec / active.totalSeconds)).clamp(0.0, 1.0);

      return Column(
        children: [
          SystemWindowCard(
            highlighted: true,
            accentColor: phaseColor,
            chamfer: 16,
            child: Column(
              children: [
                Row(
                  children: [
                    HexRankCrest(rankLetter: active.rankLetter, color: active.accentColor, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '[ ${active.modeLabel} • ${isRestPhase ? "RECOVERY WINDOW" : "COMBAT PHASE"} ]',
                            style: SoloText.label(10, color: phaseColor),
                          ),
                          Text(active.title, style: SoloText.display(20)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ReadinessGauge(
                  progress: progress,
                  centerText: _fmtMmSs(_gateRemainingSec),
                  subText: isRestPhase ? 'REST' : 'WORK',
                  color: phaseColor,
                  size: 162,
                  strokeWidth: 10,
                ),
                const SizedBox(height: 16),

                // Live Rep Counter inside Dungeon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: solo.obsidian,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: active.accentColor.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    children: [
                      Text('VERIFIED REPS LOGGED', style: SoloText.label(10, color: SoloColors.textMuted)),
                      const SizedBox(height: 2),
                      Text(
                        '$_gateReps / ${active.targetReps}',
                        style: SoloText.mono(26, color: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _QuickPresetChip(
                            label: '+1 REP',
                            accent: active.accentColor,
                            onTap: () => setState(() => _gateReps += 1),
                          ),
                          const SizedBox(width: 7),
                          _QuickPresetChip(
                            label: '+5 REPS',
                            accent: active.accentColor,
                            onTap: () => setState(() => _gateReps += 5),
                          ),
                          const SizedBox(width: 7),
                          _QuickPresetChip(
                            label: '+10 REPS',
                            accent: active.accentColor,
                            onTap: () => setState(() => _gateReps += 10),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Protocol Steps
                ...active.steps.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.chevron_right_rounded, size: 16, color: active.accentColor),
                        const SizedBox(width: 4),
                        Expanded(child: Text(s, style: SoloText.body(12, color: SoloColors.textMuted))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: TactileSystemButton(
                        label: _gateRunning ? 'PAUSE' : 'RESUME',
                        filled: false,
                        accentColor: SoloColors.amber,
                        onPressed: () => setState(() => _gateRunning = !_gateRunning),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: TactileSystemButton(
                        label: 'CLEAR & CLAIM +${active.xpReward} XP',
                        accentColor: SoloColors.emerald,
                        loading: widget.repo.isBusyAction,
                        onPressed: widget.repo.isBusyAction ? null : _finishActiveGate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  child: TactileSystemButton(
                    label: 'STOP / ABORT GATE',
                    compact: true,
                    filled: false,
                    accentColor: SoloColors.crimson,
                    onPressed: _abortActiveGate,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('[ INSTANT DUNGEON GATES ]', style: SoloText.label(10.5, color: solo.accent)),
        Text('Conditioning & Boss Timers', style: SoloText.display(23)),
        const SizedBox(height: 4),
        Text(
          'High-intensity EMOM, AMRAP, Tabata & Survival protocols that award real XP, update your 20-muscle heatmap, and unlock achievements.',
          style: SoloText.body(12, color: SoloColors.textMuted),
        ),
        const SizedBox(height: 14),
        ...DungeonEngine.gates.map((gate) {
          final cleared = widget.repo.completedDungeonIds.contains(gate.id);
          return SystemWindowCard(
            margin: const EdgeInsets.only(bottom: 11),
            accentColor: gate.accentColor,
            highlighted: gate.id == 'red_gate_100',
            chamfer: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    HexRankCrest(
                      rankLetter: gate.rankLetter,
                      color: gate.accentColor,
                      size: 46,
                      animate: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '${gate.modeLabel}  •  ${gate.durationLabel}',
                                style: SoloText.label(10, color: gate.accentColor),
                              ),
                              if (cleared) ...[
                                const SizedBox(width: 8),
                                Text('✓ CLEARED', style: SoloText.label(9.5, color: SoloColors.emerald)),
                              ],
                            ],
                          ),
                          Text(gate.title, style: SoloText.display(18.5)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: gate.accentColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: gate.accentColor.withValues(alpha: 0.6)),
                      ),
                      child: Text('+${gate.xpReward} XP', style: SoloText.mono(10.5, color: gate.accentColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(gate.subtitle, style: SoloText.body(12, color: SoloColors.textMuted)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TactileSystemButton(
                    label: 'ENTER ${gate.rankLetter}-RANK GATE',
                    compact: true,
                    icon: Icons.play_arrow_rounded,
                    accentColor: gate.accentColor,
                    onPressed: () => _enterGate(gate),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCodexArena(SoloTokens solo) {
    final q = _codexSearchCtrl.text.trim().toLowerCase();
    final filtered = ProgramEngine.movementLibrary.where((m) {
      final matchesText = q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.muscleLabel.toLowerCase().contains(q);
      if (!matchesText) return false;
      return switch (_codexFilter) {
        'PUSH' => const ['chest', 'upper_chest', 'front_delts', 'side_delts', 'triceps'].contains(m.muscleKey),
        'PULL' => const ['lats', 'mid_back', 'biceps', 'lower_back'].contains(m.muscleKey),
        'LEGS' => const ['quads', 'hamstrings', 'glutes', 'calves'].contains(m.muscleKey),
        'CORE' => const ['upper_abs', 'lower_abs', 'obliques', 'serratus'].contains(m.muscleKey),
        _ => true,
      };
    }).toList();

    final p = widget.repo.profile;
    final viewerState = {
      'mode': 'targets',
      'clothMode': p.avatarAppearance,
      'sex': p.sex,
      'exercise': _codexSelected.demoKey,
      'slowMo': _slowMo,
      'mode2D': _mode2D,
      'prMode': false,
      'showCallouts': false,
      'morph': p.proportions.toJson(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('[ 20-MOVEMENT BIOMECHANICAL CODEX ]', style: SoloText.label(10.5, color: solo.accent)),
        Text(_codexSelected.name, style: SoloText.display(22)),
        const SizedBox(height: 8),

        _build3dStage(
          solo: solo,
          viewerState: viewerState,
          prBadge: _codexSelected.muscleKey.toUpperCase(),
          cues: _codexSelected.cues,
        ),
        const SizedBox(height: 10),

        // Instant Freestyle Set Logger
        SystemWindowCard(
          chamfer: 12,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _StepBtn(
                icon: Icons.remove,
                accent: solo.accent,
                onTap: () => setState(() => _freestyleReps = (_freestyleReps - 1).clamp(1, 300)),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  Text('$_freestyleReps', style: SoloText.mono(22, color: Colors.white, height: 1.0)),
                  Text('REPS/SEC', style: SoloText.label(8.5, color: solo.accent)),
                ],
              ),
              const SizedBox(width: 12),
              _StepBtn(
                icon: Icons.add,
                accent: solo.accent,
                onTap: () => setState(() => _freestyleReps = (_freestyleReps + 1).clamp(1, 300)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TactileSystemButton(
                  label: 'LOG FREESTYLE',
                  compact: true,
                  loading: widget.repo.isBusyAction,
                  onPressed: widget.repo.isBusyAction
                      ? null
                      : () async {
                          await widget.repo.logFreestyleSet(
                            move: _codexSelected,
                            repsDone: _freestyleReps,
                          );
                          if (mounted) setState(() => _sessionReps += _freestyleReps);
                        },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Search & Filter Bar
        TextField(
          controller: _codexSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search 20 biomechanical movements or muscles...',
            prefixIcon: Icon(Icons.search_rounded, size: 19, color: SoloColors.textMuted),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['ALL', 'PUSH', 'PULL', 'LEGS', 'CORE'].map((f) {
              final sel = _codexFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    f,
                    style: SoloText.label(10.5, color: sel ? SoloColors.voidBg : SoloColors.textMain),
                  ),
                  selected: sel,
                  selectedColor: solo.accent,
                  backgroundColor: solo.panel,
                  onSelected: (_) => setState(() => _codexFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        ...filtered.map((item) {
          final active = _codexSelected.demoKey == item.demoKey;
          return GestureDetector(
            onTap: () {
              if (solo.hapticsEnabled) HapticFeedback.selectionClick();
              setState(() => _codexSelected = item);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: active ? solo.accent.withValues(alpha: 0.16) : solo.panel,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: active ? solo.accent : solo.borderDim),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.name, style: SoloText.display(16.5)),
                        Text(item.muscleLabel, style: SoloText.body(11.5, color: SoloColors.textMuted)),
                      ],
                    ),
                  ),
                  Icon(
                    active ? Icons.view_in_ar_rounded : Icons.play_circle_outline_rounded,
                    color: solo.accent,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _build3dStage({
    required SoloTokens solo,
    required Map<String, dynamic> viewerState,
    required String prBadge,
    required List<String> cues,
    Color? accentOverride,
  }) {
    final borderCol = accentOverride ?? solo.borderBright;
    return Container(
      height: 318,
      decoration: BoxDecoration(
        color: solo.obsidian,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderCol, width: 1.3),
        boxShadow: [
          BoxShadow(color: borderCol.withValues(alpha: 0.16), blurRadius: 16),
        ],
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
                color: solo.obsidian.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: solo.borderDim),
              ),
              child: Text(
                prBadge,
                style: SoloText.mono(11, color: accentOverride ?? solo.accent),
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
                  accent: solo.accent,
                  onTap: () => setState(() => _slowMo = !_slowMo),
                ),
                const SizedBox(width: 6),
                _DemoToggle(
                  label: _mode2D ? '2D ON' : '3D / 2D',
                  active: _mode2D,
                  accent: solo.accent,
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
              runSpacing: 5,
              children: cues
                  .map(
                    (c) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: solo.obsidian.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: solo.borderDim),
                      ),
                      child: Text(
                        '✓ $c',
                        style: SoloText.body(10.5, color: const Color(0xFFCDEEFF)),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (solo.hapticsEnabled) HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? solo.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: SoloText.label(
              10.5,
              color: active ? SoloColors.voidBg : SoloColors.textMuted,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _TelemetryChip extends StatelessWidget {
  const _TelemetryChip({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: solo.obsidian,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(label, style: SoloText.mono(10.5, color: Colors.white)),
        ],
      ),
    );
  }
}

class _RestAdjustBtn extends StatelessWidget {
  const _RestAdjustBtn({required this.label, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? SoloColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: context.solo.obsidian,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Text(label, style: SoloText.mono(9.5, color: c)),
    );
  }
}

class _QuickPresetChip extends StatelessWidget {
  const _QuickPresetChip({required this.label, required this.onTap, this.accent});
  final String label;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final c = accent ?? SoloColors.textMuted;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (solo.hapticsEnabled) HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: solo.panel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.withValues(alpha: 0.4)),
          ),
          child: Text(label, style: SoloText.mono(10.5, color: accent ?? Colors.white)),
        ),
      ),
    );
  }
}

class _DemoToggle extends StatelessWidget {
  const _DemoToggle({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? accent : context.solo.obsidian.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: accent.withValues(alpha: 0.7)),
        ),
        child: Text(
          label,
          style: SoloText.label(
            10,
            color: active ? SoloColors.voidBg : SoloColors.textMain,
          ),
        ),
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.accent, required this.onTap});
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return InkWell(
      onTap: () {
        if (solo.hapticsEnabled) HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: accent.withValues(alpha: 0.75)),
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
    final solo = context.solo;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (solo.hapticsEnabled) HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.22) : solo.obsidian,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? color : Colors.white12),
          ),
          child: Text(
            label,
            style: SoloText.body(12, color: active ? color : SoloColors.textMuted, weight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
