import 'dart:collection';
import 'dart:math' as math;

import 'venue_graph.dart';

/// Base class for a single actionable segment of a multi-floor route.
sealed class RouteStep {
  const RouteStep();
}

/// Outdoor GPS walk from current position / gate to a building entrance.
class OutdoorWalkStep extends RouteStep {
  const OutdoorWalkStep({
    required this.waypoints,
    required this.entranceNode,
    required this.distanceMeters,
  });

  final List<VenueNode> waypoints;
  final VenueNode entranceNode;
  final double distanceMeters;
}

/// Vertical floor change via Lift or Stairs.
class FloorTransitionStep extends RouteStep {
  const FloorTransitionStep({
    required this.fromFloor,
    required this.toFloor,
    required this.viaNode,
    required this.targetFloorNode,
    required this.mode,
    required this.floorDelta,
  });

  final FloorPlanConfig fromFloor;
  final FloorPlanConfig toFloor;
  final VenueNode viaNode;
  final VenueNode targetFloorNode;
  final VenueEdgeMode mode;
  final int floorDelta;
}

/// Indoor walk along a single floor plan to a room or next lift/stairs.
class IndoorWalkStep extends RouteStep {
  const IndoorWalkStep({
    required this.floor,
    required this.waypoints,
    required this.targetNode,
    required this.distanceMeters,
  });

  final FloorPlanConfig floor;
  final List<VenueNode> waypoints;
  final VenueNode targetNode;
  final double distanceMeters;
}

/// Final arrival at the destination room.
class ArrivedStep extends RouteStep {
  const ArrivedStep({required this.destination});

  final VenueNode destination;
}

/// Full computed route from current position to the event destination.
class PlannedRoute {
  const PlannedRoute({
    required this.steps,
    required this.nodePath,
    required this.totalDistanceMeters,
    required this.destination,
    required this.isReachable,
  });

  final List<RouteStep> steps;
  final List<VenueNode> nodePath;
  final double totalDistanceMeters;
  final VenueNode? destination;
  final bool isReachable;

  int get estimatedMinutes => math.max(1, (totalDistanceMeters / 70.0).ceil());
}

