import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/challenge.dart';
import '../../core/theme.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key, required this.repo});

  final SoloRepository repo;

  void _openCreateChallenge(BuildContext context) {
    final titleCtrl = TextEditingController(text: '30-Day Push-Up Clash');
    final rivalCtrl = TextEditingController(text: 'Karim');
    String exKey = 'pushup';
    String exLabel = 'Push-Ups';
    ChallengeDuration duration = ChallengeDuration.monthly;
    ChallengeScoringMode mode = ChallengeScoringMode.totalVolume;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SoloColors.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: SoloColors.borderBright),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NEW FRIEND CHALLENGE',
                  style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3),
                ),
                const SizedBox(height: 4),
                const Text('1v1 or Squad Competition', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Challenge Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rivalCtrl,
                  decoration: const InputDecoration(labelText: 'Friend / Rival Name'),
                ),
                const SizedBox(height: 12),
                const Text('EXERCISE', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  children: [
                    ('pushup', 'Push-Ups'),
                    ('pullup', 'Pull-Ups'),
                    ('squat', 'Squats'),
                    ('plank', 'Plank (s)'),
                  ].map((pair) {
                    final sel = exKey == pair.$1;
                    return ChoiceChip(
                      label: Text(pair.$2),
                      selected: sel,
                      selectedColor: SoloColors.cyan,
                      labelStyle: TextStyle(
                        color: sel ? SoloColors.voidBg : SoloColors.textMain,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModal(() {
                        exKey = pair.$1;
                        exLabel = pair.$2;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('TIMEFRAME', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  children: ChallengeDuration.values.map((d) {
                    final sel = duration == d;
                    return ChoiceChip(
                      label: Text(d.name.toUpperCase()),
                      selected: sel,
                      selectedColor: SoloColors.cyan,
                      labelStyle: TextStyle(
                        color: sel ? SoloColors.voidBg : SoloColors.textMain,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModal(() => duration = d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('FAIR SCORING RULE', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    (ChallengeScoringMode.totalVolume, 'Total Volume'),
                    (ChallengeScoringMode.peakPr, 'Peak Single-Set PR'),
                    (ChallengeScoringMode.mostImproved, 'Most Improved (%)'),
                  ].map((pair) {
                    final sel = mode == pair.$1;
                    return ChoiceChip(
                      label: Text(pair.$2),
                      selected: sel,
                      selectedColor: SoloColors.violet,
                      labelStyle: TextStyle(
                        color: sel ? Colors.white : SoloColors.textMain,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setModal(() => mode = pair.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      repo.createChallenge(
                        title: titleCtrl.text.trim().isEmpty ? '$exLabel Challenge' : titleCtrl.text.trim(),
                        exerciseKey: exKey,
                        exerciseLabel: exLabel,
                        duration: duration,
                        scoringMode: mode,
                        rivalName: rivalCtrl.text.trim(),
                      );
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SoloColors.cyan,
                      foregroundColor: SoloColors.voidBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0),
                    ),
                    child: const Text('LAUNCH CHALLENGE'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MINIMAL SOCIAL • ZERO FEED BLOAT',
                      style: TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                    ),
                    SizedBox(height: 2),
                    Text('Rivals & Challenges', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openCreateChallenge(context),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('NEW'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SoloColors.cyan,
                  side: const BorderSide(color: SoloColors.borderBright),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Active Challenges
          ...repo.challenges.map((ch) {
            final sorted = ch.sortedParticipants;
            final topScore = sorted.isEmpty ? 1 : (sorted.first.score <= 0 ? 1 : sorted.first.score);
            final isViolet = ch.scoringMode == ChallengeScoringMode.mostImproved;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SoloColors.panel,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isViolet
                      ? SoloColors.violet.withValues(alpha: 0.45)
                      : SoloColors.borderDim,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${ch.durationLabel} • ${ch.daysLeft}D LEFT • ${ch.scoringLabel.toUpperCase()}',
                              style: TextStyle(
                                color: isViolet ? const Color(0xFFD8B4FE) : SoloColors.cyan,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(ch.title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ch.exerciseLabel,
                          style: const TextStyle(fontSize: 11, color: SoloColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...sorted.asMap().entries.map((entry) {
                    final rank = entry.key + 1;
                    final p = entry.value;
                    final frac = (p.score / topScore).clamp(0.06, 1.0);
                    final displayScore = ch.scoringMode == ChallengeScoringMode.mostImproved
                        ? '+${p.score}%'
                        : '${p.score}';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.isMe
                            ? SoloColors.cyan.withValues(alpha: 0.10)
                            : SoloColors.obsidian.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: p.isMe ? SoloColors.borderBright : Colors.white10,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 26,
                            child: Text(
                              '#$rank',
                              style: TextStyle(
                                color: rank == 1 ? SoloColors.cyan : SoloColors.textMuted,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      p.isMe ? '${p.name} (You)' : p.name,
                                      style: TextStyle(
                                        fontWeight: p.isMe ? FontWeight.w800 : FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '$displayScore  (${p.deltaLabel})',
                                      style: TextStyle(
                                        color: p.isMe ? SoloColors.cyan : SoloColors.textMuted,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: frac,
                                    minHeight: 4.5,
                                    backgroundColor: Colors.white10,
                                    color: p.isMe ? SoloColors.violet : SoloColors.cyan,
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
              ),
            );
          }),

          const SizedBox(height: 8),
          const Text(
            'RECENT PR & OVERTAKE ALERTS',
            style: TextStyle(
              color: Color(0xFFD8B4FE),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          ...repo.prAlerts.take(6).map(
                (a) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SoloColors.violetDeep.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: SoloColors.violet.withValues(alpha: 0.32)),
                  ),
                  child: Row(
                    children: [
                      Text(a.isPr ? '⚡' : '🔥', style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${a.who}: ${a.message}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              a.timeLabel,
                              style: const TextStyle(color: SoloColors.textDim, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 6),
          const Text(
            '🔒 Privacy: Your weight, height, injuries, and 4-side scan photos are never visible to friends.',
            style: TextStyle(color: SoloColors.textDim, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
