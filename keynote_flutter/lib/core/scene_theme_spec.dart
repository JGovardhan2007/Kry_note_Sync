import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SceneThemeSpec {
  const SceneThemeSpec({
    required this.name,
    required this.bg1,
    required this.bg2,
    required this.accent,
    this.fontStyle = 'sans',
  });

  final String name;
  final Color bg1;
  final Color bg2;
  final Color accent;
  final String fontStyle; // 'sans' | 'mono' | 'serif' | 'rounded'

  bool get isLight => bg1.computeLuminance() > 0.45;
  Color get foreground => isLight ? const Color(0xFF10131C) : Colors.white;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bg1, bg2],
  );

  SceneThemeSpec copyWith({
    String? name,
    Color? bg1,
    Color? bg2,
    Color? accent,
    String? fontStyle,
  }) {
    return SceneThemeSpec(
      name: name ?? this.name,
      bg1: bg1 ?? this.bg1,
      bg2: bg2 ?? this.bg2,
      accent: accent ?? this.accent,
      fontStyle: fontStyle ?? this.fontStyle,
    );
  }

  TextStyle applyFont(TextStyle base) {
    switch (fontStyle) {
      case 'mono':
        return GoogleFonts.jetBrainsMono(textStyle: base);
      case 'serif':
        return GoogleFonts.playfairDisplay(textStyle: base);
      case 'rounded':
        return GoogleFonts.nunito(textStyle: base);
      default:
        return GoogleFonts.plusJakartaSans(textStyle: base);
    }
  }

  Map<String, String> toJson() => {
    'name': name,
    'bg1': toHex(bg1),
    'bg2': toHex(bg2),
    'accent': toHex(accent),
    'font': fontStyle,
  };

  String toHeaderLine() => '#sync-theme:${jsonEncode(toJson())}';

  static const fontOptions = <(String, String)>[
    ('sans', 'Modern Sans'),
    ('mono', 'Tech Mono'),
    ('serif', 'Editorial'),
    ('rounded', 'Rounded'),
  ];

  static const customBgSwatches = <Color>[
    Color(0xFF0D0B14),
    Color(0xFF071105),
    Color(0xFF1A0B2E),
    Color(0xFF06131E),
    Color(0xFF2B0A16),
    Color(0xFF1B1F2A),
    Color(0xFFF3F4F8),
  ];

  static const customAccentSwatches = <Color>[
    Color(0xFF7B61FF),
    Color(0xFF76B900),
    Color(0xFFFF4ECD),
    Color(0xFF38BDF8),
    Color(0xFFFF6B35),
    Color(0xFF22C55E),
    Color(0xFFFACC15),
  ];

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

  static SceneThemeSpec? fromMap(Map<dynamic, dynamic> theme) {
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
      fontStyle: (theme['font'] ?? 'sans').toString(),
    );
  }

  static SceneThemeSpec? tryParseFromSceneBody(String body) {
    final trimmed = body.trim();
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic> && decoded['theme'] is Map) {
          return fromMap(decoded['theme'] as Map);
        }
      } catch (_) {}
    }
    for (final line in body.split('\n')) {
      final clean = line.trim();
      if (clean.startsWith('#sync-theme:')) {
        try {
          final jsonStr = clean.substring('#sync-theme:'.length).trim();
          final decoded = jsonDecode(jsonStr);
          if (decoded is Map) return fromMap(decoded);
        } catch (_) {}
      }
    }
    return null;
  }

  /// Strips `#sync-theme:...` metadata lines so visible scene text stays clean.
  static String stripThemeHeader(String body) {
    return body
        .split('\n')
        .where((l) => !l.trim().startsWith('#sync-theme:'))
        .join('\n');
  }
}
