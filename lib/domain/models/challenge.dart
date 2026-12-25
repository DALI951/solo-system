enum ChallengeScoringMode { totalVolume, peakPr, mostImproved }

enum ChallengeDuration { weekly, monthly, yearly }

class ChallengeParticipant {
  const ChallengeParticipant({
    required this.name,
    required this.isMe,
    required this.baseline,
    required this.score,
    required this.deltaLabel,
  });

  final String name;
  final bool isMe;
  final int baseline;
  final int score;
  final String deltaLabel;

  ChallengeParticipant copyWith({int? score, String? deltaLabel}) => ChallengeParticipant(
        name: name,
        isMe: isMe,
        baseline: baseline,
        score: score ?? this.score,
        deltaLabel: deltaLabel ?? this.deltaLabel,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'isMe': isMe,
        'baseline': baseline,
        'score': score,
        'deltaLabel': deltaLabel,
      };

  factory ChallengeParticipant.fromJson(Map<String, dynamic> j) => ChallengeParticipant(
        name: j['name'] as String,
        isMe: j['isMe'] as bool? ?? false,
        baseline: (j['baseline'] as num?)?.toInt() ?? 10,
        score: (j['score'] as num?)?.toInt() ?? 0,
        deltaLabel: j['deltaLabel'] as String? ?? '',
      );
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
  });

  final String id;
  final String title;
  final String exerciseKey; // pushup | pullup | squat | plank
  final String exerciseLabel;
  final ChallengeDuration duration;
  final ChallengeScoringMode scoringMode;
  final int daysLeft;
  final List<ChallengeParticipant> participants;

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

  FriendChallenge copyWith({List<ChallengeParticipant>? participants}) => FriendChallenge(
        id: id,
        title: title,
        exerciseKey: exerciseKey,
        exerciseLabel: exerciseLabel,
        duration: duration,
        scoringMode: scoringMode,
        daysLeft: daysLeft,
        participants: participants ?? this.participants,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'exerciseKey': exerciseKey,
        'exerciseLabel': exerciseLabel,
        'duration': duration.name,
        'scoringMode': scoringMode.name,
        'daysLeft': daysLeft,
        'participants': participants.map((p) => p.toJson()).toList(),
      };

  factory FriendChallenge.fromJson(Map<String, dynamic> j) => FriendChallenge(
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
        participants: (j['participants'] as List<dynamic>? ?? [])
            .map((e) => ChallengeParticipant.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class PrAlertItem {
  const PrAlertItem({
    required this.who,
    required this.message,
    required this.timeLabel,
    required this.isPr,
  });

  final String who;
  final String message;
  final String timeLabel;
  final bool isPr;

  Map<String, dynamic> toJson() => {
        'who': who,
        'message': message,
        'timeLabel': timeLabel,
        'isPr': isPr,
      };

  factory PrAlertItem.fromJson(Map<String, dynamic> j) => PrAlertItem(
        who: j['who'] as String,
        message: j['message'] as String,
        timeLabel: j['timeLabel'] as String? ?? 'Just now',
        isPr: j['isPr'] as bool? ?? true,
      );
}
