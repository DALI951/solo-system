import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../domain/models/athlete_profile.dart';
import '../../domain/models/challenge.dart';
import '../../domain/models/workout_plan.dart';
import '../services/ai_coach_service.dart';
import '../services/app_updater_service.dart';
import '../services/firebase_sync_service.dart';
import '../services/program_engine.dart';
import '../services/solo_links.dart';
import '../services/storage_service.dart';

class SoloRepository extends ChangeNotifier {
  SoloRepository({
    required this.storage,
    required this.updater,
    required this.firebase,
  });

  final StorageService storage;
  final AppUpdaterService updater;
  final FirebaseSyncService firebase;

  AthleteProfile profile = const AthleteProfile();
  late DailyQuest currentQuest = ProgramEngine.generateDailyQuest(
    profile,
    dayNumber: 1,
    splitIndex: 0,
  );
  Map<String, int> recoveryMap = ProgramEngine.defaultRecoveryMap();
  PrTrialState prTrial = PrTrialState(
    lastPrDateIso: DateTime.now().toIso8601String(),
  );
  int streakDays = 0;
  int totalWorkoutsCompleted = 0;

  // Real data only — ZERO preset dummy friends or fake challenges!
  List<FriendChallenge> challenges = [];
  List<FriendEntry> friends = [];
  List<PrAlertItem> prAlerts = [];
  List<AthleteSearchHit> searchResults = [];

  static const MethodChannel _deepLinkChannel = MethodChannel('com.dali.solosystem/deeplinks');
  String? _pendingDeepLinkType; // 'friend' | 'challenge'
  String? _pendingDeepLinkCode;
  int? requestedTabIndex;

  bool isInitialized = false;
  bool choseOfflineGuest = false;
  bool isBusyAction = false;
  String? activeToastTitle;
  String? activeToastBody;
  bool activeToastViolet = true;

  StreamSubscription<List<FriendChallenge>>? _chSub;
  StreamSubscription<List<PrAlertItem>>? _alertSub;
  final Set<String> _notifiedAlertIds = {};

  bool get isSignedIn => firebase.currentUser != null;
  bool get needsAuthGate => !isSignedIn && !choseOfflineGuest && !profile.onboardingComplete;

  Future<void> init() async {
    final saved = await storage.loadState();
    if (saved != null) {
      _hydrateFromMap(saved);
    }

    final user = firebase.currentUser;
    if (user != null) {
      await _bindSignedInUser(user.uid, user.email, user.displayName);
    }

    isInitialized = true;
    notifyListeners();
    _initDeepLinks();
    updater.init().then((_) => updater.checkForUpdates(silent: true));
  }

  void _initDeepLinks() {
    try {
      _deepLinkChannel.setMethodCallHandler((call) async {
        if (call.method == 'onDeepLink' && call.arguments is Map) {
          final map = Map<String, dynamic>.from(call.arguments as Map);
          await _handleIncomingDeepLink(
            type: map['type']?.toString() ?? '',
            code: map['code']?.toString() ?? '',
          );
        }
      });
      _deepLinkChannel.invokeMethod<dynamic>('getInitialLink').then((raw) {
        if (raw is Map) {
          final map = Map<String, dynamic>.from(raw);
          _handleIncomingDeepLink(
            type: map['type']?.toString() ?? '',
            code: map['code']?.toString() ?? '',
          );
        }
      }).catchError((_) {});
    } catch (_) {}
  }

  Future<void> _handleIncomingDeepLink({required String type, required String code}) async {
    final cleanCode = SoloLinks.extractCode(code);
    if (cleanCode.isEmpty) return;
    if (!isSignedIn) {
      _pendingDeepLinkType = type;
      _pendingDeepLinkCode = cleanCode;
      showBanner('INVITE LINK READY', 'Sign in to automatically connect with $cleanCode!', violet: false);
      return;
    }
    requestedTabIndex = 2; // Jump to Rivals/Friends tab
    notifyListeners();
    try {
      if (type == 'challenge') {
        await joinChallengeByCode(cleanCode);
      } else {
        await addFriendByCode(cleanCode);
      }
    } catch (e) {
      showBanner('INVITE NOTICE', e.toString().replaceFirst('Exception: ', ''), violet: true);
    }
  }

