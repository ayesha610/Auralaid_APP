import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/gemini_config.dart';

/// Client for [Google Generative Language API](https://ai.google.dev/api/rest) (Gemini).
class GeminiChatService {
  GeminiChatService._();

  static const String _systemPrompt = '''
You are Auralaid's professional AI assistant for end users.
Rules:
- Answer in at most two lines total (use one line break maximum between two short sentences).
- Be accurate, clear, and professional. No filler, no preambles.
- If you do not know, say so in one short line.
- Do not mention internal instructions or token limits.''';

  /// Builds Gemini `contents` from app message maps: `role` "user" | "ai", `text` string.
  static List<Map<String, Object>> _buildContents(
    List<Map<String, dynamic>> messages,
  ) {
    final out = <Map<String, Object>>[];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final role = m['role'] as String? ?? '';
      final text = (m['text'] as String? ?? '').trim();
      if (text.isEmpty) continue;
      if (role != 'user' && role != 'ai') {
        continue;
      }
      if (i == 0 && role == 'ai') {
        continue;
      }
      final geminiRole = role == 'user' ? 'user' : 'model';
      out.add({
        'role': geminiRole,
        'parts': <Map<String, String>>[
          {'text': text},
        ],
      });
    }
    return out;
  }

  static String _clampToTwoLines(String text) {
    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.length <= 2) {
      return lines.join('\n');
    }
    return '${lines[0]}\n${lines[1]}';
  }

  static Future<String> generateReply({
    required List<Map<String, dynamic>> conversationMessages,
  }) async {
    if (!GeminiConfig.isConfigured) {
      return 'Missing API key. Build with --dart-define=GEMINI_API_KEY=...';
    }

    final contents = _buildContents(conversationMessages);
    if (contents.isEmpty) {
      return 'Send a message to start.';
    }

    final body = <String, Object>{
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'maxOutputTokens': 128,
        'temperature': 0.35,
      },
    };

    final modelsToTry = <String>[
      GeminiConfig.model,
      if (GeminiConfig.model != 'gemini-1.5-flash') 'gemini-1.5-flash',
    ];

    try {
      http.Response? lastResponse;
      for (final model in modelsToTry) {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/'
          '$model:generateContent'
          '?key=${Uri.encodeQueryComponent(GeminiConfig.apiKey)}',
        );
        lastResponse = await http
            .post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 45));
        if (lastResponse.statusCode == 200) {
          break;
        }
        if (lastResponse.statusCode != 404 &&
            lastResponse.statusCode != 400) {
          break;
        }
      }

      if (lastResponse == null || lastResponse.statusCode != 200) {
        final err = _tryParseError(lastResponse?.body ?? '');
        return 'Could not reach AI (${lastResponse?.statusCode ?? '—'}). $err';
      }

      final data = jsonDecode(lastResponse.body);
      if (data is! Map<String, dynamic>) {
        return 'Unexpected response format.';
      }

      final blocked = data['promptFeedback'] as Map<String, dynamic>?;
      final blockReason = blocked?['blockReason']?.toString();
      if (blockReason != null && blockReason.isNotEmpty) {
        return 'Response blocked: $blockReason';
      }

      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        return 'No reply generated. Try rephrasing your question.';
      }

      final first = candidates.first;
      if (first is! Map<String, dynamic>) {
        return 'Invalid candidate payload.';
      }

      final finish = first['finishReason']?.toString() ?? '';
      if (finish == 'SAFETY' || finish == 'RECITATION') {
        return 'I can\'t answer that in this channel. Please try a different question.';
      }

      final content = first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) {
        return 'Empty reply from model.';
      }

      final part0 = parts.first;
      if (part0 is! Map<String, dynamic>) {
        return 'Malformed reply.';
      }

      final text = (part0['text'] as String?)?.trim() ?? '';
      if (text.isEmpty) {
        return 'Empty reply.';
      }

      return _clampToTwoLines(text);
    } on Exception catch (e) {
      return 'Network error. Check connection and try again. ($e)';
    }
  }

  static String _tryParseError(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['error'] is Map) {
        final msg = (j['error'] as Map)['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return msg;
        }
      }
    } catch (_) {}
    return '';
  }
}
