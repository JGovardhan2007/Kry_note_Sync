import 'dart:convert';
import 'dart:math' as math;

/// Kind of node in a venue graph.
enum VenueNodeKind {
  gate,
  outdoor,
  entrance,
  corridor,
  lift,
  stairs,
  room;

  static VenueNodeKind fromString(String value) {
    return VenueNodeKind.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VenueNodeKind.corridor,
    );
  }
}

/// Traversal mode for an edge in the venue graph.
enum VenueEdgeMode {
  walk,
  lift,
  stairs;

  static VenueEdgeMode fromString(String value) {
    return VenueEdgeMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VenueEdgeMode.walk,
    );
  }
}

/// Geo-aligned bounding box and optional satellite image for outdoor routing.
class OutdoorMapConfig {
  const OutdoorMapConfig({
    required this.minLat,
    required this.maxLat,
    required this.minLng,
    required this.maxLng,
    this.imageUrl,
  });

  final double minLat;
  final double maxLat;
  final double minLng;
  final double maxLng;
  final String? imageUrl;

  /// Projects a GPS coordinate to normalized `[0..1]` canvas coordinates.
  ({double x, double y}) latLngToNormalized(double lat, double lng) {
    final lngSpan = (maxLng - minLng).abs() < 1e-9 ? 1e-5 : (maxLng - minLng);
    final latSpan = (maxLat - minLat).abs() < 1e-9 ? 1e-5 : (maxLat - minLat);
    final x = ((lng - minLng) / lngSpan).clamp(0.02, 0.98);
    // North (maxLat) is at top (y = 0).
    final y = (1.0 - ((lat - minLat) / latSpan)).clamp(0.02, 0.98);
    return (x: x, y: y);
  }

  /// Haversine distance in meters between two GPS coordinates.
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  Map<String, dynamic> toJson() => {
    'minLat': minLat,
    'maxLat': maxLat,
    'minLng': minLng,
    'maxLng': maxLng,
    if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
  };

