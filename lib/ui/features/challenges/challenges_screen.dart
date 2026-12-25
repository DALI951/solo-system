import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/challenge.dart';
import '../../core/theme.dart';
import '../auth/auth_screen.dart';

/// Zero fake preset data — 100% real Firebase Friends, Monthly/Yearly Challenges & PR Alerts!
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key, required this.repo});

  final SoloRepository repo;

  void _openCreateChallenge(BuildContext context) {
    final titleCtrl = TextEditingController(text: '30-Day Push-Up Clash');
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
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('CREATE REAL CHALLENGE', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
                const SizedBox(height: 4),
                const Text('Generates an Invite Code for Friends', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Challenge Name')),
                const SizedBox(height: 12),
                const Text('EXERCISE', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  children: [('pushup', 'Push-Ups'), ('pullup', 'Pull-Ups'), ('squat', 'Squats'), ('plank', 'Plank (s)')].map((pair) {
                    final sel = exKey == pair.$1;
                    return ChoiceChip(
                      label: Text(pair.$2),
                      selected: sel,
                      selectedColor: SoloColors.cyan,
                      labelStyle: TextStyle(color: sel ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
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
                      labelStyle: TextStyle(color: sel ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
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
                      labelStyle: TextStyle(color: sel ? Colors.white : SoloColors.textMain, fontWeight: FontWeight.w700),
                      onSelected: (_) => setModal(() => mode = pair.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final ch = await repo.createChallenge(
                        title: titleCtrl.text.trim().isEmpty ? '$exLabel Challenge' : titleCtrl.text.trim(),
                        exerciseKey: exKey,
                        exerciseLabel: exLabel,
                        duration: duration,
                        scoringMode: mode,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        Clipboard.setData(ClipboardData(text: ch.inviteCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Invite code ${ch.inviteCode} copied! Send it to friends to join.')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SoloColors.cyan,
                      foregroundColor: SoloColors.voidBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0),
                    ),
                    child: const Text('LAUNCH & COPY INVITE CODE'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCodeDialog(BuildContext context, {required bool isFriendCode}) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoloColors.panel,
        title: Text(isFriendCode ? 'Add Friend by Code' : 'Join Challenge by Code'),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: isFriendCode ? 'Friend Code (e.g. SL-A7K9M2)' : 'Challenge Code (e.g. CH-8F4Q2P)',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                if (isFriendCode) {
                  await repo.addFriendByCode(ctrl.text);
                } else {
                  await repo.joinChallengeByCode(ctrl.text);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                  );
                }
              }
            },
            child: Text(isFriendCode ? 'Send Request' : 'Join'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final incomingReqs = repo.friends.where((f) => f.status == 'incoming').toList();
    final acceptedFriends = repo.friends.where((f) => f.status == 'accepted').toList();
    final myCode = repo.profile.friendCode;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: repo.refreshFriends,
        color: SoloColors.cyan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('REAL-TIME CLOUD RIVALS', style: TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      SizedBox(height: 2),
                      Text('Challenges & Friends', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _openCodeDialog(context, isFriendCode: false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SoloColors.violet,
                    side: const BorderSide(color: SoloColors.violet),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('JOIN', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: () => _openCreateChallenge(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SoloColors.cyan,
                    foregroundColor: SoloColors.voidBg,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('+ NEW', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5)),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Sign-In Banner if running offline
            if (!repo.isSignedIn)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SoloColors.violetDeep.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SoloColors.violet),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SIGN IN TO COMPETE WITH FRIENDS', style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                    const SizedBox(height: 4),
                    const Text(
                      'Create a free account to share your Friend Code, join live Monthly/Yearly Challenges, and receive real PR alerts when friends break records.',
                      style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => AuthScreen(repo: repo, allowSkipOffline: false),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SoloColors.violet,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('SIGN UP / SIGN IN', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),

            // Active Real Challenges
            if (repo.challenges.isEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 38, color: SoloColors.cyan),
                    SizedBox(height: 8),
                    Text('No Active Challenges Yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    SizedBox(height: 4),
                    Text(
                      'Tap + NEW to launch a Weekly, Monthly, or Yearly Push-Up/Squat/Pull-Up war and share the invite code — or tap JOIN to enter a friend\'s code.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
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
                    border: Border.all(color: isViolet ? SoloColors.violet.withValues(alpha: 0.45) : SoloColors.borderDim),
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
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(ch.title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                          if (ch.inviteCode.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: ch.inviteCode));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Copied Challenge Code: ${ch.inviteCode}')),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: SoloColors.cyan.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: SoloColors.borderBright),
                                ),
                                child: Text(
                                  '${ch.inviteCode} ⧉',
                                  style: const TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...sorted.asMap().entries.map((entry) {
                        final rank = entry.key + 1;
                        final p = entry.value;
                        final frac = (p.score / topScore).clamp(0.06, 1.0);
                        final displayScore = ch.scoringMode == ChallengeScoringMode.mostImproved ? '+${p.score}%' : '${p.score}';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: p.isMe ? SoloColors.cyan.withValues(alpha: 0.10) : SoloColors.obsidian.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: p.isMe ? SoloColors.borderBright : Colors.white10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 26,
                                child: Text('#$rank', style: TextStyle(color: rank == 1 ? SoloColors.cyan : SoloColors.textMuted, fontWeight: FontWeight.w800)),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(p.isMe ? '${p.name} (You)' : p.name, style: TextStyle(fontWeight: p.isMe ? FontWeight.w800 : FontWeight.w600, fontSize: 13)),
                                        Text(
                                          '$displayScore  (${p.deltaLabel})',
                                          style: TextStyle(color: p.isMe ? SoloColors.cyan : SoloColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w700),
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

            // Friends & Friend Code Section
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('FRIENDS & PR RIVALS', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                TextButton.icon(
                  onPressed: () => _openCodeDialog(context, isFriendCode: true),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: const Text('ADD BY CODE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            if (myCode.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('YOUR FRIEND CODE', style: TextStyle(color: SoloColors.textMuted, fontSize: 9.5, fontWeight: FontWeight.w700)),
                        Text(myCode, style: const TextStyle(color: SoloColors.cyan, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: myCode));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Friend Code $myCode copied!')));
                      },
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('COPY'),
                    ),
                  ],
                ),
              ),

            // Incoming Friend Requests
            ...incomingReqs.map(
              (req) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: SoloColors.cyan.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: SoloColors.borderBright),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${req.name} wants to be friends', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                    TextButton(
                      onPressed: () => repo.respondFriend(req.requestId, accept: false),
                      child: const Text('Decline', style: TextStyle(color: SoloColors.crimson)),
                    ),
                    ElevatedButton(
                      onPressed: () => repo.respondFriend(req.requestId, accept: true),
                      style: ElevatedButton.styleFrom(backgroundColor: SoloColors.cyan, foregroundColor: SoloColors.voidBg),
                      child: const Text('Accept'),
                    ),
                  ],
                ),
              ),
            ),

            if (acceptedFriends.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'No friends added yet. Share your Friend Code above or tap ADD BY CODE to link real friends and receive live PR alerts!',
                  style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
                ),
              )
            else
              ...acceptedFriends.map(
                (f) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: SoloColors.panel,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            const SizedBox(height: 2),
                            Text(
                              'PRs: Push ${f.prs['pushup'] ?? 0} • Pull ${f.prs['pullup'] ?? 0} • Squat ${f.prs['squat'] ?? 0} • ${f.streakDays}d streak',
                              style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Text(f.friendCode, style: const TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12),
            const Text('LIVE PR & OVERTAKE ALERTS', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            if (repo.prAlerts.isEmpty)
              const Text(
                'No PR alerts yet — complete a Monthly or AI Breakthrough PR Trial (or add friends) to see live breakthrough notifications here.',
                style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
              )
            else
              ...repo.prAlerts.take(10).map(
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
                            Text('${a.who}: ${a.message}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(a.timeLabel, style: const TextStyle(color: SoloColors.textDim, fontSize: 10.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
