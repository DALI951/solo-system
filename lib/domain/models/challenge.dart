enum ChallengeScoringMode { totalVolume, peakPr, mostImproved }

enum ChallengeDuration { weekly, monthly, yearly }

class ChallengeParticipant {
  const ChallengeParticipant({
    required this.uid,
    required this.name,
    required this.isMe,
    required this.baseline,
    required this.score,
    required this.deltaLabel,
  });

  final String uid;
  final String name;
  final bool isMe;
  final int baseline;
  final int score;
  final String deltaLabel;

  ChallengeParticipant copyWith({int? score, String? deltaLabel, bool? isMe}) => ChallengeParticipant(
        uid: uid,
        name: name,
        isMe: isMe ?? this.isMe,
        baseline: baseline,
        score: score ?? this.score,
        deltaLabel: deltaLabel ?? this.deltaLabel,
      );

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'isMe': isMe,
        'baseline': baseline,
        'score': score,
        'deltaLabel': deltaLabel,
      };

  factory ChallengeParticipant.fromJson(Map<String, dynamic> j, {String? currentUid}) {
    final pUid = j['uid'] as String? ?? '';
    return ChallengeParticipant(
      uid: pUid,
      name: j['name'] as String? ?? 'Athlete',
      isMe: currentUid != null ? pUid == currentUid : (j['isMe'] as bool? ?? false),
      baseline: (j['baseline'] as num?)?.toInt() ?? 10,
      score: (j['score'] as num?)?.toInt() ?? 0,
      deltaLabel: j['deltaLabel'] as String? ?? '',
    );
  }
}

class FriendChallenge {
  const FriendChallenge({
    required this.id,
    required this.title,
    required this.exerciseKey,
    required this.exerciseLabel,
    required this.duration,
    required this.scoringMode,
    required this.daysLeft,
    required this.participants,
    this.inviteCode = '',
    this.createdByUid = '',
  });

  final String id;
  final String title;
  final String exerciseKey; // pushup | pullup | squat | plank
  final String exerciseLabel;
  final ChallengeDuration duration;
  final ChallengeScoringMode scoringMode;
  final int daysLeft;
  final List<ChallengeParticipant> participants;
  final String inviteCode;
  final String createdByUid;

  String get scoringLabel => switch (scoringMode) {
        ChallengeScoringMode.totalVolume => 'Total Volume',
        ChallengeScoringMode.peakPr => 'Peak Max-Set PR',
        ChallengeScoringMode.mostImproved => 'Most Improved (%)',
      };

  String get durationLabel => switch (duration) {
        ChallengeDuration.weekly => 'WEEKLY',
        ChallengeDuration.monthly => 'MONTHLY',
        ChallengeDuration.yearly => 'YEARLY',
      };

  List<ChallengeParticipant> get sortedParticipants {
    final copy = [...participants];
    copy.sort((a, b) => b.score.compareTo(a.score));
    return copy;
  }

  int myRank() {
    final sorted = sortedParticipants;
    final idx = sorted.indexWhere((p) => p.isMe);
    return idx >= 0 ? idx + 1 : 0;
  }

  FriendChallenge copyWith({List<ChallengeParticipant>? participants}) => FriendChallenge(
        id: id,
        title: title,
        exerciseKey: exerciseKey,
        exerciseLabel: exerciseLabel,
        duration: duration,
        scoringMode: scoringMode,
        daysLeft: daysLeft,
        participants: participants ?? this.participants,
        inviteCode: inviteCode,
        createdByUid: createdByUid,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'exerciseKey': exerciseKey,
        'exerciseLabel': exerciseLabel,
        'duration': duration.name,
        'scoringMode': scoringMode.name,
        'daysLeft': daysLeft,
        'inviteCode': inviteCode,
        'createdByUid': createdByUid,
        'participants': participants.map((p) => p.toJson()).toList(),
      };

  factory FriendChallenge.fromJson(Map<String, dynamic> j, {String? currentUid}) => FriendChallenge(
        id: j['id'] as String,
        title: j['title'] as String,
        exerciseKey: j['exerciseKey'] as String? ?? 'pushup',
        exerciseLabel: j['exerciseLabel'] as String? ?? 'Push-Ups',
        duration: ChallengeDuration.values.firstWhere(
          (e) => e.name == j['duration'],
          orElse: () => ChallengeDuration.monthly,
        ),
        scoringMode: ChallengeScoringMode.values.firstWhere(
          (e) => e.name == j['scoringMode'],
          orElse: () => ChallengeScoringMode.totalVolume,
        ),
        daysLeft: (j['daysLeft'] as num?)?.toInt() ?? 30,
        inviteCode: j['inviteCode'] as String? ?? '',
        createdByUid: j['createdByUid'] as String? ?? '',
        participants: (j['participants'] as List<dynamic>? ?? [])
            .map((e) => ChallengeParticipant.fromJson(e as Map<String, dynamic>, currentUid: currentUid))
            .toList(),
      );
}

class FriendEntry {
  const FriendEntry({
    required this.requestId,
    required this.uid,
    required this.name,
    required this.status, // accepted | incoming | outgoing
    this.username = '',
    this.friendCode = '',
    this.prs = const {},
    this.streakDays = 0,
  });

  final String requestId;
  final String uid;
  final String name;
  final String status;
  final String username;
  final String friendCode;
  final Map<String, int> prs;
  final int streakDays;
}

class AthleteSearchHit {
  const AthleteSearchHit({
    required this.uid,
    required this.displayName,
    required this.username,
    required this.friendCode,
    required this.streakDays,
    required this.prs,
  });

  final String uid;
  final String displayName;
  final String username;
  final String friendCode;
  final int streakDays;
  final Map<String, int> prs;
}

class PrAlertItem {
  const PrAlertItem({
    required this.id,
    required this.who,
    required this.message,
    required this.timeLabel,
    required this.isPr,
  });

  final String id;
  final String who;
  final String message;
  final String timeLabel;
  final bool isPr;

  Map<String, dynamic> toJson() => {
        'id': id,
        'who': who,
        'message': message,
        'timeLabel': timeLabel,
        'isPr': isPr,
      };

  factory PrAlertItem.fromJson(Map<String, dynamic> j) => PrAlertItem(
        id: j['id'] as String? ?? '',
        who: j['who'] as String? ?? 'Athlete',
        message: j['message'] as String? ?? '',
        timeLabel: j['timeLabel'] as String? ?? 'Just now',
        isPr: j['isPr'] as bool? ?? true,
      );
}