/// Dynamic multi-floor pathfinder using Dijkstra's algorithm over [VenueConfig].
class WayfindingPlanner {
  /// Plans a route from [startNodeId] (or nearest outdoor node to [gpsLat]/[gpsLng])
  /// to [VenueConfig.destinationNodeId], respecting [preferLift].
  static PlannedRoute plan({
    required VenueConfig config,
    String? startNodeId,
    double? gpsLat,
    double? gpsLng,
    bool preferLift = true,
  }) {
    final destination = config.nodeById(config.destinationNodeId);
    if (destination == null) {
      return const PlannedRoute(
        steps: [],
        nodePath: [],
        totalDistanceMeters: 0,
        destination: null,
        isReachable: false,
      );
    }

    var resolvedStartId = startNodeId;
    if (resolvedStartId == null && gpsLat != null && gpsLng != null) {
      resolvedStartId = nearestOutdoorNodeId(config, gpsLat, gpsLng);
    }
    resolvedStartId ??= config.startNodeId;
    resolvedStartId ??= config.nodes.isNotEmpty ? config.nodes.first.id : null;

    if (resolvedStartId == null || config.nodeById(resolvedStartId) == null) {
      return PlannedRoute(
        steps: [],
        nodePath: [],
        totalDistanceMeters: 0,
        destination: destination,
        isReachable: false,
      );
    }

    if (resolvedStartId == destination.id) {
      return PlannedRoute(
        steps: [ArrivedStep(destination: destination)],
        nodePath: [destination],
        totalDistanceMeters: 0,
        destination: destination,
        isReachable: true,
      );
    }

    final adjacency =
        <String, List<({String to, double cost, VenueEdge edge})>>{};
    for (final edge in config.edges) {
      final cost = _edgeCost(edge, preferLift: preferLift);
      adjacency.putIfAbsent(edge.from, () => []).add((
        to: edge.to,
        cost: cost,
        edge: edge,
      ));
      adjacency.putIfAbsent(edge.to, () => []).add((
        to: edge.from,
        cost: cost,
        edge: edge,
      ));
    }

    final dist = <String, double>{resolvedStartId: 0.0};
    final prev = <String, String>{};
    final prevEdge = <String, VenueEdge>{};
    final visited = <String>{};
    final queue = SplayTreeSet<(double, String)>((a, b) {
      final cmp = a.$1.compareTo(b.$1);
      return cmp != 0 ? cmp : a.$2.compareTo(b.$2);
    });
    queue.add((0.0, resolvedStartId));

    while (queue.isNotEmpty) {
      final current = queue.first;
      queue.remove(current);
      final u = current.$2;
      if (!visited.add(u)) continue;
      if (u == destination.id) break;

      for (final next in adjacency[u] ?? const []) {
        if (visited.contains(next.to)) continue;
        final alt = dist[u]! + next.cost;
        if (alt < (dist[next.to] ?? double.infinity)) {
          dist[next.to] = alt;
          prev[next.to] = u;
          prevEdge[next.to] = next.edge;
          queue.add((alt, next.to));
        }
      }
    }

    if (!dist.containsKey(destination.id)) {
      return PlannedRoute(
        steps: [],
        nodePath: [],
        totalDistanceMeters: 0,
        destination: destination,
        isReachable: false,
      );
    }

    // Reconstruct node path and actual physical distance.
    final pathIds = <String>[];
    var cursor = destination.id;
    var totalMeters = 0.0;
    while (true) {
      pathIds.add(cursor);
      final p = prev[cursor];
      if (p == null) break;
      totalMeters += prevEdge[cursor]?.weight ?? 0.0;
      cursor = p;
    }
    final nodePath = pathIds.reversed
        .map((id) => config.nodeById(id)!)
        .toList();

    final steps = _segmentPath(config, nodePath);
    return PlannedRoute(
      steps: steps,
      nodePath: nodePath,
      totalDistanceMeters: totalMeters,
      destination: destination,
      isReachable: true,
    );
  }

  /// Finds the nearest outdoor/gate/entrance node to a GPS coordinate.
  static String? nearestOutdoorNodeId(
    VenueConfig config,
    double lat,
    double lng,
  ) {
    VenueNode? best;
    var bestDist = double.infinity;
    for (final node in config.nodes) {
      if (!node.isOutdoor || node.lat == null || node.lng == null) continue;
      final d = OutdoorMapConfig.distanceMeters(lat, lng, node.lat!, node.lng!);
      if (d < bestDist) {
        bestDist = d;
        best = node;
      }
    }
    return best?.id;
  }

  /// Finds the best entry node on [floorId] when a user changes floor manually
  /// (e.g., `+1 Floor` / `-1 Floor` / `Wrong floor?`), preferring Lift or Stairs.
  static VenueNode? findNodeOnFloor(
    VenueConfig config,
    String floorId, {
    bool preferLift = true,
  }) {
    final floorNodes = config.nodes.where((n) => n.floor == floorId).toList();
    if (floorNodes.isEmpty) return null;

    final primaryKind = preferLift ? VenueNodeKind.lift : VenueNodeKind.stairs;
    for (final n in floorNodes) {
      if (n.kind == primaryKind) return n;
    }
    final secondaryKind = preferLift
        ? VenueNodeKind.stairs
        : VenueNodeKind.lift;
    for (final n in floorNodes) {
      if (n.kind == secondaryKind) return n;
    }
    for (final n in floorNodes) {
      if (n.kind == VenueNodeKind.entrance) return n;
    }
    return floorNodes.first;
  }

  static double _edgeCost(VenueEdge edge, {required bool preferLift}) {
    if (edge.mode == VenueEdgeMode.lift) {
      return preferLift ? edge.weight : edge.weight + 2500.0;
    }
    if (edge.mode == VenueEdgeMode.stairs) {
      return preferLift ? edge.weight + 2500.0 : edge.weight;
    }
    return edge.weight;
  }

