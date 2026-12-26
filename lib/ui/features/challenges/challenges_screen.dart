import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../data/services/solo_links.dart';
import '../../../domain/models/challenge.dart';
import '../../core/theme.dart';
import '../auth/auth_screen.dart';

/// Real Firebase Friends, DayMark-style Invite Links & Live Search, Monthly/Yearly Challenges & PR Alerts.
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
    final ctrl = TextEditingController(text: widget.repo.profile.username);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoloColors.panel,
        title: const Text('Set Your @username'),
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
            style: ElevatedButton.styleFrom(backgroundColor: SoloColors.cyan, foregroundColor: SoloColors.voidBg),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openFriendProfileSheet(FriendEntry friend) {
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
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: SoloColors.cyan.withValues(alpha: 0.18),
                  child: Text(
                    (friend.name.isNotEmpty ? friend.name[0] : '?').toUpperCase(),
                    style: const TextStyle(color: SoloColors.cyan, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(friend.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      Text(
                        '${friend.username.isNotEmpty ? "@${friend.username}  •  " : ""}${friend.friendCode}',
                        style: const TextStyle(color: SoloColors.cyan, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: SoloColors.violet.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: SoloColors.violet),
                  ),
                  child: Text(
                    '🔥 ${friend.streakDays}d streak',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFFE9D5FF)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('VERIFIED PERSONAL RECORDS', style: TextStyle(color: SoloColors.textMuted, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
            const SizedBox(height: 10),
            Row(
              children: [
                _PrPill(label: 'PUSH-UPS', value: '${friend.prs['pushup'] ?? 0}'),
                const SizedBox(width: 8),
                _PrPill(label: 'PULL-UPS', value: '${friend.prs['pullup'] ?? 0}'),
                const SizedBox(width: 8),
                _PrPill(label: 'SQUATS', value: '${friend.prs['squat'] ?? 0}'),
                const SizedBox(width: 8),
                _PrPill(label: 'PLANK', value: '${friend.prs['plank'] ?? 0}s'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openCreateChallenge();
                },
                icon: const Icon(Icons.emoji_events_rounded, size: 18),
                label: const Text('CHALLENGE THIS RIVAL', style: TextStyle(fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SoloColors.cyan,
                  side: const BorderSide(color: SoloColors.cyan),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateChallenge() {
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
                const Text('Generates an Invite Link & Code', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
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
                  child: ElevatedButton.icon(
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
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('LAUNCH & SHARE INVITE LINK'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SoloColors.cyan,
                      foregroundColor: SoloColors.voidBg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.0),
                    ),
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
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoloColors.panel,
        title: const Text('Join Challenge by Code or Link'),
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
            style: ElevatedButton.styleFrom(backgroundColor: SoloColors.cyan, foregroundColor: SoloColors.voidBg),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        color: SoloColors.cyan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Header (DayMark-clean + Solo Leveling flair)
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('FRIENDS & CLOUD RIVALS', style: TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      SizedBox(height: 2),
                      Text('Friends & Challenges', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openJoinChallengeDialog,
                  icon: const Icon(Icons.link_rounded, size: 15),
                  label: const Text('JOIN', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SoloColors.cyan,
                    side: const BorderSide(color: SoloColors.borderBright),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: _openCreateChallenge,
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
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.violet),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SIGN IN TO INVITE FRIENDS & COMPETE', style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                    const SizedBox(height: 4),
                    const Text(
                      'Sign in with Google or Email to unlock your personal Invite Link, @username search, Monthly/Yearly Challenges, and real PR alerts.',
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
                      style: ElevatedButton.styleFrom(backgroundColor: SoloColors.violet, foregroundColor: Colors.white),
                      child: const Text('SIGN IN / SIGN UP', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),

            // 1. DayMark-style Clean Personal Invite Card (Code + @username + Share Invite Link + Copy)
            if (myCode.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SoloColors.cyan.withValues(alpha: 0.42)),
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
                              const Text('Your Invite Code', style: TextStyle(color: SoloColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                myCode,
                                style: const TextStyle(
                                  color: SoloColors.cyan,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  fontFamily: 'monospace',
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: repo.isSignedIn ? _openEditUsernameDialog : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: SoloColors.obsidian,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: SoloColors.borderBright),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  myUsername.isNotEmpty ? '@$myUsername' : 'Set @username',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: SoloColors.textMain),
                                ),
                                if (repo.isSignedIn) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.edit_rounded, size: 12, color: SoloColors.cyan),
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
                        color: SoloColors.cyan.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        SoloLinks.friendInviteUrl(myCode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 11.5, fontFamily: 'monospace'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: repo.shareMyFriendInvite,
                            icon: const Icon(Icons.share_rounded, size: 17),
                            label: const Text('Share Invite', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SoloColors.cyan,
                              foregroundColor: SoloColors.voidBg,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: SoloLinks.friendInviteUrl(myCode)));
                            _showSnack('Invite link copied!');
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy Link', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SoloColors.textMain,
                            side: const BorderSide(color: SoloColors.borderDim),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // 2. DayMark-style Live Search & Add Friend Bar (@username, Code, or pasted Invite Link!)
            const Text('Add a Friend', style: TextStyle(color: SoloColors.textMuted, fontSize: 12.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) {
                      setState(() => _query = v);
                      repo.searchAthletes(v);
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter @username, code, or invite link',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20, color: SoloColors.textMuted),
                      filled: true,
                      fillColor: SoloColors.panel,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: SoloColors.borderDim),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 50,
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
                      backgroundColor: SoloColors.cyan,
                      foregroundColor: SoloColors.voidBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                    ),
                    child: const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ),
              ],
            ),

            // Live Search Matches (exact DayMark pattern!)
            if (_query.trim().length >= 2 && repo.searchResults.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Matches', style: TextStyle(color: SoloColors.cyan, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              ...repo.searchResults.map(
                (hit) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: SoloColors.panel,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: SoloColors.cyan.withValues(alpha: 0.16),
                        child: Text(
                          (hit.displayName.isNotEmpty ? hit.displayName[0] : '?').toUpperCase(),
                          style: const TextStyle(color: SoloColors.cyan, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(hit.displayName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            Text(
                              '${hit.username.isNotEmpty ? "@${hit.username} • " : ""}${hit.friendCode}',
                              style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          try {
                            await repo.addFriendByUid(hit.uid);
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          } catch (e) {
                            _showSnack(e.toString().replaceFirst('Exception: ', ''));
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SoloColors.cyan,
                          foregroundColor: SoloColors.voidBg,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        child: const Text('Add', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // 3. Incoming Friend Requests
            if (incomingReqs.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('Friend Requests (${incomingReqs.length})', style: const TextStyle(color: SoloColors.cyan, fontSize: 13.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...incomingReqs.map(
                (req) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: SoloColors.cyan.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SoloColors.cyan.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: SoloColors.cyan.withValues(alpha: 0.18),
                        child: Text((req.name.isNotEmpty ? req.name[0] : '?').toUpperCase(), style: const TextStyle(color: SoloColors.cyan, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                            Text(
                              req.username.isNotEmpty ? '@${req.username}' : 'Wants to train & compete',
                              style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => repo.respondFriend(req.requestId, accept: true),
                        style: IconButton.styleFrom(backgroundColor: SoloColors.cyan, foregroundColor: SoloColors.voidBg),
                        icon: const Icon(Icons.check_rounded, size: 19),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () => repo.respondFriend(req.requestId, accept: false),
                        style: IconButton.styleFrom(backgroundColor: SoloColors.crimson.withValues(alpha: 0.18), foregroundColor: SoloColors.crimson),
                        icon: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // 4. Your Friends List
            const SizedBox(height: 16),
            Text('Your Friends (${acceptedFriends.length})', style: const TextStyle(color: SoloColors.textMuted, fontSize: 13.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (acceptedFriends.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: const Text(
                  'No friends yet! Tap Share Invite above or search by @username / code to link training rivals and get real-time PR alerts.',
                  style: TextStyle(color: SoloColors.textMuted, fontSize: 12.5),
                ),
              )
            else
              ...acceptedFriends.map(
                (f) => InkWell(
                  onTap: () => _openFriendProfileSheet(f),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: SoloColors.panel,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SoloColors.borderDim),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: SoloColors.cyan.withValues(alpha: 0.16),
                          child: Text(
                            (f.name.isNotEmpty ? f.name[0] : '?').toUpperCase(),
                            style: const TextStyle(color: SoloColors.cyan, fontWeight: FontWeight.w900, fontSize: 17),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text(
                                '${f.username.isNotEmpty ? "@${f.username} • " : ""}Push ${f.prs['pushup'] ?? 0} • Pull ${f.prs['pullup'] ?? 0} • Squat ${f.prs['squat'] ?? 0} • 🔥${f.streakDays}d',
                                style: const TextStyle(color: SoloColors.textMuted, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: SoloColors.textDim),
                      ],
                    ),
                  ),
                ),
              ),

            // Sent Requests
            if (outgoingReqs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Sent Requests (${outgoingReqs.length})', style: const TextStyle(color: SoloColors.textDim, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ...outgoingReqs.map(
                (req) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: SoloColors.panel,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: SoloColors.borderDim),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${req.name}  •  Pending${req.username.isNotEmpty ? " (@${req.username})" : ""}',
                          style: const TextStyle(fontSize: 12.5, color: SoloColors.textMuted),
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

            // 5. Active Monthly / Yearly Challenges
            const SizedBox(height: 18),
            const Text('ACTIVE MONTHLY & YEARLY CHALLENGES', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            if (repo.challenges.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 36, color: SoloColors.cyan),
                    SizedBox(height: 8),
                    Text('No Active Challenges Yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    SizedBox(height: 4),
                    Text(
                      'Tap + NEW to launch a Weekly, Monthly, or Yearly Push-Up/Squat/Pull-Up battle with a shareable invite link — or tap JOIN to enter a friend\'s link/code.',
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
                            IconButton(
                              tooltip: 'Share Challenge Invite Link',
                              onPressed: () => repo.shareChallengeInvite(ch),
                              style: IconButton.styleFrom(
                                backgroundColor: SoloColors.cyan.withValues(alpha: 0.16),
                                foregroundColor: SoloColors.cyan,
                              ),
                              icon: const Icon(Icons.share_rounded, size: 18),
                            ),
                        ],
                      ),
                      if (ch.inviteCode.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: SoloLinks.challengeInviteUrl(ch.inviteCode)));
                            _showSnack('Challenge invite link copied (${ch.inviteCode})!');
                          },
                          child: Text(
                            '🔗 ${SoloLinks.challengeInviteUrl(ch.inviteCode)}  (tap to copy)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF93C5FD), fontSize: 11, fontFamily: 'monospace'),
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

            // 6. Live PR & Overtake Alerts
            const SizedBox(height: 12),
            const Text('LIVE PR & OVERTAKE ALERTS', style: TextStyle(color: Color(0xFFD8B4FE), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            if (repo.prAlerts.isEmpty)
              const Text(
                'No PR alerts yet — complete a Monthly or AI Breakthrough PR Trial (or invite friends) to see live breakthrough notifications here.',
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

class _PrPill extends StatelessWidget {
  const _PrPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: SoloColors.obsidian,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SoloColors.borderDim),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(color: SoloColors.cyan, fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: SoloColors.textMuted, fontSize: 9, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
