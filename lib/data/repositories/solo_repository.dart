import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../domain/models/athlete_profile.dart';
import '../../domain/models/challenge.dart';
import '../../domain/models/workout_plan.dart';
import '../services/ai_coach_service.dart';
import '../services/app_updater_service.dart';
import '../services/program_engine.dart';
import '../services/storage_service.dart';

class SoloRepository extends ChangeNotifier {
  SoloRepository({
    required this.storage,
    required this.updater,
  });

  final StorageService storage;
  final AppUpdaterService updater;

  AthleteProfile profile = const AthleteProfile();
  late DailyQuest currentQuest = ProgramEngine.generateDailyQuest(
    profile,
    dayNumber: 1,
    splitIndex: 0,
  );
  Map<String, int> recoveryMap = ProgramEngine.defaultRecoveryMap();
  PrTrialState prTrial = PrTrialState(
    lastPrDateIso: DateTime.now().subtract(const Duration(days: 25)).toIso8601String(),
  );
  int streakDays = 1;
  int totalWorkoutsCompleted = 0;

  List<FriendChallenge> challenges = [];
  List<PrAlertItem> prAlerts = [];

  bool isInitialized = false;
  bool isBusyAction = false;
  String? activeToastTitle;
  String? activeToastBody;
  bool activeToastViolet = true;

  Future<void> init() async {
    final saved = await storage.loadState();
    if (saved != null) {
      _hydrateFromMap(saved);
    } else {
      _seedDefaultChallenges();
    }
    isInitialized = true;
    notifyListeners();
    // Kick off silent background update check
    updater.init().then((_) => updater.checkForUpdates(silent: true));
  }

  void _seedDefaultChallenges() {
    challenges = [
      FriendChallenge(
        id: 'ch_push_year',
        title: '2026–2027 Push-Up War',
        exerciseKey: 'pushup',
        exerciseLabel: 'Push-Ups',
        duration: ChallengeDuration.yearly,
        scoringMode: ChallengeScoringMode.totalVolume,
        daysLeft: 298,
        participants: const [
          ChallengeParticipant(name: 'Karim', isMe: false, baseline: 25, score: 2982, deltaLabel: '+84 today'),
          ChallengeParticipant(name: 'You', isMe: true, baseline: 20, score: 2840, deltaLabel: '+64 today'),
          ChallengeParticipant(name: 'Youssef', isMe: false, baseline: 18, score: 2510, deltaLabel: '+48 today'),
        ],
      ),
      FriendChallenge(
        id: 'ch_squat_month',
        title: 'Monthly Squat Growth',
        exerciseKey: 'squat',
        exerciseLabel: 'Bodyweight Squats',
        duration: ChallengeDuration.monthly,
        scoringMode: ChallengeScoringMode.mostImproved,
        daysLeft: 12,
        participants: const [
          ChallengeParticipant(name: 'You', isMe: true, baseline: 40, score: 38, deltaLabel: '+38% growth'),
          ChallengeParticipant(name: 'Sara', isMe: false, baseline: 35, score: 34, deltaLabel: '+34% growth'),
          ChallengeParticipant(name: 'Karim', isMe: false, baseline: 70, score: 21, deltaLabel: '+21% growth'),
        ],
      ),
      FriendChallenge(
        id: 'ch_pull_duel',
        title: 'Pull-Up Peak Duel (1v1)',
        exerciseKey: 'pullup',
        exerciseLabel: 'Pull-Ups',
        duration: ChallengeDuration.monthly,
        scoringMode: ChallengeScoringMode.peakPr,
        daysLeft: 18,
        participants: const [
          ChallengeParticipant(name: 'You', isMe: true, baseline: 6, score: 12, deltaLabel: '12 max PR'),
          ChallengeParticipant(name: 'Omar', isMe: false, baseline: 8, score: 11, deltaLabel: '11 max PR'),
        ],
      ),
    ];
    prAlerts = const [
      PrAlertItem(who: 'Karim', message: 'Broke his Push-Up PR: 46 reps (+5)', timeLabel: '14m ago', isPr: true),
      PrAlertItem(who: 'Sara', message: 'Broke her Plank PR: 125s (+20s)', timeLabel: '3h ago', isPr: true),
      PrAlertItem(who: 'Karim', message: 'Overtook #1 in 2026–2027 Push-Up War', timeLabel: 'Yesterday', isPr: false),
    ];
  }

