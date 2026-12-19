import 'dart:convert';
import 'dart:io';

/// Generates validated SYNC Scene JSON payloads from natural-language prompts
/// using Gemini when configured, with a deterministic offline/demo fallback.
class SceneAiService {
  const SceneAiService._();

  static const _systemPrompt = '''
You are the SYNC Event Scene Designer. Convert the host's prompt into ONE JSON object for an interactive mobile/web event screen.
Return ONLY valid JSON with these exact keys (omit optional keys if not needed):
{
  "type": "dynamic",
  "title": "Short punchy headline (max 40 chars)",
  "badge": "2-3 WORD UPPERCASE BADGE",
  "body": "Concise 1-2 sentence description for attendees",
  "theme": {
    "bg1": "#0D0B14",
    "bg2": "#1F133A",
    "accent": "#7B61FF"
  },
  "action": {
    "type": "toggle_flashlight" | "vibrate_pulse",
    "label": "Button label",
    "icon": "flash_on" | "vibration"
  },
  "model3dUrl": "https://.../*.glb (only if prompt asks for a 3D model)",
  "html": "Self-contained HTML+CSS+JS mini-game or interactive widget (only if prompt asks for a game or custom widget)"
}
Never include markdown fences. Keep HTML self-contained, responsive, dark-themed, and safe.
''';

  static Future<({String type, String title, String body})> generateScene({
    required String prompt,
    required String? apiKey,
  }) async {
    final cleanPrompt = prompt.trim();
    if (apiKey != null && apiKey.isNotEmpty) {
      final remote = await _callGemini(cleanPrompt, apiKey);
      if (remote != null) return remote;
    }
    return _deterministicFallback(cleanPrompt);
  }

  static Future<({String type, String title, String body})?> _callGemini(
    String prompt,
    String apiKey,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': _systemPrompt},
            ],
          },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': 0.7,
          },
        }),
      );

      final res = await req.close().timeout(const Duration(seconds: 12));
      final raw = await utf8.decodeStream(res);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return null;
      }

      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      final candidates = envelope['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;
      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts?.first['text']?.toString().trim();
      if (text == null || text.isEmpty) return null;

      final cleaned = text
          .replaceAll(RegExp(r'^```json\s*'), '')
          .replaceAll(RegExp(r'^```\s*'), '')
          .replaceAll(RegExp(r'\s*```$'), '')
          .trim();

      final decoded = jsonDecode(cleaned) as Map<String, dynamic>;
      return _normalizePayload(decoded, prompt);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static ({String type, String title, String body}) _normalizePayload(
    Map<String, dynamic> raw,
    String fallbackPrompt,
  ) {
    final title = (raw['title'] ?? fallbackPrompt).toString().trim();
    final safeTitle = title.isEmpty ? 'Custom Scene' : title;
    final badge = (raw['badge'] ?? 'AI SCENE').toString().trim();
    final body = (raw['body'] ?? '').toString().trim();
    final theme = raw['theme'] is Map
        ? Map<String, dynamic>.from(raw['theme'] as Map)
        : <String, dynamic>{
            'bg1': '#0D0B14',
            'bg2': '#1D1438',
            'accent': '#7B61FF',
          };

    final payload = <String, dynamic>{
      'kind': 'custom',
      'badge': badge,
      'title': safeTitle,
      'description': body,
      'theme': theme,
      if (raw['action'] is Map) 'action': raw['action'],
      if (raw['model3dUrl'] != null &&
          raw['model3dUrl'].toString().trim().isNotEmpty)
        'model3dUrl': raw['model3dUrl'].toString().trim(),
      if (raw['html'] != null && raw['html'].toString().trim().isNotEmpty)
        'html': raw['html'].toString().trim(),
    };

    return (
      type: 'dynamic',
      title: safeTitle,
      body: jsonEncode(payload),
    );
  }

  static ({String type, String title, String body}) _deterministicFallback(
    String prompt,
  ) {
    final lower = prompt.toLowerCase();

    if (lower.contains('flash') ||
        lower.contains('torch') ||
        lower.contains('concert') ||
        lower.contains('light')) {
      return (
        type: 'dynamic',
        title: 'Light Up the Room',
        body: jsonEncode({
          'kind': 'custom',
          'badge': 'CONCERT MODE',
          'title': 'Light Up the Room',
          'description':
              'Tap the flash button to turn on your phone flashlight together with the crowd!',
          'theme': {
            'bg1': '#0A0618',
            'bg2': '#2B0F4E',
            'accent': '#FF4ECD',
          },
          'action': {
            'type': 'toggle_flashlight',
            'label': 'Turn On Flashlight',
            'icon': 'flash_on',
          },
        }),
      );
    }

    if (lower.contains('nvidia') ||
        lower.contains('3d') ||
        lower.contains('gpu') ||
        lower.contains('model')) {
      return (
        type: 'dynamic',
        title: '3D Architecture Showcase',
        body: jsonEncode({
          'kind': 'custom',
          'badge': '3D SHOWCASE',
          'title': '3D Architecture Showcase',
          'description':
              'Drag to rotate and inspect the live 3D model directly inside SYNC.',
          'theme': {
            'bg1': '#071105',
            'bg2': '#12290D',
            'accent': '#76B900',
          },
          'model3dUrl':
              'https://modelviewer.dev/shared-assets/models/Astronaut.glb',
        }),
      );
    }

    if (lower.contains('game') ||
        lower.contains('tap') ||
        lower.contains('mini')) {
      const tapGameHtml = '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>
  body { margin:0; background:transparent; color:#fff; font-family:system-ui,sans-serif; display:flex; flex-direction:column; align-items:center; justify-content:center; height:100vh; }
  .score { font-size:44px; font-weight:800; margin-bottom:12px; }
  button { background:#7B61FF; color:#fff; border:none; border-radius:999px; padding:16px 32px; font-size:18px; font-weight:700; cursor:pointer; }
  button:active { transform:scale(0.95); }
</style>
</head>
<body>
  <div class="score" id="s">0</div>
  <button onclick="document.getElementById('s').textContent = ++c">TAP FAST!</button>
  <script>let c = 0;</script>
</body>
</html>
''';
      return (
        type: 'dynamic',
        title: 'Crowd Tap Challenge',
        body: jsonEncode({
          'kind': 'custom',
          'badge': 'MINI GAME',
          'title': 'Crowd Tap Challenge',
          'description':
              'Tap as fast as you can before the host switches scenes!',
          'theme': {
            'bg1': '#0B1024',
            'bg2': '#1B2552',
            'accent': '#38BDF8',
          },
          'html': tapGameHtml,
        }),
      );
    }

    return (
      type: 'dynamic',
      title: prompt.length > 36 ? '${prompt.substring(0, 36)}...' : prompt,
      body: jsonEncode({
        'kind': 'custom',
        'badge': 'AI SCENE',
        'title': prompt.length > 36 ? '${prompt.substring(0, 36)}...' : prompt,
        'description': prompt,
        'theme': {
          'bg1': '#0D0B14',
          'bg2': '#221542',
          'accent': '#7B61FF',
        },
        'action': {
          'type': 'vibrate_pulse',
          'label': 'Send Crowd Pulse',
          'icon': 'vibration',
        },
      }),
    );
  }
}
