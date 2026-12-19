import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

/// Server-side AI helpers for optional Gnani STT captions and multi-language
/// alert translation. API keys are read strictly from Serverpod passwords/secrets.
class VoiceAiService {
  static const _commonTranslations = <String, Map<String, String>>{
    'te': {
      'q&a': 'Q&A ఇప్పుడు ప్రారంభమైంది!',
      'break': 'చిన్న విరామం — త్వరలో తిరిగి కలుద్దాం.',
      'lunch': 'భోజన విరామం ప్రారంభమైంది.',
      'poll': 'దయచేసి లైవ్ పోల్‌లో ఓటు వేయండి!',
      'welcome': 'స్వాగతం! దయచేసి మీ స్థానంలో కూర్చోండి.',
    },
    'hi': {
      'q&a': 'Q&A अब शुरू हो रहा है!',
      'break': 'छोटा ब्रेक — जल्द ही वापस मिलते हैं।',
      'lunch': 'लंच ब्रेक शुरू हो गया है।',
      'poll': 'कृपया लाइव पोल में वोट करें!',
      'welcome': 'स्वागत है! कृपया अपनी सीट लें।',
    },
  };

  /// Transcribes [audioBytes] using the Gnani STT endpoint if `gnaniApiKey`
  /// and `gnaniSttUrl` are configured in Serverpod Cloud secrets / passwords.
  /// Returns `null` when not configured or if transcription fails.
  static Future<String?> transcribeIfConfigured(
    Session session,
    ByteData audioBytes,
    String mimeType,
  ) async {
    final apiKey = session.passwords['gnaniApiKey'];
    final sttUrl = session.passwords['gnaniSttUrl'];
    if (apiKey == null || apiKey.isEmpty || sttUrl == null || sttUrl.isEmpty) {
      return null;
    }

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.postUrl(Uri.parse(sttUrl));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
      request.headers.set(HttpHeaders.contentTypeHeader, mimeType);
      request.add(
        audioBytes.buffer.asUint8List(
          audioBytes.offsetInBytes,
          audioBytes.lengthInBytes,
        ),
      );
      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final text =
            (decoded['transcript'] ?? decoded['text'] ?? decoded['result'])
                ?.toString()
                .trim();
        if (text != null && text.isNotEmpty) {
          return text;
        }
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Builds a per-language map (`en`, `te`, `hi`) for an urgent alert banner.
  static Map<String, String> translateAlertMap(String englishText) {
    final lower = englishText.toLowerCase();
    String te = '[TE] $englishText';
    String hi = '[HI] $englishText';

    for (final keyword in _commonTranslations['te']!.keys) {
      if (lower.contains(keyword)) {
        te = '${_commonTranslations['te']![keyword]} ($englishText)';
        hi = '${_commonTranslations['hi']![keyword]} ($englishText)';
        break;
      }
    }

    return {'en': englishText, 'te': te, 'hi': hi};
  }
}
