import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/solo_links.dart';
import '../../../domain/models/challenge.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';
import '../auth/auth_screen.dart';

/// Real Firebase Friends, DayMark-style Invite Links & Live Search,
/// Rival Head-to-Head PR Comparison, Monthly/Yearly Challenges & PR Alerts.
class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key, required this.repo});

  final SoloRepository repo;

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openEditUsernameDialog() {
    final solo = context.solo;
    final ctrl = TextEditingController(text: widget.repo.profile.username);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: solo.panel,
        title: Text('Set Your @username', style: SoloText.display(20)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            prefixText: '@',
            labelText: 'Username (letters, numbers, _)',
            hintText: 'e.g. shadow_monarch',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                await widget.repo.updateUsername(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                _showSnack(e.toString().replaceFirst('Exception: ', ''));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: solo.accent, foregroundColor: SoloColors.voidBg),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openFriendProfileSheet(FriendEntry friend) {
    final solo = context.solo;
    final myPrs = widget.repo.profile.prs;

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
                CircleAvatar(
                  radius: 24,
                  backgroundColor: solo.accent.withValues(alpha: 0.18),
                  child: Text(
                    (friend.name.isNotEmpty ? friend.name[0] : '?').toUpperCase(),
                    style: SoloText.display(22, color: solo.accent),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(friend.name, style: SoloText.display(21)),
                      Text(
                        '${friend.username.isNotEmpty ? "@${friend.username}  •  " : ""}${friend.friendCode}',
                        style: SoloText.mono(11.5, color: solo.accent),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: solo.secondary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: solo.secondary),
                  ),
                  child: Text(
                    '🔥 ${friend.streakDays}d',
                    style: SoloText.mono(11.5, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('[ HEAD-TO-HEAD PR COMPARISON ]', style: SoloText.label(10.5, color: solo.accent)),
            const SizedBox(height: 8),
            _H2HRow(label: 'PUSH-UPS', mine: myPrs['pushup'] ?? 0, rival: friend.prs['pushup'] ?? 0, unit: ''),
            _H2HRow(label: 'PULL-UPS', mine: myPrs['pullup'] ?? 0, rival: friend.prs['pullup'] ?? 0, unit: ''),
            _H2HRow(label: 'SQUATS', mine: myPrs['squat'] ?? 0, rival: friend.prs['squat'] ?? 0, unit: ''),
            _H2HRow(label: 'PLANK HOLD', mine: myPrs['plank'] ?? 0, rival: friend.prs['plank'] ?? 0, unit: 's'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TactileSystemButton(
                label: 'CHALLENGE THIS RIVAL',
                icon: Icons.emoji_events_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  _openCreateChallenge();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateChallenge() {
    final solo = context.solo;
    final titleCtrl = TextEditingController(text: '30-Day Push-Up Clash');
    String exKey = 'pushup';
    String exLabel = 'Push-Ups';
    ChallengeDuration duration = ChallengeDuration.monthly;
    ChallengeScoringMode mode = ChallengeScoringMode.totalVolume;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: solo.panel,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: solo.borderBright),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('[ CREATE CLOUD CHALLENGE ]', style: SoloText.label(10.5, color: solo.accent)),
                const SizedBox(height: 2),
                Text('Generates Shareable Link & Code', style: SoloText.display(21)),
                const SizedBox(height: 14),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Challenge Name')),
                const SizedBox(height: 12),
                Text('EXERCISE', style: SoloText.label(10, color: SoloColors.textMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  children: [('pushup', 'Push-Ups'), ('pullup', 'Pull-Ups'), ('squat', 'Squats'), ('plank', 'Plank (s)')].map((pair) {
                    final sel = exKey == pair.$1;
                    return ChoiceChip(
                      label: Text(pair.$2),
                      selected: sel,
                      selectedColor: solo.accent,
                      labelStyle: SoloText.body(12, color: sel ? SoloColors.voidBg : SoloColors.textMain, weight: FontWeight.w700),
                      onSelected: (_) => setModal(() {
                        exKey = pair.$1;
                        exLabel = pair.$2;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text('TIMEFRAME', style: SoloText.label(10, color: SoloColors.textMuted)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  children: ChallengeDuration.values.map((d) {
                    final sel = duration == d;
                    return ChoiceChip(
                      label: Text(d.name.toUpperCase()),
                      selected: sel,
                      selectedColor: solo.accent,
                      labelStyle: SoloText.body(12, color: sel ? SoloColors.voidBg : SoloColors.textMain, weight: FontWeight.w700),
                      onSelected: (_) => setModal(() => duration = d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text('FAIR SCORING RULE', style: SoloText.label(10, color: SoloColors.textMuted)),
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
                      selectedColor: solo.secondary,
                      labelStyle: SoloText.body(12, color: sel ? Colors.white : SoloColors.textMain, weight: FontWeight.w700),
                      onSelected: (_) => setModal(() => mode = pair.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: TactileSystemButton(
                    label: 'LAUNCH & SHARE INVITE LINK',
                    icon: Icons.share_rounded,
                    onPressed: () async {
                      final ch = await widget.repo.createChallenge(
                        title: titleCtrl.text.trim().isEmpty ? '$exLabel Challenge' : titleCtrl.text.trim(),
                        exerciseKey: exKey,
                        exerciseLabel: exLabel,
                        duration: duration,
                        scoringMode: mode,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      await widget.repo.shareChallengeInvite(ch);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openJoinChallengeDialog() {
    final solo = context.solo;
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: solo.panel,
        title: Text('Join Challenge by Code or Link', style: SoloText.display(20)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Code (CH-...) or https://modali.powerpme.com/solo-system/c/...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                await widget.repo.joinChallengeByCode(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                _showSnack(e.toString().replaceFirst('Exception: ', ''));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: solo.accent, foregroundColor: SoloColors.voidBg),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final repo = widget.repo;
    final incomingReqs = repo.friends.where((f) => f.status == 'incoming').toList();
    final acceptedFriends = repo.friends.where((f) => f.status == 'accepted').toList();
    final outgoingReqs = repo.friends.where((f) => f.status == 'outgoing').toList();
    final myCode = repo.profile.friendCode;
    final myUsername = repo.profile.username;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: repo.refreshFriends,
        color: solo.accent,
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
                      Text('[ GUILD & CLOUD RIVALS ]', style: SoloText.label(10.5, color: solo.accent)),
                      Text('Friends & Challenges', style: SoloText.display(24, height: 1.05)),
                    ],
                  ),
                ),
                TactileSystemButton(
                  label: 'JOIN',
                  compact: true,
                  filled: false,
                  icon: Icons.link_rounded,
                  onPressed: _openJoinChallengeDialog,
                ),
                const SizedBox(width: 7),
                TactileSystemButton(
                  label: '+ NEW',
                  compact: true,
                  onPressed: _openCreateChallenge,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Sign-In Banner if offline
            if (!repo.isSignedIn)
              SystemWindowCard(
                margin: const EdgeInsets.only(bottom: 14),
                accentColor: solo.secondary,
                highlighted: true,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ SIGN IN TO LINK RIVALS ]', style: SoloText.label(10.5, color: solo.secondary)),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in with Google or Email to unlock your personal Invite Link, @username search, Head-to-Head PR duels, and Cloud Challenges.',
                      style: SoloText.body(12, color: SoloColors.textMuted),
                    ),
                    const SizedBox(height: 11),
                    TactileSystemButton(
                      label: 'SIGN IN / SIGN UP',
                      compact: true,
                      accentColor: solo.secondary,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => AuthScreen(repo: repo, allowSkipOffline: false),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

            // Personal Hunter Invite Card
            if (myCode.isNotEmpty)
              SystemWindowCard(
                margin: const EdgeInsets.only(bottom: 14),
                highlighted: true,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('YOUR HUNTER INVITE CODE', style: SoloText.label(10, color: SoloColors.textMuted)),
                              const SizedBox(height: 2),
                              Text(
                                myCode,
                                style: SoloText.mono(21, color: solo.accent, letterSpacing: 2.0),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: repo.isSignedIn ? _openEditUsernameDialog : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: solo.obsidian,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: solo.borderBright),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  myUsername.isNotEmpty ? '@$myUsername' : 'Set @username',
                                  style: SoloText.mono(11.5, color: Colors.white),
                                ),
                                if (repo.isSignedIn) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.edit_rounded, size: 12, color: solo.accent),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: solo.accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        SoloLinks.friendInviteUrl(myCode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SoloText.mono(11, color: const Color(0xFF93C5FD)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TactileSystemButton(
                            label: 'SHARE INVITE',
                            compact: true,
                            icon: Icons.share_rounded,
                            onPressed: repo.shareMyFriendInvite,
                          ),
                        ),
                        const SizedBox(width: 9),
                        TactileSystemButton(
                          label: 'COPY LINK',
                          compact: true,
                          filled: false,
                          icon: Icons.copy_rounded,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: SoloLinks.friendInviteUrl(myCode)));
                            _showSnack('Invite link copied!');
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Live Search & Add Friend Bar
            Text('ADD A RIVAL', style: SoloText.label(11, color: SoloColors.textMuted)),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) {
                      setState(() => _query = v);
                      repo.searchAthletes(v);
                    },
                    decoration: const InputDecoration(
                      hintText: 'Enter @username, code, or invite link',
                      prefixIcon: Icon(Icons.search_rounded, size: 20, color: SoloColors.textMuted),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 49,
                  child: ElevatedButton(
                    onPressed: () async {
                      final clean = _searchCtrl.text.trim();
                      if (clean.isEmpty) return;
                      try {
                        await repo.addFriendByCode(clean);
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      } catch (e) {
                        _showSnack(e.toString().replaceFirst('Exception: ', ''));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: solo.accent,
                      foregroundColor: SoloColors.voidBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                    ),
                    child: const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ),
              ],
            ),

            // Live Search Matches
            if (_query.trim().length >= 2 && repo.searchResults.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('MATCHES', style: SoloText.label(11, color: solo.accent)),
              const SizedBox(height: 6),
              ...repo.searchResults.map(
                (hit) => SystemWindowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  chamfer: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: solo.accent.withValues(alpha: 0.16),
                        child: Text(
                          (hit.displayName.isNotEmpty ? hit.displayName[0] : '?').toUpperCase(),
                          style: SoloText.display(17, color: solo.accent),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(hit.displayName, style: SoloText.display(16.5)),
                            Text(
                              '${hit.username.isNotEmpty ? "@${hit.username} • " : ""}${hit.friendCode}',
                              style: SoloText.mono(11, color: SoloColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      TactileSystemButton(
                        label: 'ADD',
                        compact: true,
                        onPressed: () async {
                          try {
                            await repo.addFriendByUid(hit.uid);
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          } catch (e) {
                            _showSnack(e.toString().replaceFirst('Exception: ', ''));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Incoming Friend Requests
            if (incomingReqs.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('INCOMING REQUESTS (${incomingReqs.length})', style: SoloText.label(11, color: solo.accent)),
              const SizedBox(height: 8),
              ...incomingReqs.map(
                (req) => SystemWindowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  highlighted: true,
                  chamfer: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: solo.accent.withValues(alpha: 0.18),
                        child: Text(
                          (req.name.isNotEmpty ? req.name[0] : '?').toUpperCase(),
                          style: SoloText.display(18, color: solo.accent),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.name, style: SoloText.display(17)),
                            Text(
                              req.username.isNotEmpty ? '@${req.username}' : 'Wants to train & compete',
                              style: SoloText.body(11.5, color: SoloColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => repo.respondFriend(req.requestId, accept: true),
                        style: IconButton.styleFrom(backgroundColor: solo.accent, foregroundColor: SoloColors.voidBg),
                        icon: const Icon(Icons.check_rounded, size: 19),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () => repo.respondFriend(req.requestId, accept: false),
                        style: IconButton.styleFrom(
                          backgroundColor: SoloColors.crimson.withValues(alpha: 0.18),
                          foregroundColor: SoloColors.crimson,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Friends List (Tap any rival for Head-to-Head PR Comparison!)
            const SizedBox(height: 16),
            Text('YOUR RIVALS (${acceptedFriends.length})', style: SoloText.label(11, color: SoloColors.textMuted)),
            const SizedBox(height: 8),
            if (acceptedFriends.isEmpty)
              SystemWindowCard(
                chamfer: 12,
                child: Text(
                  'No friends yet! Tap Share Invite above or search by @username / code to link training rivals, compare PRs head-to-head, and get real-time alerts.',
                  style: SoloText.body(12.5, color: SoloColors.textMuted),
                ),
              )
            else
              ...acceptedFriends.map(
                (f) => GestureDetector(
                  onTap: () => _openFriendProfileSheet(f),
                  child: SystemWindowCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    chamfer: 10,
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: solo.accent.withValues(alpha: 0.16),
                          child: Text(
                            (f.name.isNotEmpty ? f.name[0] : '?').toUpperCase(),
                            style: SoloText.display(18, color: solo.accent),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.name, style: SoloText.display(17.5)),
                              Text(
                                '${f.username.isNotEmpty ? "@${f.username} • " : ""}Push ${f.prs['pushup'] ?? 0} • Pull ${f.prs['pullup'] ?? 0} • Squat ${f.prs['squat'] ?? 0} • 🔥${f.streakDays}d',
                                style: SoloText.mono(10.5, color: SoloColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: solo.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: solo.borderDim),
                          ),
                          child: Text('VS', style: SoloText.label(9.5, color: solo.accent)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (outgoingReqs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('SENT REQUESTS (${outgoingReqs.length})', style: SoloText.label(10.5, color: SoloColors.textDim)),
              const SizedBox(height: 6),
              ...outgoingReqs.map(
                (req) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: solo.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: solo.borderDim),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${req.name}  •  Pending${req.username.isNotEmpty ? " (@${req.username})" : ""}',
                          style: SoloText.body(12.5, color: SoloColors.textMuted),
                        ),
                      ),
                      IconButton(
                        onPressed: () => repo.respondFriend(req.requestId, accept: false),
                        icon: const Icon(Icons.close_rounded, size: 18, color: SoloColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Active Challenges
            const SizedBox(height: 18),
            Text('[ ACTIVE CHALLENGES ]', style: SoloText.label(11, color: solo.accent)),
            const SizedBox(height: 8),
            if (repo.challenges.isEmpty)
              SystemWindowCard(
                chamfer: 14,
                child: Column(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 38, color: solo.accent),
                    const SizedBox(height: 8),
                    Text('No Active Challenges Yet', style: SoloText.display(18)),
                    const SizedBox(height: 4),
                    Text(
                      'Tap + NEW to launch a Weekly, Monthly, or Yearly Push-Up/Squat/Pull-Up battle with a shareable invite link — or tap JOIN to enter a friend\'s code.',
                      textAlign: TextAlign.center,
                      style: SoloText.body(12, color: SoloColors.textMuted),
                    ),
                  ],
                ),
              )
            else
              ...repo.challenges.map((ch) {
                final sorted = ch.sortedParticipants;
                final topScore = sorted.isEmpty ? 1 : (sorted.first.score <= 0 ? 1 : sorted.first.score);
                final isSecondary = ch.scoringMode == ChallengeScoringMode.mostImproved;
                final cardAccent = isSecondary ? solo.secondary : solo.accent;
                return SystemWindowCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  accentColor: cardAccent,
                  chamfer: 14,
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
                                  style: SoloText.label(10, color: cardAccent),
                                ),
                                const SizedBox(height: 2),
                                Text(ch.title, style: SoloText.display(19)),
                              ],
                            ),
                          ),
                          if (ch.inviteCode.isNotEmpty)
                            IconButton(
                              tooltip: 'Share Challenge Invite Link',
                              onPressed: () => repo.shareChallengeInvite(ch),
                              style: IconButton.styleFrom(
                                backgroundColor: cardAccent.withValues(alpha: 0.16),
                                foregroundColor: cardAccent,
                              ),
                              icon: const Icon(Icons.share_rounded, size: 18),
                            ),
                        ],
                      ),
                      if (ch.inviteCode.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: SoloLinks.challengeInviteUrl(ch.inviteCode)));
                            _showSnack('Challenge invite link copied (${ch.inviteCode})!');
                          },
                          child: Text(
                            '🔗 ${SoloLinks.challengeInviteUrl(ch.inviteCode)} (tap to copy)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SoloText.mono(10.5, color: const Color(0xFF93C5FD)),
                          ),
                        ),
                      ],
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
                            color: p.isMe ? solo.accent.withValues(alpha: 0.11) : solo.obsidian.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: p.isMe ? solo.borderBright : Colors.white10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '#$rank',
                                  style: SoloText.mono(12.5, color: rank == 1 ? solo.accent : SoloColors.textMuted),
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
                                          style: SoloText.body(13, weight: p.isMe ? FontWeight.w700 : FontWeight.w500),
                                        ),
                                        Text(
                                          '$displayScore (${p.deltaLabel})',
                                          style: SoloText.mono(11, color: p.isMe ? solo.accent : SoloColors.textMuted),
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
                                        color: p.isMe ? solo.secondary : solo.accent,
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

            // Live PR Alerts
            const SizedBox(height: 14),
            Text('[ LIVE PR & OVERTAKE ALERTS ]', style: SoloText.label(11, color: solo.secondary)),
            const SizedBox(height: 8),
            if (repo.prAlerts.isEmpty)
              Text(
                'No PR alerts yet — complete a Monthly or AI Breakthrough PR Trial (or invite friends) to see live breakthrough notifications here.',
                style: SoloText.body(12, color: SoloColors.textMuted),
              )
            else
              ...repo.prAlerts.take(10).map(
                (a) => SystemWindowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  accentColor: solo.secondary,
                  chamfer: 9,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Text(a.isPr ? '⚡' : '🔥', style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${a.who}: ${a.message}', style: SoloText.body(12.5, weight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(a.timeLabel, style: SoloText.mono(10, color: SoloColors.textDim)),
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

class _H2HRow extends StatelessWidget {
  const _H2HRow({
    required this.label,
    required this.mine,
    required this.rival,
    required this.unit,
  });

  final String label;
  final int mine;
  final int rival;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final win = mine > rival;
    final tie = mine == rival;
    final statusCol = win ? SoloColors.emerald : (tie ? SoloColors.amber : SoloColors.crimson);
    final statusLbl = win ? 'LEAD' : (tie ? 'TIED' : 'CHASE');

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: solo.obsidian,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: solo.borderDim),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text('YOU $mine$unit', style: SoloText.mono(12, color: solo.accent)),
          ),
          Expanded(
            child: Column(
              children: [
                Text(label, style: SoloText.label(9.5, color: SoloColors.textMuted)),
                Text(statusLbl, style: SoloText.label(9, color: statusCol)),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '$rival$unit',
              textAlign: TextAlign.right,
              style: SoloText.mono(12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
