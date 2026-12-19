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

  /// Uses Gemini Vision (`gemini-2.5-flash`) to extract shaded buildings/rooms
  /// and a walkable route from an uploaded campus top-view or floor plan image.
  static Future<String> extract3dMapFromImage({
    required String imageBase64,
    required String startLabel,
    required String endLabel,
    required String? apiKey,
  }) async {
    var mimeType = 'image/jpeg';
    var cleanData = imageBase64.trim();
    if (cleanData.startsWith('data:')) {
      final semi = cleanData.indexOf(';');
      final comma = cleanData.indexOf(',');
      if (semi > 5) mimeType = cleanData.substring(5, semi);
      if (comma > 0) cleanData = cleanData.substring(comma + 1);
    }

    if (apiKey != null && apiKey.isNotEmpty && cleanData.isNotEmpty) {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10);
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
        );
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.write(
          jsonEncode({
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {
                    'inlineData': {'mimeType': mimeType, 'data': cleanData},
                  },
                  {
                    'text':
                        '''
Analyze this campus map or building floor plan image.
1. Identify all major shaded buildings (if top-view map) or rooms/halls/stairwells (if floor plan). Return up to 14 key structures with normalized center (x, y in 0..1), width w (0.04..0.35), height h (0.04..0.35), 3D extrusion height (0.5..2.0), and a hex color (#7B61FF for target, #38BDF8 for start/entrance, #475569 or #6366F1 for other buildings/rooms).
2. Trace a realistic walkable path of 3-8 normalized points (x, y in 0..1) from "$startLabel" to "$endLabel" following visible roads or corridors.
Return ONLY valid JSON:
{
  "buildings": [
    { "label": "Name", "x": 0.5, "y": 0.5, "w": 0.1, "h": 0.08, "height": 1.1, "color": "#6366F1" }
  ],
  "route": [
    { "x": 0.2, "y": 0.8 },
    { "x": 0.6, "y": 0.4 }
  ]
}''',
                  },
                ],
              },
            ],
            'generationConfig': {
              'responseMimeType': 'application/json',
              'temperature': 0.2,
            },
          }),
        );
        final res = await req.close().timeout(const Duration(seconds: 20));
        final raw = await utf8.decodeStream(res);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final envelope = jsonDecode(raw) as Map<String, dynamic>;
          final candidates = envelope['candidates'] as List<dynamic>?;
          final text = candidates?.first['content']?['parts']?.first['text']
              ?.toString()
              .trim();
          if (text != null && text.isNotEmpty) {
            final cleaned = text
                .replaceAll(RegExp(r'^```json\s*'), '')
                .replaceAll(RegExp(r'^```\s*'), '')
                .replaceAll(RegExp(r'\s*```$'), '')
                .trim();
            final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
            if (parsed['buildings'] is List && parsed['route'] is List) {
              return jsonEncode(parsed);
            }
          }
        }
      } catch (_) {
        // Fall through to deterministic 3D fallback below.
      } finally {
        client.close(force: true);
      }
    }

    return jsonEncode({
      'buildings': [
        {
          'label': startLabel.isEmpty ? 'Start' : startLabel,
          'x': 0.22,
          'y': 0.78,
          'w': 0.10,
          'h': 0.08,
          'height': 0.9,
          'color': '#38BDF8',
        },
        {
          'label': 'Central Block',
          'x': 0.48,
          'y': 0.50,
          'w': 0.16,
          'h': 0.12,
          'height': 1.5,
          'color': '#6366F1',
        },
        {
          'label': endLabel.isEmpty ? 'Destination' : endLabel,
          'x': 0.76,
          'y': 0.26,
          'w': 0.12,
          'h': 0.10,
          'height': 1.3,
          'color': '#4ADE80',
        },
      ],
      'route': [
        {'x': 0.22, 'y': 0.78},
        {'x': 0.42, 'y': 0.62},
        {'x': 0.60, 'y': 0.42},
        {'x': 0.76, 'y': 0.26},
      ],
    });
  }
}