  void _hydrateFromMap(Map<String, dynamic> map) {
    profile = AthleteProfile.fromJson(map['profile'] as Map<String, dynamic>);
    if (map['currentQuest'] is Map<String, dynamic>) {
      currentQuest = DailyQuest.fromJson(map['currentQuest'] as Map<String, dynamic>);
    } else {
      currentQuest = ProgramEngine.generateDailyQuest(profile, dayNumber: 1, splitIndex: 0);
    }
    if (map['recoveryMap'] is Map<String, dynamic>) {
      recoveryMap = (map['recoveryMap'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    if (map['prTrial'] is Map<String, dynamic>) {
      prTrial = PrTrialState.fromJson(map['prTrial'] as Map<String, dynamic>);
    }
    streakDays = (map['streakDays'] as num?)?.toInt() ?? 1;
    totalWorkoutsCompleted = (map['totalWorkoutsCompleted'] as num?)?.toInt() ?? 0;
    challenges = (map['challenges'] as List<dynamic>? ?? [])
        .map((e) => FriendChallenge.fromJson(e as Map<String, dynamic>))
        .toList();
    if (challenges.isEmpty) _seedDefaultChallenges();
    prAlerts = (map['prAlerts'] as List<dynamic>? ?? [])
        .map((e) => PrAlertItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _toPersistMap() => {
        'schemaVersion': 1,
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
      showBanner('PROGRAM CALIBRATED', 'Your 3D mesh & personalized ${profile.primaryGoal} plan are live!', violet: false);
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

      // Update muscle fatigue & matching volume challenges
      final curRec = recoveryMap[ex.muscleKey] ?? 90;
      recoveryMap[ex.muscleKey] = (curRec - 14).clamp(25, 100);
      _creditChallengesVolume(ex.prKey, repsDone);

      // Check PR breakthrough (during PR Trial OR beating max organically)
      final oldPr = profile.prs[ex.prKey] ?? 0;
      if (isPrTrialAttempt && repsDone > oldPr) {
        final newPrs = Map<String, int>.from(profile.prs)..[ex.prKey] = repsDone;
        profile = profile.copyWith(prs: newPrs);
        prTrial = PrTrialState(
          lastPrDateIso: DateTime.now().toIso8601String(),
          consecutiveEasyLogs: 0,
          earlyTrialUnlocked: false,
        );
        _creditChallengesPr(ex.prKey, repsDone);
        final delta = repsDone - oldPr;
        final msg = 'New ${ex.name} PR: $repsDone ${ex.unit} (+$delta)! Plan recalibrated & rivals alerted.';
        prAlerts = [
          PrAlertItem(who: profile.displayName, message: msg, timeLabel: 'Just now', isPr: true),
          ...prAlerts,
        ];
        showBanner('NEW PERSONAL RECORD!', msg, violet: true);
        await updater.postSystemNotification(title: '⚡ PR Breakthrough Logged!', body: msg);
      } else {
        // Track consecutive "Too Easy" ratings -> trigger early AI Breakthrough PR Trial!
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

      // If all exercises in Today's Quest are cleared, increment streak & celebrate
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
    // Recover all muscles slightly overnight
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

  Future<void> createChallenge({
    required String title,
    required String exerciseKey,
    required String exerciseLabel,
    required ChallengeDuration duration,
    required ChallengeScoringMode scoringMode,
    required String rivalName,
  }) async {
    final days = switch (duration) {
      ChallengeDuration.weekly => 7,
      ChallengeDuration.monthly => 30,
      ChallengeDuration.yearly => 365,
    };
    final myBase = profile.prs[exerciseKey] ?? 10;
    final ch = FriendChallenge(
      id: 'ch_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      exerciseKey: exerciseKey,
      exerciseLabel: exerciseLabel,
      duration: duration,
      scoringMode: scoringMode,
      daysLeft: days,
      participants: [
        ChallengeParticipant(
          name: profile.displayName,
          isMe: true,
          baseline: myBase,
          score: scoringMode == ChallengeScoringMode.peakPr ? myBase : 0,
          deltaLabel: 'Active',
        ),
        ChallengeParticipant(
          name: rivalName.trim().isEmpty ? 'Karim' : rivalName.trim(),
          isMe: false,
          baseline: (myBase * 0.9).round().clamp(1, 100),
          score: 0,
          deltaLabel: 'Invited',
        ),
      ],
    );
    challenges = [ch, ...challenges];
    await _persist();
    showBanner('CHALLENGE LAUNCHED', '$title (${ch.scoringLabel}) ready!', violet: false);
    notifyListeners();
  }

  void _creditChallengesVolume(String exerciseKey, int reps) {
    challenges = challenges.map((c) {
      if (c.exerciseKey != exerciseKey || c.scoringMode != ChallengeScoringMode.totalVolume) return c;
      final ps = c.participants.map((p) {
        if (!p.isMe) return p;
        return p.copyWith(score: p.score + reps, deltaLabel: '+$reps just now');
      }).toList();
      return c.copyWith(participants: ps);
    }).toList();
  }

  void _creditChallengesPr(String exerciseKey, int newPr) {
    challenges = challenges.map((c) {
      if (c.exerciseKey != exerciseKey) return c;
      final ps = c.participants.map((p) {
        if (!p.isMe) return p;
        if (c.scoringMode == ChallengeScoringMode.peakPr && newPr > p.score) {
          return p.copyWith(score: newPr, deltaLabel: '$newPr max PR');
        }
        if (c.scoringMode == ChallengeScoringMode.mostImproved && p.baseline > 0) {
          final pct = (((newPr - p.baseline) / p.baseline) * 100).round().clamp(0, 999);
          return p.copyWith(score: pct, deltaLabel: '+$pct% growth');
        }
        return p;
      }).toList();
      return c.copyWith(participants: ps);
    }).toList();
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
}