  factory OutdoorMapConfig.fromJson(Map<String, dynamic> json) {
    return OutdoorMapConfig(
      minLat: (json['minLat'] as num?)?.toDouble() ?? 0.0,
      maxLat: (json['maxLat'] as num?)?.toDouble() ?? 0.002,
      minLng: (json['minLng'] as num?)?.toDouble() ?? 0.0,
      maxLng: (json['maxLng'] as num?)?.toDouble() ?? 0.002,
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

/// Configuration for a single indoor floor and its optional floor plan image.
class FloorPlanConfig {
  const FloorPlanConfig({
    required this.floorId,
    required this.label,
    required this.sortOrder,
    this.imageUrl,
  });

  final String floorId;
  final String label;
  final int sortOrder;
  final String? imageUrl;

  Map<String, dynamic> toJson() => {
    'floorId': floorId,
    'label': label,
    'sortOrder': sortOrder,
    if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
  };

  factory FloorPlanConfig.fromJson(Map<String, dynamic> json) {
    return FloorPlanConfig(
      floorId: (json['floorId'] ?? 'G').toString(),
      label: (json['label'] ?? 'Ground Floor').toString(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

/// A navigable point in the venue (gate, entrance, corridor, lift, stairs, room).
class VenueNode {
  const VenueNode({
    required this.id,
    required this.label,
    required this.kind,
    required this.floor,
    required this.x,
    required this.y,
    this.lat,
    this.lng,
    this.building,
  });

  final String id;
  final String label;
  final VenueNodeKind kind;

  /// `'outdoor'` for outdoor/gate/entrance nodes, or matching [FloorPlanConfig.floorId].
  final String floor;

  /// Normalized `[0..1]` horizontal position on the floor plan or outdoor map.
  final double x;

  /// Normalized `[0..1]` vertical position on the floor plan or outdoor map.
  final double y;

  /// Optional real GPS latitude (for outdoor & entrance nodes).
  final double? lat;

  /// Optional real GPS longitude (for outdoor & entrance nodes).
  final double? lng;

  /// Optional building name (e.g. `'Block A'`).
  final String? building;

  bool get isOutdoor => floor == 'outdoor';

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'kind': kind.name,
    'floor': floor,
    'x': x,
    'y': y,
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
    if (building != null && building!.isNotEmpty) 'building': building,
  };

  factory VenueNode.fromJson(Map<String, dynamic> json) {
    return VenueNode(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      kind: VenueNodeKind.fromString((json['kind'] ?? 'corridor').toString()),
      floor: (json['floor'] ?? 'outdoor').toString(),
      x: (json['x'] as num?)?.toDouble() ?? 0.5,
      y: (json['y'] as num?)?.toDouble() ?? 0.5,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
      building: json['building'] as String?,
    );
  }
}

/// A bidirectional connection between two [VenueNode]s.
class VenueEdge {
  const VenueEdge({
    required this.from,
    required this.to,
    required this.weight,
    this.mode = VenueEdgeMode.walk,
  });

  final String from;
  final String to;

  /// Distance in meters (or vertical transition cost).
  final double weight;
  final VenueEdgeMode mode;

  Map<String, dynamic> toJson() => {
    'from': from,
    'to': to,
    'weight': weight,
    'mode': mode.name,
  };

  factory VenueEdge.fromJson(Map<String, dynamic> json) {
    return VenueEdge(
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      weight: (json['weight'] as num?)?.toDouble() ?? 10.0,
      mode: VenueEdgeMode.fromString((json['mode'] ?? 'walk').toString()),
    );
  }
}

/// Complete, dynamic venue map + multi-floor graph for an event.
class VenueConfig {
  const VenueConfig({
    required this.venueName,
    required this.outdoorMap,
    required this.floors,
    required this.nodes,
    required this.edges,
    required this.destinationNodeId,
    this.startNodeId,
  });

  final String venueName;
  final OutdoorMapConfig outdoorMap;
  final List<FloorPlanConfig> floors;
  final List<VenueNode> nodes;
  final List<VenueEdge> edges;
  final String destinationNodeId;
  final String? startNodeId;

  VenueNode? nodeById(String id) {
    for (final n in nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  FloorPlanConfig? floorById(String floorId) {
    for (final f in floors) {
      if (f.floorId == floorId) return f;
    }
    return null;
  }

  List<FloorPlanConfig> get sortedFloors {
    final copy = [...floors];
    copy.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<VenueNode> get roomNodes =>
      nodes.where((n) => n.kind == VenueNodeKind.room).toList();

  VenueConfig copyWith({
    String? venueName,
    OutdoorMapConfig? outdoorMap,
    List<FloorPlanConfig>? floors,
    List<VenueNode>? nodes,
    List<VenueEdge>? edges,
    String? destinationNodeId,
    String? startNodeId,
  }) {
    return VenueConfig(
      venueName: venueName ?? this.venueName,
      outdoorMap: outdoorMap ?? this.outdoorMap,
      floors: floors ?? this.floors,
      nodes: nodes ?? this.nodes,
      edges: edges ?? this.edges,
      destinationNodeId: destinationNodeId ?? this.destinationNodeId,
      startNodeId: startNodeId ?? this.startNodeId,
    );
  }

  Map<String, dynamic> toJson() => {
    'venueName': venueName,
    'outdoorMap': outdoorMap.toJson(),
    'floors': floors.map((f) => f.toJson()).toList(),
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
    'destinationNodeId': destinationNodeId,
    if (startNodeId != null) 'startNodeId': startNodeId,
  };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory VenueConfig.fromJson(Map<String, dynamic> json) {
    return VenueConfig(
      venueName: (json['venueName'] ?? 'Event Venue').toString(),
      outdoorMap: OutdoorMapConfig.fromJson(
        (json['outdoorMap'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      floors: ((json['floors'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => FloorPlanConfig.fromJson(e.cast<String, dynamic>()))
          .toList(),
      nodes: ((json['nodes'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => VenueNode.fromJson(e.cast<String, dynamic>()))
          .toList(),
      edges: ((json['edges'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => VenueEdge.fromJson(e.cast<String, dynamic>()))
          .toList(),
      destinationNodeId: (json['destinationNodeId'] ?? '').toString(),
      startNodeId: json['startNodeId'] as String?,
    );
  }

  static VenueConfig? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        if (decoded['venue'] is Map<String, dynamic>) {
          return VenueConfig.fromJson(decoded['venue'] as Map<String, dynamic>);
        }
        if (decoded.containsKey('nodes') && decoded.containsKey('edges')) {
          return VenueConfig.fromJson(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Dynamic sample campus (Main Gate -> Block A -> Floor G/1/2/3 -> Auditorium)
  /// used as a ready-to-run template that hosts can customize or replace.
  factory VenueConfig.sampleCampus({
    String destinationNodeId = 'f3_auditorium',
  }) {
    return VenueConfig(
      venueName: 'Campus Tech Park',
      startNodeId: 'main_gate',
      destinationNodeId: destinationNodeId,
      outdoorMap: const OutdoorMapConfig(
        minLat: 12.9710,
        maxLat: 12.9730,
        minLng: 77.5930,
        maxLng: 77.5955,
      ),
      floors: const [
        FloorPlanConfig(floorId: 'G', label: 'Ground Floor', sortOrder: 0),
        FloorPlanConfig(floorId: '1', label: 'Floor 1', sortOrder: 1),
        FloorPlanConfig(floorId: '2', label: 'Floor 2', sortOrder: 2),
        FloorPlanConfig(floorId: '3', label: 'Floor 3', sortOrder: 3),
      ],
      nodes: const [
        // Outdoor nodes
        VenueNode(
          id: 'main_gate',
          label: 'Main Gate',
          kind: VenueNodeKind.gate,
          floor: 'outdoor',
          x: 0.16,
          y: 0.82,
          lat: 12.97136,
          lng: 77.59340,
        ),
        VenueNode(
          id: 'plaza_mid',
          label: 'Central Plaza',
          kind: VenueNodeKind.outdoor,
          floor: 'outdoor',
          x: 0.44,
          y: 0.58,
          lat: 12.97184,
          lng: 77.59410,
        ),
        VenueNode(
          id: 'block_a_ext',
          label: 'Block A Entrance',
          kind: VenueNodeKind.entrance,
          floor: 'outdoor',
          building: 'Block A',
          x: 0.76,
          y: 0.28,
          lat: 12.97244,
          lng: 77.59490,
        ),

        // Ground Floor (G)
        VenueNode(
          id: 'g_lobby',
          label: 'Block A Lobby',
          kind: VenueNodeKind.entrance,
          floor: 'G',
          building: 'Block A',
          x: 0.20,
          y: 0.78,
        ),
        VenueNode(
          id: 'g_lift1',
          label: 'Lift 1',
          kind: VenueNodeKind.lift,
          floor: 'G',
          building: 'Block A',
          x: 0.28,
          y: 0.36,
        ),
        VenueNode(
          id: 'g_stairs',
          label: 'East Stairs',
          kind: VenueNodeKind.stairs,
          floor: 'G',
          building: 'Block A',
          x: 0.72,
          y: 0.70,
        ),
        VenueNode(
          id: 'g_helpdesk',
          label: 'Registration Desk',
          kind: VenueNodeKind.room,
          floor: 'G',
          building: 'Block A',
          x: 0.54,
          y: 0.30,
        ),

        // Floor 1
        VenueNode(
          id: 'f1_lift1',
          label: 'Lift 1',
          kind: VenueNodeKind.lift,
          floor: '1',
          building: 'Block A',
          x: 0.28,
          y: 0.36,
        ),
        VenueNode(
          id: 'f1_stairs',
          label: 'East Stairs',
          kind: VenueNodeKind.stairs,
          floor: '1',
          building: 'Block A',
          x: 0.72,
          y: 0.70,
        ),
        VenueNode(
          id: 'f1_hall',
          label: 'Workshop Room 101',
          kind: VenueNodeKind.room,
          floor: '1',
          building: 'Block A',
          x: 0.64,
          y: 0.28,
        ),

        // Floor 2
        VenueNode(
          id: 'f2_lift1',
          label: 'Lift 1',
          kind: VenueNodeKind.lift,
          floor: '2',
          building: 'Block A',
          x: 0.28,
          y: 0.36,
        ),
        VenueNode(
          id: 'f2_stairs',
          label: 'East Stairs',
          kind: VenueNodeKind.stairs,
          floor: '2',
          building: 'Block A',
          x: 0.72,
          y: 0.70,
        ),
        VenueNode(
          id: 'f2_lounge',
          label: 'Hackers Lounge 204',
          kind: VenueNodeKind.room,
          floor: '2',
          building: 'Block A',
          x: 0.52,
          y: 0.32,
        ),

        // Floor 3
        VenueNode(
          id: 'f3_lift1',
          label: 'Lift 1',
          kind: VenueNodeKind.lift,
          floor: '3',
          building: 'Block A',
          x: 0.28,
          y: 0.36,
        ),
        VenueNode(
          id: 'f3_corridor',
          label: 'North Corridor',
          kind: VenueNodeKind.corridor,
          floor: '3',
          building: 'Block A',
          x: 0.52,
          y: 0.36,
        ),
        VenueNode(
          id: 'f3_stairs',
          label: 'East Stairs',
          kind: VenueNodeKind.stairs,
          floor: '3',
          building: 'Block A',
          x: 0.72,
          y: 0.70,
        ),
        VenueNode(
          id: 'f3_auditorium',
          label: 'Main Auditorium',
          kind: VenueNodeKind.room,
          floor: '3',
          building: 'Block A',
          x: 0.76,
          y: 0.24,
        ),
      ],
      edges: const [
        // Outdoor
        VenueEdge(from: 'main_gate', to: 'plaza_mid', weight: 95),
        VenueEdge(from: 'plaza_mid', to: 'block_a_ext', weight: 105),
        VenueEdge(from: 'block_a_ext', to: 'g_lobby', weight: 8),

        // Ground floor
        VenueEdge(from: 'g_lobby', to: 'g_lift1', weight: 22),
        VenueEdge(from: 'g_lobby', to: 'g_stairs', weight: 28),
        VenueEdge(from: 'g_lift1', to: 'g_helpdesk', weight: 16),
        VenueEdge(from: 'g_stairs', to: 'g_helpdesk', weight: 24),

        // Floor 1
        VenueEdge(from: 'f1_lift1', to: 'f1_hall', weight: 24),
        VenueEdge(from: 'f1_stairs', to: 'f1_hall', weight: 22),

        // Floor 2
        VenueEdge(from: 'f2_lift1', to: 'f2_lounge', weight: 18),
        VenueEdge(from: 'f2_stairs', to: 'f2_lounge', weight: 25),

        // Floor 3
        VenueEdge(from: 'f3_lift1', to: 'f3_corridor', weight: 16),
        VenueEdge(from: 'f3_corridor', to: 'f3_auditorium', weight: 18),
        VenueEdge(from: 'f3_stairs', to: 'f3_corridor', weight: 20),
        VenueEdge(from: 'f3_stairs', to: 'f3_auditorium', weight: 24),

        // Vertical Lifts (G <-> 1 <-> 2 <-> 3)
        VenueEdge(
          from: 'g_lift1',
          to: 'f1_lift1',
          weight: 12,
          mode: VenueEdgeMode.lift,
        ),
        VenueEdge(
          from: 'f1_lift1',
          to: 'f2_lift1',
          weight: 12,
          mode: VenueEdgeMode.lift,
        ),
        VenueEdge(
          from: 'f2_lift1',
          to: 'f3_lift1',
          weight: 12,
          mode: VenueEdgeMode.lift,
        ),

        // Vertical Stairs (G <-> 1 <-> 2 <-> 3)
        VenueEdge(
          from: 'g_stairs',
          to: 'f1_stairs',
          weight: 15,
          mode: VenueEdgeMode.stairs,
        ),
        VenueEdge(
          from: 'f1_stairs',
          to: 'f2_stairs',
          weight: 15,
          mode: VenueEdgeMode.stairs,
        ),
        VenueEdge(
          from: 'f2_stairs',
          to: 'f3_stairs',
          weight: 15,
          mode: VenueEdgeMode.stairs,
        ),
      ],
    );
  }
}
