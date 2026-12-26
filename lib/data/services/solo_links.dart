import 'dart:convert';
import 'package:http/http.dart' as http;

/// Official Solo System Website, Deep Link & Direct Download URLs
/// hosted at https://modali.powerpme.com/solo-system/ (matching DayMark architecture).
class SoloLinks {
  SoloLinks._();

  static const String baseUrl = 'https://modali.powerpme.com/solo-system';
  static const String downloadUrl = '$baseUrl/download';
  static const String inviteApiUrl = '$baseUrl/api/invite.php';

  static String friendInviteUrl(String friendCode) =>
      '$baseUrl/invite/${Uri.encodeComponent(friendCode.trim().toUpperCase())}';

  static String challengeInviteUrl(String inviteCode) =>
      '$baseUrl/c/${Uri.encodeComponent(inviteCode.trim().toUpperCase())}';

  static String buildFriendShareMessage({
    required String friendCode,
    String? username,
  }) {
    final code = friendCode.trim().toUpperCase();
    final handle = (username != null && username.trim().isNotEmpty)
        ? ' (@${username.trim()})'
        : '';
    return 'Join me on Solo System$handle! Train with 3D muscles, beat PRs & compete in challenges. Add me with code $code or tap: ${friendInviteUrl(code)}';
  }

  static String buildChallengeShareMessage({
    required String title,
    required String inviteCode,
    required String exerciseLabel,
    required String durationLabel,
  }) {
    final code = inviteCode.trim().toUpperCase();
    return '🏆 I challenged you to "$title" ($durationLabel $exerciseLabel) on Solo System! Join with code $code or tap: ${challengeInviteUrl(code)}';
  }

  /// Extracts a friend code (SL-...) or challenge code (CH-...) from a raw code or pasted URL.
  static String extractCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http' || uri.scheme == 'solosystem')) {
      final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
      if (uri.scheme == 'solosystem' && segs.isNotEmpty) {
        return segs.first.trim();
      }
      final invIdx = segs.indexOf('invite');
      if (invIdx >= 0 && invIdx + 1 < segs.length) return segs[invIdx + 1].trim();
      final cIdx = segs.indexOf('c');
      if (cIdx >= 0 && cIdx + 1 < segs.length) return segs[cIdx + 1].trim();
    }
    return trimmed;
  }

  /// Non-blocking publish of minimal public invite card metadata so WhatsApp/Discord/Web
  /// invite links display the athlete's real name/@username or challenge title & exercise.
  static Future<void> publishFriendCard({
    required String code,
    required String displayName,
    required String username,
  }) async {
    if (code.trim().isEmpty) return;
    try {
      await http
          .post(
            Uri.parse(inviteApiUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'type': 'friend',
              'code': code.trim().toUpperCase(),
              'name': displayName.trim().isEmpty ? 'A Solo System Hunter' : displayName.trim(),
              'username': username.trim().toLowerCase(),
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      // Never block app flows if website cache endpoint is unreachable offline
    }
  }

  static Future<void> publishChallengeCard({
    required String code,
    required String title,
    required String creatorName,
    required String exerciseLabel,
    required String durationLabel,
    required String scoringLabel,
    required int memberCount,
  }) async {
    if (code.trim().isEmpty) return;
    try {
      await http
          .post(
            Uri.parse(inviteApiUrl),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'type': 'challenge',
              'code': code.trim().toUpperCase(),
              'title': title.trim(),
              'creator': creatorName.trim().isEmpty ? 'A Solo System Hunter' : creatorName.trim(),
              'exercise': exerciseLabel.trim(),
              'duration': durationLabel.trim(),
              'scoring': scoringLabel.trim(),
              'members': memberCount,
            }),
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
  }
}