  static List<RouteStep> _segmentPath(
    VenueConfig config,
    List<VenueNode> path,
  ) {
    if (path.isEmpty) return const [];
    final steps = <RouteStep>[];

    var i = 0;
    while (i < path.length) {
      final current = path[i];

      // 1. Outdoor segment
      if (current.isOutdoor) {
        final outdoorNodes = <VenueNode>[current];
        var j = i + 1;
        while (j < path.length && path[j].isOutdoor) {
          outdoorNodes.add(path[j]);
          j++;
        }
        // Only emit an outdoor walk if there is a meaningful outdoor segment
        // (more than 1 node or starts at gate/outdoor).
        if (outdoorNodes.length > 1 ||
            current.kind == VenueNodeKind.gate ||
            current.kind == VenueNodeKind.outdoor) {
          steps.add(
            OutdoorWalkStep(
              waypoints: outdoorNodes,
              entranceNode: outdoorNodes.last,
              distanceMeters: _sumSegmentWeight(config, outdoorNodes),
            ),
          );
        }
        i = j;
        continue;
      }

      // 2. Indoor segment on a single floor
      final floorId = current.floor;
      final floorConfig =
          config.floorById(floorId) ??
          FloorPlanConfig(
            floorId: floorId,
            label: 'Floor $floorId',
            sortOrder: 0,
          );
      final indoorNodes = <VenueNode>[current];
      var j = i + 1;
      while (j < path.length && path[j].floor == floorId) {
        indoorNodes.add(path[j]);
        j++;
      }

      if (indoorNodes.length > 1) {
        steps.add(
          IndoorWalkStep(
            floor: floorConfig,
            waypoints: indoorNodes,
            targetNode: indoorNodes.last,
            distanceMeters: _sumSegmentWeight(config, indoorNodes),
          ),
        );
      }

      // 3. Check if next node is on a different indoor floor -> collapse consecutive
      // vertical transitions (e.g. G -> 1 -> 2 -> 3 via Lift 1) into one clean
      // "Go to Floor 3 via Lift 1" step!
      if (j < path.length && !path[j].isOutdoor && path[j].floor != floorId) {
        final startVerticalNode = path[j - 1];
        final startFloor = floorConfig;
        var k = j;
        final mode = startVerticalNode.kind == VenueNodeKind.stairs
            ? VenueEdgeMode.stairs
            : VenueEdgeMode.lift;

        // Advance through consecutive vertical nodes of the same mode.
        while (k + 1 < path.length &&
            !path[k + 1].isOutdoor &&
            path[k + 1].floor != path[k].floor &&
            (path[k].kind == VenueNodeKind.lift ||
                path[k].kind == VenueNodeKind.stairs)) {
          k++;
        }

        final targetNode = path[k];
        final targetFloor =
            config.floorById(targetNode.floor) ??
            FloorPlanConfig(
              floorId: targetNode.floor,
              label: 'Floor ${targetNode.floor}',
              sortOrder: startFloor.sortOrder + 1,
            );
        steps.add(
          FloorTransitionStep(
            fromFloor: startFloor,
            toFloor: targetFloor,
            viaNode: startVerticalNode,
            targetFloorNode: targetNode,
            mode: mode,
            floorDelta: targetFloor.sortOrder - startFloor.sortOrder,
          ),
        );
        i = k;
        continue;
      }

      i = j;
    }

    steps.add(ArrivedStep(destination: path.last));
    return steps;
  }

  static double _sumSegmentWeight(VenueConfig config, List<VenueNode> segment) {
    var total = 0.0;
    for (var i = 0; i + 1 < segment.length; i++) {
      final a = segment[i].id;
      final b = segment[i + 1].id;
      final edge = config.edges.firstWhere(
        (e) => (e.from == a && e.to == b) || (e.from == b && e.to == a),
        orElse: () => VenueEdge(from: a, to: b, weight: 10),
      );
      total += edge.weight;
    }
    return total;
  }
}