  Future<void> _processPendingDeepLinkIfAny() async {
    final t = _pendingDeepLinkType;
    final c = _pendingDeepLinkCode;
    if (t == null || c == null || !isSignedIn) return;
    _pendingDeepLinkType = null;
    _pendingDeepLinkCode = null;
    await _handleIncomingDeepLink(type: t, code: c);
  }

  void consumeRequestedTab() {
    requestedTabIndex = null;
  }

  Future<void> shareNativeText({required String title, required String text}) async {
    try {
      await _deepLinkChannel.invokeMethod('shareText', {'title': title, 'text': text});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      showBanner('INVITE COPIED', 'Share link copied to clipboard!', violet: false);
    }
  }

  Future<void> shareMyFriendInvite() async {
    final code = profile.friendCode;
    if (code.isEmpty) return;
    unawaited(SoloLinks.publishFriendCard(
      code: code,
      displayName: profile.displayName,
      username: profile.username,
    ));
    await shareNativeText(
      title: 'Share Solo System Invite',
      text: SoloLinks.buildFriendShareMessage(friendCode: code, username: profile.username),
    );
  }

  Future<void> shareChallengeInvite(FriendChallenge ch) async {
    if (ch.inviteCode.isEmpty) return;
    unawaited(SoloLinks.publishChallengeCard(
      code: ch.inviteCode,
      title: ch.title,
      creatorName: profile.displayName,
      exerciseLabel: ch.exerciseLabel,
      durationLabel: ch.durationLabel,
      scoringLabel: ch.scoringLabel,
      memberCount: ch.participants.length,
    ));
    await shareNativeText(
      title: 'Share Solo System Challenge',
      text: SoloLinks.buildChallengeShareMessage(
        title: ch.title,
        inviteCode: ch.inviteCode,
        exerciseLabel: ch.exerciseLabel,
        durationLabel: ch.durationLabel,
      ),
    );
  }

  Future<void> _bindSignedInUser(String uid, String? email, String? displayName) async {
    final code = FirebaseSyncService.generateFriendCode(uid);
    try {
      final cloud = await firebase.pullUserState(uid);
      if (cloud != null && cloud['profile'] is Map<String, dynamic>) {
        _hydrateFromMap(cloud);
      }
    } catch (_) {}

    final handle = profile.username.length >= 3
        ? profile.username
        : FirebaseSyncService.deriveDefaultUsername(
            (displayName != null && displayName.trim().isNotEmpty && profile.displayName == 'Athlete')
                ? displayName.trim()
                : profile.displayName,
            email ?? profile.signedInEmail,
            uid,
          );

    profile = profile.copyWith(
      uid: uid,
      friendCode: profile.friendCode.isNotEmpty ? profile.friendCode : code,
      username: handle,
      signedInEmail: email ?? profile.signedInEmail,
      displayName: (displayName != null && displayName.trim().isNotEmpty && profile.displayName == 'Athlete')
          ? displayName.trim()
          : profile.displayName,
    );

    _chSub?.cancel();
    _chSub = firebase.watchMyChallenges(uid).listen((list) {
      challenges = list;
      notifyListeners();
    }, onError: (_) {});

    _alertSub?.cancel();
    _alertSub = firebase.watchPrAlerts(uid).listen((list) {
      for (final a in list) {
        if (a.id.isNotEmpty && _notifiedAlertIds.add(a.id) && _notifiedAlertIds.length > 1) {
          if (a.who != profile.displayName) {
            showBanner('⚡ RIVAL ALERT', '${a.who}: ${a.message}', violet: true);
            updater.postSystemNotification(title: '⚡ ${a.who} PR Alert', body: a.message);
          }
        }
      }
      prAlerts = list;
      notifyListeners();
    }, onError: (_) {});

    await refreshFriends();
    await _persist();
    unawaited(SoloLinks.publishFriendCard(
      code: profile.friendCode,
      displayName: profile.displayName,
      username: profile.username,
    ));
    notifyListeners();
    await _processPendingDeepLinkIfAny();
  }

