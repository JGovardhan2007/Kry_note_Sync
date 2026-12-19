import 'dart:convert';

import 'package:flutter/material.dart';

class SceneThemeSpec {
  const SceneThemeSpec({
    required this.name,
    required this.bg1,
    required this.bg2,
    required this.accent,
  });

  final String name;
  final Color bg1;
  final Color bg2;
  final Color accent;

  bool get isLight => bg1.computeLuminance() > 0.45;
  Color get foreground => isLight ? const Color(0xFF10131C) : Colors.white;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bg1, bg2],
  );

  Map<String, String> toJson() => {
    'name': name,
    'bg1': toHex(bg1),
    'bg2': toHex(bg2),
    'accent': toHex(accent),
  };

  static const presets = <SceneThemeSpec>[
    SceneThemeSpec(
      name: 'Sync Obsidian',
      bg1: Color(0xFF0D0B14),
      bg2: Color(0xFF21133E),
      accent: Color(0xFF7B61FF),
    ),
    SceneThemeSpec(
      name: 'NVIDIA Green',
      bg1: Color(0xFF071105),
      bg2: Color(0xFF12290D),
      accent: Color(0xFF76B900),
    ),
    SceneThemeSpec(
      name: 'Concert Neon',
      bg1: Color(0xFF0B061A),
      bg2: Color(0xFF2D0D4E),
      accent: Color(0xFFFF4ECD),
    ),
    SceneThemeSpec(
      name: 'Electric Cyan',
      bg1: Color(0xFF06131E),
      bg2: Color(0xFF0E2942),
      accent: Color(0xFF38BDF8),
    ),
    SceneThemeSpec(
      name: 'Minimal Light',
      bg1: Color(0xFFF3F4F8),
      bg2: Color(0xFFE3E7F2),
      accent: Color(0xFF4F46E5),
    ),
  ];

  static String toHex(Color c) {
    final argb = c.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color? parseHex(String? raw) {
    if (raw == null) return null;
    var hex = raw.trim().replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length != 8) return null;
    final val = int.tryParse(hex, radix: 16);
    return val == null ? null : Color(val);
  }

  static SceneThemeSpec? tryParseFromSceneBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final theme = decoded['theme'];
      if (theme is! Map) return null;
      final bg1 = parseHex(theme['bg1']?.toString());
      final bg2 = parseHex(theme['bg2']?.toString()) ?? bg1;
      final accent =
          parseHex(theme['accent']?.toString()) ?? const Color(0xFF7B61FF);
      if (bg1 == null || bg2 == null) return null;
      return SceneThemeSpec(
        name: (theme['name'] ?? 'Custom').toString(),
        bg1: bg1,
        bg2: bg2,
        accent: accent,
      );
    } catch (_) {
      return null;
    }
  }
}
