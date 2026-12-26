import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/hunter_stats_engine.dart';
import '../../../data/services/skill_tree_engine.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';

/// Flagship Hunter Status Window:
/// 1. Overview (Rank Crest, Level/XP, 5-Axis Radar Chart, Attributes, Readiness, Private Weight Log)
/// 2. Interactive Calisthenics Skill Tree (Push / Pull / Legs / Core -> Tap to launch 3D Demo)
/// 3. Analytics & History (12-Week Activity Heatmap, 7-Day Volume Chart, Chronological Session Log)
/// 4. Trophies & Titles (14 Achievements + Equipable Hunter Titles)
class StatusScreen extends StatefulWidget {
  const StatusScreen({
    super.key,
    required this.repo,
    required this.onInspect3dMovement,
    required this.onOpenDungeons,
  });

  final SoloRepository repo;
  final ValueChanged<String> onInspect3dMovement;
  final VoidCallback onOpenDungeons;

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  int _section = 0; // 0 = Status, 1 = Skill Tree, 2 = Analytics, 3 = Trophies
  String _skillBranch = 'push'; // push | pull | legs | core

  void _openWeightLogDialog() {
    final solo = context.solo;
    final ctrl = TextEditingController(text: widget.repo.profile.weightKg.toStringAsFixed(1));
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: solo.panel,
        title: Text('Log Body Weight (Private)', style: SoloText.display(20)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Weight (kg)',
            helperText: 'Stored 100% privately — never shared on public leaderboards.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final v = double.tryParse(ctrl.text.trim());
              if (v != null && v >= 35 && v <= 220) {
                await widget.repo.logBodyWeight(v);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: solo.accent, foregroundColor: SoloColors.voidBg),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openTitlePicker(List<String> unlocked) {
    final solo = context.solo;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('[ EQUIPABLE HUNTER TITLES ]', style: SoloText.label(10.5, color: solo.accent)),
            const SizedBox(height: 3),
            Text('Select Active Title', style: SoloText.display(22)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: unlocked.map((t) {
                final active = widget.repo.profile.equippedTitle == t;
                return ChoiceChip(
                  label: Text(t),
                  selected: active,
                  selectedColor: solo.accent,
                  labelStyle: SoloText.body(
                    12.5,
                    color: active ? SoloColors.voidBg : SoloColors.textMain,
                    weight: FontWeight.w700,
                  ),
                  onSelected: (_) async {
                    Navigator.pop(ctx);
                    await widget.repo.setEquippedTitle(t);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _openSkillNodeSheet(SkillTreeNode node) {
    final solo = context.solo;
    final statusColor = switch (node.status) {
      SkillNodeStatus.mastered => SoloColors.emerald,
      SkillNodeStatus.inProgress => solo.accent,
      SkillNodeStatus.unlocked => solo.secondary,
      SkillNodeStatus.locked => SoloColors.textDim,
    };
    final statusText = switch (node.status) {
      SkillNodeStatus.mastered => 'MASTERED',
      SkillNodeStatus.inProgress => 'IN PROGRESS',
      SkillNodeStatus.unlocked => 'UNLOCKED',
      SkillNodeStatus.locked => 'LOCKED — BUILD PREREQUISITE',
    };

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: statusColor.withValues(alpha: 0.8)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
            Text(
              'TIER ${node.tier}  •  $statusText',
              style: SoloText.label(10.5, color: statusColor),
            ),
            const SizedBox(height: 3),
            Text(node.name, style: SoloText.display(24)),
            const SizedBox(height: 4),
            Text(node.requirementText, style: SoloText.body(12.5, color: SoloColors.textMuted)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: node.progress,
                minHeight: 7,
                color: statusColor,
                backgroundColor: Colors.white12,
              ),
            ),
            const SizedBox(height: 14),
            Text('BIOMECHANICAL FORM CUES', style: SoloText.label(10, color: SoloColors.textMuted)),
            const SizedBox(height: 6),
            ...node.cues.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 15, color: solo.accent),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c, style: SoloText.body(12.5))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TactileSystemButton(
                label: 'INSPECT 3D FORM & LOG SET',
                icon: Icons.view_in_ar_rounded,
                accentColor: solo.accent,
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.onInspect3dMovement(node.demoKey);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final status = widget.repo.hunterStatus;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(14, 10, 14, MediaQuery.of(context).padding.bottom + 94),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ SYSTEM STATUS WINDOW ]', style: SoloText.label(10.5, color: solo.accent)),
                    Text('Hunter Profile & Mastery', style: SoloText.display(24, height: 1.05)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: solo.obsidian,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: status.rank.color.withValues(alpha: 0.7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('POWER', style: SoloText.label(8.5, color: SoloColors.textMuted)),
                    Text('${status.combatPower}', style: SoloText.mono(13.5, color: status.rank.color)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Sub-Tab Selector
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: solo.obsidian,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: solo.borderDim),
            ),
            child: Row(
              children: [
                _SectionTab(label: 'STATUS', active: _section == 0, onTap: () => setState(() => _section = 0)),
                _SectionTab(label: 'SKILLS', active: _section == 1, onTap: () => setState(() => _section = 1)),
                _SectionTab(label: 'ANALYTICS', active: _section == 2, onTap: () => setState(() => _section = 2)),
                _SectionTab(label: 'TROPHIES', active: _section == 3, onTap: () => setState(() => _section = 3)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_section == 0) _buildStatusOverview(status, solo),
          if (_section == 1) _buildSkillTreeSection(solo),
          if (_section == 2) _buildAnalyticsSection(status, solo),
          if (_section == 3) _buildTrophiesSection(status, solo),
        ],
      ),
    );
  }

  Widget _buildStatusOverview(HunterStatusSnapshot status, SoloTokens solo) {
    final p = widget.repo.profile;
    final readiness = widget.repo.effectiveReadinessPct;
    final readinessColor = readiness >= 75
        ? SoloColors.emerald
        : (readiness >= 55 ? SoloColors.amber : SoloColors.crimson);

    return Column(
      children: [
        // Hero Hunter Card
        SystemWindowCard(
          highlighted: true,
          accentColor: status.rank.color,
          chamfer: 16,
          child: Column(
            children: [
              Row(
                children: [
                  HexRankCrest(
                    rankLetter: status.rank.letter,
                    color: status.rank.color,
                    size: 64,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status.rank.name,
                          style: SoloText.label(11, color: status.rank.color, letterSpacing: 1.5),
                        ),
                        Text(
                          p.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SoloText.display(23, height: 1.05),
                        ),
                        const SizedBox(height: 3),
                        GestureDetector(
                          onTap: () => _openTitlePicker(status.unlockedTitles),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Title: ${p.equippedTitle}',
                                style: SoloText.body(11.5, color: solo.accent, weight: FontWeight.w600),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.swap_horiz_rounded, size: 14, color: solo.accent),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('LEVEL ${status.level}', style: SoloText.mono(13, color: Colors.white)),
                  Text(
                    '${status.xpIntoLevel} / ${status.xpForNextLevel} XP',
                    style: SoloText.mono(11.5, color: solo.accent),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: status.levelProgress,
                  minHeight: 8,
                  color: status.rank.color,
                  backgroundColor: Colors.white12,
                ),
              ),
              if (status.nextRank != null) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Next Promotion: ${status.nextRank!.name} at Level ${status.nextRank!.minLevel}',
                    style: SoloText.body(11, color: SoloColors.textMuted),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  _MiniStat(label: 'STREAK', value: '${widget.repo.streakDays}d', color: SoloColors.amber),
                  const SizedBox(width: 8),
                  _MiniStat(label: 'QUESTS', value: '${widget.repo.totalWorkoutsCompleted}', color: solo.accent),
                  const SizedBox(width: 8),
                  _MiniStat(label: 'LIFETIME REPS', value: '${widget.repo.totalLifetimeReps}', color: solo.secondary),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5-Axis Tactical Radar Chart + Attribute Breakdown
        SystemWindowCard(
          chamfer: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('[ REAL-DATA ATTRIBUTES ]', style: SoloText.label(10, color: solo.accent)),
                      Text('Athletic Radar Profile', style: SoloText.display(19)),
                    ],
                  ),
                  Text('100% VERIFIED', style: SoloText.label(9.5, color: SoloColors.emerald)),
                ],
              ),
              const SizedBox(height: 6),
              Center(
                child: HunterRadarChart(
                  values: status.radarNormalized,
                  labels: const ['STR', 'VIT', 'AGI', 'END', 'FOC'],
                  size: 214,
                ),
              ),
              const SizedBox(height: 10),
              _AttributeRow(code: 'STR', name: 'Upper Strength', source: 'Push ${p.prs['pushup'] ?? 0} • Pull ${p.prs['pullup'] ?? 0}', value: status.str, color: solo.accent),
              _AttributeRow(code: 'VIT', name: 'Lower Vitality', source: 'Squat ${p.prs['squat'] ?? 0} • ${widget.repo.totalWorkoutsCompleted} sessions', value: status.vit, color: SoloColors.emerald),
              _AttributeRow(code: 'AGI', name: 'Conditioning & Agility', source: '${widget.repo.completedDungeonIds.length} Gates • ${widget.repo.streakDays}d streak', value: status.agi, color: solo.secondary),
              _AttributeRow(code: 'END', name: 'Core & Endurance', source: 'Plank ${p.prs['plank'] ?? 0}s • ${widget.repo.totalLifetimeReps} reps', value: status.end, color: SoloColors.amber),
              _AttributeRow(code: 'FOC', name: 'System Discipline', source: '${widget.repo.streakDays}d streak • ${widget.repo.workoutHistory.length} logs', value: status.foc, color: const Color(0xFF38BDF8)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Readiness & Private Biometric Tracker
        Row(
          children: [
            Expanded(
              child: SystemWindowCard(
                chamfer: 12,
                padding: const EdgeInsets.all(13),
                child: Column(
                  children: [
                    Text('READINESS', style: SoloText.label(10, color: SoloColors.textMuted)),
                    const SizedBox(height: 8),
                    ReadinessGauge(
                      progress: readiness / 100.0,
                      centerText: '$readiness%',
                      subText: 'INDEX',
                      color: readinessColor,
                      size: 82,
                      strokeWidth: 6.5,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.repo.todayReadiness?.statusLabel ?? 'AUTO-SCAN',
                      textAlign: TextAlign.center,
                      style: SoloText.label(9.5, color: readinessColor),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SystemWindowCard(
                chamfer: 12,
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PRIVATE WEIGHT', style: SoloText.label(10, color: SoloColors.textMuted)),
                    const SizedBox(height: 6),
                    Text(
                      '${p.weightKg.toStringAsFixed(1)} kg',
                      style: SoloText.mono(22, color: Colors.white),
                    ),
                    Text(
                      'BMI ${p.bmi.toStringAsFixed(1)} • ${p.heightCm} cm',
                      style: SoloText.body(11, color: SoloColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: TactileSystemButton(
                        label: '+ LOG WEIGHT',
                        compact: true,
                        filled: false,
                        onPressed: _openWeightLogDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSkillTreeSection(SoloTokens solo) {
    final (mastered, total) = SkillTreeEngine.masterySummary(widget.repo.profile);
    final nodes = SkillTreeEngine.evaluateBranch(_skillBranch, widget.repo.profile);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SystemWindowCard(
          chamfer: 14,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ CALISTHENICS SKILL TREE ]', style: SoloText.label(10, color: solo.accent)),
                    Text('Mastery Progression', style: SoloText.display(20)),
                    const SizedBox(height: 2),
                    Text(
                      'Tap any node to inspect form cues and launch its grounded 3D biomechanical clip.',
                      style: SoloText.body(11.5, color: SoloColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ReadinessGauge(
                progress: total == 0 ? 0 : mastered / total,
                centerText: '$mastered/$total',
                subText: 'MASTERED',
                color: SoloColors.emerald,
                size: 72,
                strokeWidth: 5.5,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 4 Branch Selectors
        Row(
          children: [
            ('push', 'PUSH'),
            ('pull', 'PULL'),
            ('legs', 'LEGS'),
            ('core', 'CORE'),
          ].map((pair) {
            final active = _skillBranch == pair.$1;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                  setState(() => _skillBranch = pair.$1);
                },
                child: AnimatedContainer(
                  duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 160),
                  margin: EdgeInsets.only(right: pair.$1 == 'core' ? 0 : 7),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? solo.accent.withValues(alpha: 0.22) : solo.panel,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: active ? solo.accent : solo.borderDim),
                  ),
                  child: Text(
                    pair.$2,
                    style: SoloText.label(11, color: active ? Colors.white : SoloColors.textMuted),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Interactive Vertical Skill Path
        ...List.generate(nodes.length, (idx) {
          final node = nodes[idx];
          final isLast = idx == nodes.length - 1;
          final color = switch (node.status) {
            SkillNodeStatus.mastered => SoloColors.emerald,
            SkillNodeStatus.inProgress => solo.accent,
            SkillNodeStatus.unlocked => solo.secondary,
            SkillNodeStatus.locked => SoloColors.textDim,
          };
          final badge = switch (node.status) {
            SkillNodeStatus.mastered => '★ MASTERED',
            SkillNodeStatus.inProgress => 'ACTIVE',
            SkillNodeStatus.unlocked => 'UNLOCKED',
            SkillNodeStatus.locked => 'LOCKED',
          };

          return Column(
            children: [
              GestureDetector(
                onTap: () {
                  if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                  _openSkillNodeSheet(node);
                },
                child: SystemWindowCard(
                  accentColor: color,
                  highlighted: node.status == SkillNodeStatus.mastered ||
                      node.status == SkillNodeStatus.inProgress,
                  chamfer: 12,
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: color),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'T${node.tier}',
                          style: SoloText.mono(14, color: color),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    node.name,
                                    style: SoloText.display(17, color: Colors.white),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: color.withValues(alpha: 0.7)),
                                  ),
                                  child: Text(badge, style: SoloText.label(9, color: color)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              node.requirementText,
                              style: SoloText.body(11, color: SoloColors.textMuted),
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(
                                value: node.progress,
                                minHeight: 4.5,
                                color: color,
                                backgroundColor: Colors.white10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.play_circle_outline_rounded, color: solo.accent, size: 22),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [color, color.withValues(alpha: 0.25)],
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildAnalyticsSection(HunterStatusSnapshot status, SoloTokens solo) {
    final history = widget.repo.workoutHistory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 12-Week Activity Consistency Heatmap
        SystemWindowCard(
          chamfer: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('[ 84-DAY CONSISTENCY ]', style: SoloText.label(10, color: solo.accent)),
                      Text('Activity Heatmap', style: SoloText.display(19)),
                    ],
                  ),
                  Text(
                    '${widget.repo.dailyRepsMap.length} ACTIVE DAYS',
                    style: SoloText.mono(10.5, color: solo.accent),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ActivityHeatmapGrid(dailyRepsMap: widget.repo.dailyRepsMap),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Less ', style: SoloText.body(10, color: SoloColors.textDim)),
                  ...[0.08, 0.28, 0.54, 0.78, 1.0].map(
                    (a) => Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: solo.accent.withValues(alpha: a),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                  Text(' More', style: SoloText.body(10, color: SoloColors.textDim)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 7-Day Volume Bar Chart
        SystemWindowCard(
          chamfer: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('[ 7-DAY REPS OUTPUT ]', style: SoloText.label(10, color: solo.accent)),
              Text('Weekly Volume Trend', style: SoloText.display(19)),
              const SizedBox(height: 10),
              VolumeBarChart(bars: widget.repo.last7DaysVolumeBars),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Workout History Log
        Text('RECENT COMBAT LOG (${history.length})', style: SoloText.label(11, color: solo.accent)),
        const SizedBox(height: 8),
        if (history.isEmpty)
          SystemWindowCard(
            chamfer: 12,
            child: Column(
              children: [
                Icon(Icons.history_rounded, size: 36, color: solo.accent),
                const SizedBox(height: 8),
                Text('No Sessions Logged Yet', style: SoloText.display(18)),
                const SizedBox(height: 4),
                Text(
                  'Complete a Daily Quest, log a Freestyle set, or conquer an Instant Dungeon Gate to populate your timeline.',
                  textAlign: TextAlign.center,
                  style: SoloText.body(12, color: SoloColors.textMuted),
                ),
                const SizedBox(height: 12),
                TactileSystemButton(
                  label: 'ENTER DUNGEON GATE',
                  compact: true,
                  onPressed: widget.onOpenDungeons,
                ),
              ],
            ),
          )
        else
          ...history.take(25).map((entry) {
            final dt = entry.timestamp;
            final dateStr = '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, "0")}:${dt.minute.toString().padLeft(2, "0")}';
            final badgeColor = switch (entry.mode) {
              'dungeon' => SoloColors.crimson,
              'pr' => SoloColors.violet,
              'freestyle' => SoloColors.amber,
              _ => solo.accent,
            };
            return SystemWindowCard(
              margin: const EdgeInsets.only(bottom: 9),
              chamfer: 10,
              accentColor: badgeColor,
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: badgeColor.withValues(alpha: 0.6)),
                              ),
                              child: Text(entry.modeBadge, style: SoloText.label(9, color: badgeColor)),
                            ),
                            const SizedBox(width: 8),
                            Text(dateStr, style: SoloText.mono(10, color: SoloColors.textDim)),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(entry.title, style: SoloText.display(16.5)),
                        if (entry.highlightNote != null)
                          Text(entry.highlightNote!, style: SoloText.body(11.5, color: SoloColors.textMuted)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('+${entry.xpEarned} XP', style: SoloText.mono(12.5, color: SoloColors.emerald)),
                      Text('${entry.totalReps} reps', style: SoloText.mono(11, color: SoloColors.textMuted)),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildTrophiesSection(HunterStatusSnapshot status, SoloTokens solo) {
    final unlockedCount = status.achievements.where((a) => a.unlocked).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SystemWindowCard(
          chamfer: 14,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ SYSTEM ACHIEVEMENTS ]', style: SoloText.label(10, color: solo.accent)),
                    Text('$unlockedCount / ${status.achievements.length} Unlocked', style: SoloText.display(22)),
                    const SizedBox(height: 2),
                    Text(
                      '${status.unlockedTitles.length} Hunter Titles unlocked • Tap to equip',
                      style: SoloText.body(11.5, color: SoloColors.textMuted),
                    ),
                  ],
                ),
              ),
              TactileSystemButton(
                label: 'TITLES',
                compact: true,
                filled: false,
                onPressed: () => _openTitlePicker(status.unlockedTitles),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...status.achievements.map((a) {
          final color = a.unlocked ? SoloColors.emerald : solo.accent;
          return SystemWindowCard(
            margin: const EdgeInsets.only(bottom: 9),
            chamfer: 10,
            accentColor: a.unlocked ? SoloColors.emerald : solo.borderDim,
            highlighted: a.unlocked,
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (a.unlocked ? SoloColors.emerald : Colors.white10).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: a.unlocked ? SoloColors.emerald : Colors.white12),
                  ),
                  child: Icon(a.icon, color: a.unlocked ? SoloColors.emerald : SoloColors.textDim, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(a.title, style: SoloText.display(16.5))),
                          Text(
                            a.unlocked ? '✓ CLEARED' : '${a.current}/${a.target}',
                            style: SoloText.mono(11, color: color),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(a.subtitle, style: SoloText.body(11.5, color: SoloColors.textMuted)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: a.progress,
                          minHeight: 4,
                          color: color,
                          backgroundColor: Colors.white10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({required this.label, required this.active, required this.onTap});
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
              letterSpacing: 0.9,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: solo.obsidian,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text(value, style: SoloText.mono(15, color: color)),
            const SizedBox(height: 2),
            Text(label, style: SoloText.label(8.5, color: SoloColors.textMuted, letterSpacing: 0.8)),
          ],
        ),
      ),
    );
  }
}

class _AttributeRow extends StatelessWidget {
  const _AttributeRow({
    required this.code,
    required this.name,
    required this.source,
    required this.value,
    required this.color,
  });

  final String code;
  final String name;
  final String source;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 38,
            padding: const EdgeInsets.symmetric(vertical: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.6)),
            ),
            child: Text(code, style: SoloText.mono(10.5, color: color)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: SoloText.body(12.5, weight: FontWeight.w600)),
                Text(source, style: SoloText.body(10.5, color: SoloColors.textDim)),
              ],
            ),
          ),
          Text('$value', style: SoloText.mono(16, color: Colors.white)),
        ],
      ),
    );
  }
}
