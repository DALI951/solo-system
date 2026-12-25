import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/models/athlete_profile.dart';
import '../../domain/models/workout_plan.dart';

/// Hybrid AI "System" Coach:
/// - Deterministic biomechanical adaptations work 100% offline with zero latency.
/// - If the user provides an optional Gemini API key in Settings, enriches advice via Gemini API.
class AiCoachService {
  static Future<DailyQuest> applyLiveAdaptation({
    required DailyQuest currentQuest,
    required String constraintKey,
    required AthleteProfile profile,
  }) async {
    String note;
    List<PlannedExercise> updated;

    switch (constraintKey) {
      case 'wrist':
        note = 'AI Wrist-Safe Mode: Neutral/Knuckle grips enabled (0° wrist extension)';
        updated = currentQuest.exercises.map((e) {
          if (e.muscleKey == 'chest' || e.name.toLowerCase().contains('push')) {
            return e.copyWith(
              name: 'Knuckle / Neutral Push-Ups',
              cues: const ['Wrists straight & neutral', 'Use soft mat or dumbbells', 'Controlled depth'],
            );
          }
          if (e.muscleKey == 'triceps') {
            return e.copyWith(
              name: 'Forearm Tricep Extensions',
              cues: const ['Forearms planted flat', 'Zero wrist load', 'Press through palms & elbows'],
            );
          }
          return e;
        }).toList();
        break;

      case 'time':
        note = 'AI 15-Min Express: High-density supersets (85% stimulus, shorter rest)';
        updated = currentQuest.exercises.take(3).map((e) {
          return e.copyWith(
            sets: (e.sets - 1).clamp(2, 3),
            restSec: (e.restSec - 25).clamp(30, 50),
          );
        }).toList();
        break;

      case 'energy':
      default:
        note = 'AI Recovery Mode: Volume trimmed 25% & rest +20s to protect streak safely';
        updated = currentQuest.exercises.map((e) {
          return e.copyWith(
            sets: (e.sets - 1).clamp(2, 4),
            targetReps: (e.targetReps * 0.85).round().clamp(5, 60),
            restSec: e.restSec + 20,
          );
        }).toList();
        break;
    }

    // Optional live Gemini coaching tip when user has supplied a key
    if (profile.geminiApiKey.trim().isNotEmpty) {
      final aiTip = await _tryGeminiTip(
        apiKey: profile.geminiApiKey.trim(),
        prompt:
            'You are a concise strength coach. Athlete (${profile.heightCm}cm, ${profile.weightKg}kg, goal: ${profile.primaryGoal}) adapted today\'s ${currentQuest.title} workout for constraint "$constraintKey". Write 1 crisp sentence (max 16 words) of encouragement and safety guidance.',
      );
      if (aiTip != null && aiTip.isNotEmpty) {
        note = aiTip;
      }
    }

    return currentQuest.copyWith(
      exercises: updated,
      estimatedMinutes: constraintKey == 'time' ? 15 : currentQuest.estimatedMinutes,
      aiAdaptationNote: note,
    );
  }

  static Future<String?> _tryGeminiTip({
    required String apiKey,
    required String prompt,
  }) async {
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
      );
      final resp = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ]
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;
      final parts = candidates[0]['content']?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) return null;
      return (parts[0]['text'] as String?)?.trim();
    } catch (_) {
      return null;
    }
  }
}