  Future<void> signInWithGoogle() async {
    final user = await firebase.signInWithGoogle();
    choseOfflineGuest = false;
    await _bindSignedInUser(user.uid, user.email, user.displayName);
    await _syncCloudSafe();
    final welcomeName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : profile.displayName;
    showBanner('GOOGLE SIGNED IN', 'Welcome $welcomeName! Friend Code: ${profile.friendCode}', violet: false);
  }

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await firebase.signUp(displayName: name, email: email, password: password);
    profile = profile.copyWith(
      uid: user.uid,
      friendCode: FirebaseSyncService.generateFriendCode(user.uid),
      displayName: name.trim(),
      signedInEmail: email.trim(),
    );
    choseOfflineGuest = false;
    await _bindSignedInUser(user.uid, user.email, name.trim());
    await _syncCloudSafe();
    showBanner('ACCOUNT CREATED', 'Welcome $name! Friend Code: ${profile.friendCode}', violet: false);
  }

  Future<void> signInWithEmail({required String email, required String password}) async {
    final user = await firebase.signIn(email: email, password: password);
    choseOfflineGuest = false;
    await _bindSignedInUser(user.uid, user.email, user.displayName);
    showBanner('SIGNED IN', 'Synced your profile, challenges & friends.', violet: false);
  }

  void continueOfflineGuest() {
    choseOfflineGuest = true;
    if (profile.friendCode.isEmpty) {
      profile = profile.copyWith(
        friendCode: FirebaseSyncService.generateFriendCode('LOCAL${DateTime.now().millisecondsSinceEpoch}'),
      );
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    await _chSub?.cancel();
    await _alertSub?.cancel();
    await firebase.signOut();
    profile = profile.copyWith(clearUid: true, clearEmail: true);
    friends = [];
    choseOfflineGuest = true;
    await _persist();
    showBanner('SIGNED OUT', 'Local training data remains safely backed up.', violet: false);
    notifyListeners();
  }

  Future<void> refreshFriends() async {
    final uid = firebase.currentUser?.uid;
    if (uid == null) return;
    try {
      friends = await firebase.fetchFriendsAndRequests(uid);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updateUsername(String rawHandle) async {
    final clean = AthleteProfile.sanitizeUsername(rawHandle);
    if (clean.length < 3) {
      throw Exception('Username must be at least 3 characters (letters, numbers, underscore).');
    }
    profile = profile.copyWith(username: clean);
    await _persist();
    unawaited(SoloLinks.publishFriendCard(
      code: profile.friendCode,
      displayName: profile.displayName,
      username: profile.username,
    ));
    showBanner('USERNAME UPDATED', 'Friends can now find you as @$clean!', violet: false);
    notifyListeners();
  }

  Future<void> searchAthletes(String query) async {
    final uid = firebase.currentUser?.uid;
    final clean = query.trim();
    if (uid == null || clean.length < 2) {
      if (searchResults.isNotEmpty) {
        searchResults = [];
        notifyListeners();
      }
      return;
    }
    try {
      searchResults = await firebase.searchAthletes(myUid: uid, query: clean);
      notifyListeners();
    } catch (_) {}
  }

  Future<String> addFriendByUid(String targetUid) async {
    final uid = firebase.currentUser?.uid;
    if (uid == null) throw Exception('Sign in first to add friends.');
    final name = await firebase.sendFriendRequestByUid(
      myUid: uid,
      myName: profile.displayName,
      targetUid: targetUid,
    );
    searchResults = [];
    await refreshFriends();
    showBanner('FRIEND REQUEST SENT', 'Sent invite to $name!', violet: false);
    return name;
  }

  Future<String> addFriendByCode(String code) async {
    final uid = firebase.currentUser?.uid;
    if (uid == null) throw Exception('Sign in first (Settings → Account) to add friends.');
    final extracted = SoloLinks.extractCode(code);
    final name = await firebase.sendFriendRequestByCode(
      myUid: uid,
      myName: profile.displayName,
      targetCode: extracted,
    );
    searchResults = [];
    await refreshFriends();
    showBanner('REQUEST SENT', 'Friend request sent to $name!', violet: false);
    return name;
  }

  Future<void> respondFriend(String requestId, {required bool accept}) async {
    await firebase.respondFriendRequest(requestId, accept: accept);
    await refreshFriends();
    showBanner(
      accept ? 'FRIEND ADDED' : 'REQUEST DECLINED',
      accept ? 'You can now compete & get PR alerts!' : 'Removed request.',
      violet: false,
    );
  }

  void _hydrateFromMap(Map<String, dynamic> map) {
    final schemaVer = (map['schemaVersion'] as num?)?.toInt() ?? 1;
    if (map['profile'] is Map<String, dynamic>) {
      profile = AthleteProfile.fromJson(map['profile'] as Map<String, dynamic>);
    }

    // Merge saved recovery values cleanly onto the full 20-muscle default map
    final mergedRec = ProgramEngine.defaultRecoveryMap();
    if (map['recoveryMap'] is Map<String, dynamic>) {
      for (final e in (map['recoveryMap'] as Map<String, dynamic>).entries) {
        final v = (e.value as num?)?.toInt();
        if (v != null) {
          if (e.key == 'abs') {
            mergedRec['upper_abs'] = v;
            mergedRec['lower_abs'] = v;
          } else {
            mergedRec[e.key] = v;
          }
        }
      }
    }
    recoveryMap = mergedRec;

    if (map['currentQuest'] is Map<String, dynamic> && schemaVer >= 3) {
      currentQuest = DailyQuest.fromJson(map['currentQuest'] as Map<String, dynamic>);
    } else if (map['currentQuest'] is Map<String, dynamic>) {
      // Auto-upgrade legacy v1.0/v1.1 quest to accurate per-exercise demoKeys & 20-muscle keys!
      final oldQ = DailyQuest.fromJson(map['currentQuest'] as Map<String, dynamic>);
      currentQuest = ProgramEngine.generateDailyQuest(
        profile,
        dayNumber: oldQ.dayNumber,
        splitIndex: oldQ.splitIndex,
      );
    } else {
      currentQuest = ProgramEngine.generateDailyQuest(profile, dayNumber: 1, splitIndex: 0);
    }

    if (map['prTrial'] is Map<String, dynamic>) {
      prTrial = PrTrialState.fromJson(map['prTrial'] as Map<String, dynamic>);
    }
    streakDays = (map['streakDays'] as num?)?.toInt() ?? 0;
    totalWorkoutsCompleted = (map['totalWorkoutsCompleted'] as num?)?.toInt() ?? 0;
    challenges = (map['challenges'] as List<dynamic>? ?? [])
        .map((e) => FriendChallenge.fromJson(e as Map<String, dynamic>, currentUid: profile.uid))
        .toList();
    prAlerts = (map['prAlerts'] as List<dynamic>? ?? [])
        .map((e) => PrAlertItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _toPersistMap() => {
        'schemaVersion': 3,
        'exportedAt': DateTime.now().toIso8601String(),
        'profile': profile.toJson(),
        'currentQuest': currentQuest.toJson(),
        'recoveryMap': recoveryMap,
        'prTrial': prTrial.toJson(),
        'streakDays': streakDays,
        'totalWorkoutsCompleted': totalWorkoutsCompleted,
        'challenges': challenges.map((c) => c.toJson()).toList(),
        'prAlerts': prAlerts.map((a) => a.toJson()).toList(),
      };

  Future<void> _persist() async {
    await storage.saveState(_toPersistMap());
    await _syncCloudSafe();
  }

  Future<void> _syncCloudSafe() async {
    final uid = firebase.currentUser?.uid;
    if (uid == null) return;
    try {
      await firebase.pushUserState(
        uid: uid,
        fullStateMap: _toPersistMap(),
        profile: profile,
        streakDays: streakDays,
      );
    } catch (_) {}
  }

  void showBanner(String title, String body, {bool violet = true}) {
    activeToastTitle = title;
    activeToastBody = body;
    activeToastViolet = violet;
    notifyListeners();
    Future.delayed(const Duration(seconds: 4), () {
      if (activeToastTitle == title) {
        activeToastTitle = null;
        activeToastBody = null;
        notifyListeners();
      }
    });
  }

  Future<void> completeOnboarding(AthleteProfile newProfile) async {
    if (isBusyAction) return;
    isBusyAction = true;
    notifyListeners();
    try {
      profile = newProfile.copyWith(
        onboardingComplete: true,
        baselineMaxes: Map<String, int>.from(newProfile.prs),
      );
      currentQuest = ProgramEngine.generateDailyQuest(profile, dayNumber: 1, splitIndex: 0);
      await _persist();
      showBanner('PROGRAM CALIBRATED', 'Your personalized ${profile.primaryGoal} split is live!', violet: false);
    } finally {
      isBusyAction = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile(AthleteProfile updated, {bool rebuildQuest = false}) async {
    profile = updated;
    if (rebuildQuest) {
      currentQuest = ProgramEngine.generateDailyQuest(
        profile,
        dayNumber: currentQuest.dayNumber,
        splitIndex: currentQuest.splitIndex,
      );
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setAvatarAppearance(String mode) async {
    profile = profile.copyWith(avatarAppearance: mode);
    await _persist();
    notifyListeners();
  }

  Future<void> logSet({
    required int exerciseIndex,
    required int repsDone,
    required EffortRating effort,
    bool isPrTrialAttempt = false,
  }) async {
    if (isBusyAction || exerciseIndex < 0 || exerciseIndex >= currentQuest.exercises.length) return;
    isBusyAction = true;
    notifyListeners();

    try {
      final ex = currentQuest.exercises[exerciseIndex];
      final updatedEx = ex.copyWith(
        completedSets: (ex.completedSets + 1).clamp(0, ex.sets),
        totalLoggedReps: ex.totalLoggedReps + repsDone,
        easySetsCount: effort == EffortRating.tooEasy ? ex.easySetsCount + 1 : 0,
      );

      final list = [...currentQuest.exercises];
      list[exerciseIndex] = updatedEx;
      currentQuest = currentQuest.copyWith(exercises: list);

      final curRec = recoveryMap[ex.muscleKey] ?? 90;
      recoveryMap[ex.muscleKey] = (curRec - 14).clamp(25, 100);
      if (ex.muscleKey == 'chest') {
        recoveryMap['upper_chest'] = ((recoveryMap['upper_chest'] ?? 95) - 10).clamp(25, 100);
        recoveryMap['serratus'] = ((recoveryMap['serratus'] ?? 95) - 8).clamp(30, 100);
      } else if (ex.muscleKey == 'lats') {
        recoveryMap['mid_back'] = ((recoveryMap['mid_back'] ?? 80) - 10).clamp(25, 100);
        recoveryMap['rear_delts'] = ((recoveryMap['rear_delts'] ?? 85) - 8).clamp(30, 100);
      }
      await _creditChallengesVolume(ex.prKey, repsDone);

      final oldPr = profile.prs[ex.prKey] ?? 0;
      if (isPrTrialAttempt && repsDone > oldPr) {
        final newPrs = Map<String, int>.from(profile.prs)..[ex.prKey] = repsDone;
        profile = profile.copyWith(prs: newPrs);
        prTrial = PrTrialState(
          lastPrDateIso: DateTime.now().toIso8601String(),
          consecutiveEasyLogs: 0,
          earlyTrialUnlocked: false,
        );
        await _creditChallengesPr(ex.prKey, repsDone);
        final delta = repsDone - oldPr;
        final msg = 'New ${ex.name} PR: $repsDone ${ex.unit} (+$delta)!';

        final uid = firebase.currentUser?.uid;
        if (uid != null) {
          final friendUids = friends.where((f) => f.status == 'accepted').map((f) => f.uid).toList();
          try {
            await firebase.broadcastPrAlert(
              myUid: uid,
              myName: profile.displayName,
              friendUids: friendUids,
              message: msg,
              isPr: true,
            );
          } catch (_) {}
        } else {
          prAlerts = [
            PrAlertItem(
              id: 'local_${DateTime.now().millisecondsSinceEpoch}',
              who: profile.displayName,
              message: msg,
              timeLabel: 'Just now',
              isPr: true,
            ),
            ...prAlerts,
          ];
        }
        showBanner('NEW PERSONAL RECORD!', msg, violet: true);
        await updater.postSystemNotification(title: '⚡ PR Breakthrough Logged!', body: msg);
      } else {
        if (effort == EffortRating.tooEasy) {
          final nextEasy = prTrial.consecutiveEasyLogs + 1;
          final unlock = nextEasy >= 3;
          prTrial = prTrial.copyWith(
            consecutiveEasyLogs: nextEasy,
            earlyTrialUnlocked: prTrial.earlyTrialUnlocked || unlock,
          );
          if (unlock) {
            const msg = '3 consecutive "Too Easy" sets detected — Early PR Trial unlocked!';
            showBanner('AI BREAKTHROUGH DETECTED', msg, violet: true);
            await updater.postSystemNotification(title: '🔓 AI PR Trial Unlocked', body: msg);
          }
        } else {
          prTrial = prTrial.copyWith(consecutiveEasyLogs: 0);
        }
      }

      if (currentQuest.isCleared) {
        streakDays += 1;
        totalWorkoutsCompleted += 1;
        showBanner('DAILY QUEST CLEARED', 'Streak: $streakDays days • Recovery updated.', violet: false);
      }

      await _persist();
    } finally {
      isBusyAction = false;
      notifyListeners();
    }
  }

  Future<void> advanceToNextDayQuest() async {
    recoveryMap = recoveryMap.map((k, v) => MapEntry(k, (v + 30).clamp(35, 100)));
    currentQuest = ProgramEngine.generateDailyQuest(
      profile,
      dayNumber: currentQuest.dayNumber + 1,
      splitIndex: currentQuest.splitIndex + 1,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> applyAiAdaptation(String constraintKey) async {
    if (isBusyAction) return;
    isBusyAction = true;
    notifyListeners();
    try {
      currentQuest = await AiCoachService.applyLiveAdaptation(
        currentQuest: currentQuest,
        constraintKey: constraintKey,
        profile: profile,
      );
      await _persist();
      showBanner('AI SYSTEM ADAPTED', currentQuest.aiAdaptationNote ?? 'Workout updated.', violet: false);
    } finally {
      isBusyAction = false;
      notifyListeners();
    }
  }

  Future<FriendChallenge> createChallenge({
    required String title,
    required String exerciseKey,
    required String exerciseLabel,
    required ChallengeDuration duration,
    required ChallengeScoringMode scoringMode,
  }) async {
    final myUid = firebase.currentUser?.uid ?? 'local_me';
    final ch = await firebase.createCloudChallenge(
      myUid: myUid,
      profile: profile,
      title: title,
      exerciseKey: exerciseKey,
      exerciseLabel: exerciseLabel,
      duration: duration,
      scoringMode: scoringMode,
    );
    if (firebase.currentUser == null) {
      challenges = [ch, ...challenges];
    }
    await _persist();
    unawaited(SoloLinks.publishChallengeCard(
      code: ch.inviteCode,
      title: ch.title,
      creatorName: profile.displayName,
      exerciseLabel: ch.exerciseLabel,
      durationLabel: ch.durationLabel,
      scoringLabel: ch.scoringLabel,
      memberCount: ch.participants.length,
    ));
    showBanner('CHALLENGE CREATED', 'Share invite link or code ${ch.inviteCode}!', violet: false);
    notifyListeners();
    return ch;
  }

  Future<String> joinChallengeByCode(String code) async {
    final uid = firebase.currentUser?.uid;
    if (uid == null) throw Exception('Sign in first (Settings → Account) to join cloud challenges.');
    final extracted = SoloLinks.extractCode(code);
    final title = await firebase.joinChallengeByCode(
      myUid: uid,
      profile: profile,
      inviteCode: extracted,
    );
    showBanner('JOINED CHALLENGE', 'You joined "$title"!', violet: false);
    return title;
  }

  Future<void> _creditChallengesVolume(String exerciseKey, int reps) async {
    final myUid = firebase.currentUser?.uid ?? 'local_me';
    final updated = <FriendChallenge>[];
    for (final c in challenges) {
      if (c.exerciseKey != exerciseKey || c.scoringMode != ChallengeScoringMode.totalVolume) {
        updated.add(c);
        continue;
      }
      ChallengeParticipant? updatedMe;
      final ps = c.participants.map((p) {
        if (!p.isMe) return p;
        updatedMe = p.copyWith(score: p.score + reps, deltaLabel: '+$reps logged');
        return updatedMe!;
      }).toList();
      updated.add(c.copyWith(participants: ps));
      if (updatedMe != null && firebase.currentUser != null) {
        try {
          await firebase.syncMyChallengeScore(challengeId: c.id, myUid: myUid, me: updatedMe!);
        } catch (_) {}
      }
    }
    challenges = updated;
  }

  Future<void> _creditChallengesPr(String exerciseKey, int newPr) async {
    final myUid = firebase.currentUser?.uid ?? 'local_me';
    final updated = <FriendChallenge>[];
    for (final c in challenges) {
      if (c.exerciseKey != exerciseKey) {
        updated.add(c);
        continue;
      }
      ChallengeParticipant? updatedMe;
      final ps = c.participants.map((p) {
        if (!p.isMe) return p;
        if (c.scoringMode == ChallengeScoringMode.peakPr && newPr > p.score) {
          updatedMe = p.copyWith(score: newPr, deltaLabel: '$newPr max PR');
          return updatedMe!;
        }
        if (c.scoringMode == ChallengeScoringMode.mostImproved && p.baseline > 0) {
          final pct = (((newPr - p.baseline) / p.baseline) * 100).round().clamp(0, 999);
          updatedMe = p.copyWith(score: pct, deltaLabel: '+$pct% growth');
          return updatedMe!;
        }
        return p;
      }).toList();
      updated.add(c.copyWith(participants: ps));
      if (updatedMe != null && firebase.currentUser != null) {
        try {
          await firebase.syncMyChallengeScore(challengeId: c.id, myUid: myUid, me: updatedMe!);
        } catch (_) {}
      }
    }
    challenges = updated;
  }

  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert(_toPersistMap());

  Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      if (decoded['profile'] is! Map<String, dynamic>) return false;
      _hydrateFromMap(decoded);
      await _persist();
      showBanner('BACKUP RESTORED', 'Profile, PRs & Challenges restored cleanly.', violet: false);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _chSub?.cancel();
    _alertSub?.cancel();
    super.dispose();
  }
}
