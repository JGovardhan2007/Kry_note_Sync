import 'dart:convert';

/// A single `(x, y)` normalized point (`0..1`) along a host-drawn route.
class PathPoint {
  const PathPoint(this.x, this.y);

  final double x;
  final double y;

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory PathPoint.fromJson(Map<String, dynamic> map) => PathPoint(
    (map['x'] as num?)?.toDouble() ?? 0.5,
    (map['y'] as num?)?.toDouble() ?? 0.5,
  );
}

/// One navigation stage (e.g. Top View -> 2nd Floor -> Stairs -> Room).
class GuidedWayfindingStep {
  const GuidedWayfindingStep({
    required this.title,
    required this.instruction,
    required this.buttonLabel,
    this.imageUrl = '',
    this.points = const [],
    this.buildings = const [],
  });

  final String title;
  final String instruction;
  final String buttonLabel;
  final String imageUrl;
  final List<PathPoint> points;
  final List<Map<String, dynamic>> buildings;

  GuidedWayfindingStep copyWith({
    String? title,
    String? instruction,
    String? buttonLabel,
    String? imageUrl,
    List<PathPoint>? points,
    List<Map<String, dynamic>>? buildings,
  }) {
    return GuidedWayfindingStep(
      title: title ?? this.title,
      instruction: instruction ?? this.instruction,
      buttonLabel: buttonLabel ?? this.buttonLabel,
      imageUrl: imageUrl ?? this.imageUrl,
      points: points ?? this.points,
      buildings: buildings ?? this.buildings,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'instruction': instruction,
    'buttonLabel': buttonLabel,
    'imageUrl': imageUrl,
    'points': points.map((p) => p.toJson()).toList(),
    if (buildings.isNotEmpty) 'buildings': buildings,
  };

  factory GuidedWayfindingStep.fromJson(Map<String, dynamic> map) {
    final rawPts = (map['points'] as List<dynamic>?) ?? const [];
    final rawBlds = (map['buildings'] as List<dynamic>?) ?? const [];
    return GuidedWayfindingStep(
      title: (map['title'] ?? 'Navigation Step').toString(),
      instruction: (map['instruction'] ?? '').toString(),
      buttonLabel: (map['buttonLabel'] ?? 'Reached').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      points: rawPts
          .whereType<Map>()
          .map((e) => PathPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      buildings: rawBlds
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }
}

/// Host-drawn, step-by-step 2.5D/3D wayfinding plan stored in `Scene.body`.
class GuidedWayfindingPlan {
  const GuidedWayfindingPlan({
    required this.steps,
    this.destinationMessage = 'Reached the destination!',
  });

  final List<GuidedWayfindingStep> steps;
  final String destinationMessage;

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert({
    'mode': 'guided_steps',
    'destinationMessage': destinationMessage,
    'steps': steps.map((s) => s.toJson()).toList(),
  });

  static GuidedWayfindingPlan? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['mode'] != 'guided_steps') return null;
      final rawSteps = (decoded['steps'] as List<dynamic>?) ?? const [];
      final steps = rawSteps
          .whereType<Map>()
          .map(
            (e) => GuidedWayfindingStep.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
      if (steps.isEmpty) return null;
      return GuidedWayfindingPlan(
        steps: steps,
        destinationMessage:
            (decoded['destinationMessage'] ?? 'Reached the destination!')
                .toString(),
      );
    } catch (_) {
      return null;
    }
  }

  static GuidedWayfindingPlan sample() => const GuidedWayfindingPlan(
    destinationMessage: 'Reached the destination! Welcome to the Auditorium.',
    steps: [
      GuidedWayfindingStep(
        title: 'Nav 1 • Campus Top View',
        instruction:
            'Walk from the Main Gate along the marked path to the Main Building Entrance.',
        buttonLabel: 'Reached',
        points: [
          PathPoint(0.18, 0.82),
          PathPoint(0.36, 0.65),
          PathPoint(0.55, 0.45),
          PathPoint(0.72, 0.25),
        ],
      ),
      GuidedWayfindingStep(
        title: 'Nav 2 • Go to 2nd Floor',
        instruction: 'Take the main lift or stairs up to the 2nd Floor lobby.',
        buttonLabel: 'Ready',
        points: [
          PathPoint(0.22, 0.72),
          PathPoint(0.45, 0.58),
          PathPoint(0.68, 0.35),
        ],
      ),
      GuidedWayfindingStep(
        title: 'Nav 3 • Stairs to Auditorium',
        instruction:
            'Follow the corridor past the stairs to the Main Auditorium doors.',
        buttonLabel: 'Reached',
        points: [
          PathPoint(0.25, 0.65),
          PathPoint(0.52, 0.50),
          PathPoint(0.80, 0.30),
        ],
      ),
    ],
  );
}
