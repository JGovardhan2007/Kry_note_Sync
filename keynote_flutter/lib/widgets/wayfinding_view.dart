import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:keynote_client/keynote_client.dart';

import '../core/sync_theme.dart';
import '../core/wayfinding/gps_tracker.dart';
import '../core/wayfinding/guided_wayfinding.dart';
import '../core/wayfinding/venue_graph.dart';
import '../core/wayfinding/wayfinding_planner.dart';
import 'scene_embed.dart';

/// Renders either a `data:image/...;base64,...` uploaded image or a network URL.
Widget buildWayfindingMapImage(String src) {
  final clean = src.trim();
  if (clean.isEmpty) return const SizedBox.shrink();
  if (clean.startsWith('data:image')) {
    final commaIdx = clean.indexOf(',');
    if (commaIdx > 0 && commaIdx + 1 < clean.length) {
      try {
        final b64 = clean
            .substring(commaIdx + 1)
            .replaceAll(RegExp(r'\s+'), '');
        final bytes = base64Decode(b64);
        return Image.memory(
          bytes,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (_, error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Image decode error (${bytes.length} bytes): $error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ),
        );
      } catch (e) {
        return Center(
          child: Text(
            'Base64 error: $e',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        );
      }
    }
  }
  return Image.network(
    clean,
    fit: BoxFit.contain,
    errorBuilder: (_, error, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          'Could not load image URL:\n$clean',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ),
    ),
  );
}

/// Interactive, self-planning outdoor + multi-floor indoor wayfinding view
/// driven dynamically by a [VenueConfig] stored in [Scene.body].
class WayfindingView extends StatefulWidget {
  const WayfindingView({
    super.key,
    required this.scene,
  });

  final Scene scene;

  @override
  State<WayfindingView> createState() => _WayfindingViewState();
}

class _WayfindingViewState extends State<WayfindingView> {
  late VenueConfig _config;
  late PlannedRoute _route;
  int _stepIndex = 0;
  bool _preferLift = true;

  // Live or simulated GPS state for outdoor navigation.
  StreamSubscription<GpsPosition>? _gpsSub;
  GpsPosition? _gpsPos;
  bool _usingLiveGps = false;
  Timer? _simTimer;
  double _simProgress = 0.0; // 0.0 = Main Gate, 1.0 = Entrance

  @override
  void initState() {
    super.initState();
    _initFromScene();
  }

  @override
  void didUpdateWidget(covariant WayfindingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene.id != widget.scene.id ||
        oldWidget.scene.body != widget.scene.body) {
      _initFromScene();
    }
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _simTimer?.cancel();
    super.dispose();
  }

  void _initFromScene() {
    _simTimer?.cancel();
    _gpsSub?.cancel();
    _config =
        VenueConfig.tryParse(widget.scene.body) ?? VenueConfig.sampleCampus();
    _stepIndex = 0;
    _simProgress = 0.0;
    _replan(startNodeId: _config.startNodeId);
    _startGpsIfSupported();
  }

  void _startGpsIfSupported() {
    if (!GpsTracker.isSupported) return;
    _gpsSub = GpsTracker.watchPosition().listen((pos) {
      if (!mounted) return;
      final inBounds = _isNearVenue(pos.lat, pos.lng);
      setState(() {
        _gpsPos = pos;
        _usingLiveGps = inBounds;
      });
      if (inBounds && _stepIndex < _route.steps.length) {
        final step = _route.steps[_stepIndex];
        if (step is OutdoorWalkStep &&
            step.entranceNode.lat != null &&
            step.entranceNode.lng != null) {
          final dist = OutdoorMapConfig.distanceMeters(
            pos.lat,
            pos.lng,
            step.entranceNode.lat!,
            step.entranceNode.lng!,
          );
          if (dist <= 18.0) {
            _advanceStep();
          }
        }
      }
    });
  }

  bool _isNearVenue(double lat, double lng) {
    final m = _config.outdoorMap;
    return lat >= m.minLat - 0.01 &&
        lat <= m.maxLat + 0.01 &&
        lng >= m.minLng - 0.01 &&
        lng <= m.maxLng + 0.01;
  }

  void _replan({String? startNodeId}) {
    _route = WayfindingPlanner.plan(
      config: _config,
      startNodeId: startNodeId ?? _config.startNodeId,
      preferLift: _preferLift,
    );
    _stepIndex = 0;
  }

  void _toggleLiftStairs(bool preferLift) {
    if (_preferLift == preferLift) return;
    _simTimer?.cancel();
    String? anchorNodeId;
    if (_stepIndex < _route.steps.length) {
      final currentStep = _route.steps[_stepIndex];
      if (currentStep is OutdoorWalkStep && currentStep.waypoints.isNotEmpty) {
        anchorNodeId = currentStep.waypoints.first.id;
      } else if (currentStep is FloorTransitionStep) {
        anchorNodeId =
            WayfindingPlanner.findNodeOnFloor(
              _config,
              currentStep.fromFloor.floorId,
              preferLift: preferLift,
            )?.id ??
            currentStep.viaNode.id;
      } else if (currentStep is IndoorWalkStep &&
          currentStep.waypoints.isNotEmpty) {
        anchorNodeId = currentStep.waypoints.first.id;
      }
    }
    setState(() {
      _preferLift = preferLift;
      _replan(startNodeId: anchorNodeId);
    });
  }

  void _jumpToFloor(String floorId) {
    _simTimer?.cancel();
    final entryNode = WayfindingPlanner.findNodeOnFloor(
      _config,
      floorId,
      preferLift: _preferLift,
    );
    if (entryNode == null) return;
    setState(() {
      _replan(startNodeId: entryNode.id);
    });
  }

  void _stepFloorDelta(FloorTransitionStep current, int delta) {
    final sorted = _config.sortedFloors;
    final idx = sorted.indexWhere(
      (f) => f.floorId == current.fromFloor.floorId,
    );
    if (idx < 0) return;
    final nextIdx = (idx + delta).clamp(0, sorted.length - 1);
    _jumpToFloor(sorted[nextIdx].floorId);
  }

  void _advanceStep() {
    _simTimer?.cancel();
    if (_stepIndex + 1 < _route.steps.length) {
      setState(() {
        _stepIndex++;
      });
    }
  }

  void _toggleSimulateWalk(OutdoorWalkStep step) {
    if (_simTimer?.isActive ?? false) {
      _simTimer?.cancel();
      setState(() {});
      return;
    }
    _simTimer = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _simProgress = (_simProgress + 0.04).clamp(0.0, 1.0);
        final pt = _interpolatePath(step.waypoints, _simProgress);
        _gpsPos = GpsPosition(
          lat: pt.lat ?? 0,
          lng: pt.lng ?? 0,
          isSimulated: true,
        );
      });
      if (_simProgress >= 1.0) {
        t.cancel();
        Future.delayed(const Duration(milliseconds: 350), () {
          if (mounted) _advanceStep();
        });
      }
    });
  }

  ({double x, double y, double? lat, double? lng}) _interpolatePath(
    List<VenueNode> waypoints,
    double t,
  ) {
    if (waypoints.isEmpty) return (x: 0.5, y: 0.5, lat: null, lng: null);
    if (waypoints.length == 1 || t <= 0) {
      final w = waypoints.first;
      return (x: w.x, y: w.y, lat: w.lat, lng: w.lng);
    }
    if (t >= 1) {
      final w = waypoints.last;
      return (x: w.x, y: w.y, lat: w.lat, lng: w.lng);
    }
    final scaled = t * (waypoints.length - 1);
    final idx = scaled.floor().clamp(0, waypoints.length - 2);
    final localT = scaled - idx;
    final a = waypoints[idx];
    final b = waypoints[idx + 1];
    return (
      x: a.x + (b.x - a.x) * localT,
      y: a.y + (b.y - a.y) * localT,
      lat: (a.lat != null && b.lat != null)
          ? a.lat! + (b.lat! - a.lat!) * localT
          : null,
      lng: (a.lng != null && b.lng != null)
          ? a.lng! + (b.lng! - a.lng!) * localT
          : null,
    );
  }

  String? _extractFullPageHtml(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('<')) return body;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic> &&
          decoded['html'] is String &&
          (decoded['html'] as String).trim().isNotEmpty) {
        return decoded['html'] as String;
      }
    } catch (_) {}
    final guided = GuidedWayfindingPlan.tryParse(body);
    if (guided != null &&
        guided.steps.length == 1 &&
        guided.steps.first.htmlCode.trim().isNotEmpty) {
      return guided.steps.first.htmlCode;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fullPageHtml = _extractFullPageHtml(widget.scene.body);
    if (fullPageHtml != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : (MediaQuery.sizeOf(context).height - 150).clamp(420.0, 960.0);
          return SandboxedSceneEmbed(
            html: fullPageHtml,
            height: height,
            borderRadius: 16,
          );
        },
      );
    }

    final guided = GuidedWayfindingPlan.tryParse(widget.scene.body);
    if (guided != null) {
      return _Guided3DWayfindingView(
        plan: guided,
        title: widget.scene.title,
      );
    }

    final dest = _route.destination;
    final currentStep =
        _route.steps.isNotEmpty && _stepIndex < _route.steps.length
        ? _route.steps[_stepIndex]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header: Venue + Destination + Lift/Stairs toggle
        SyncGlassCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.alt_route_rounded,
                    color: Color(0xFF5EEAD4),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.scene.title.isNotEmpty
                          ? widget.scene.title
                          : _config.venueName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Restart from entrance/gate',
                    onPressed: () => setState(() {
                      _simProgress = 0.0;
                      _gpsPos = null;
                      _replan(startNodeId: _config.startNodeId);
                    }),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white70,
                      size: 18,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              if (dest != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF5EEAD4).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(
                            0xFF5EEAD4,
                          ).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        'To: ${dest.building != null ? '${dest.building} · ' : ''}Floor ${dest.floor} · ${dest.label}',
                        style: const TextStyle(
                          color: Color(0xFF99F6E4),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '~${_route.estimatedMinutes} min',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              // Lift vs Stairs toggle
              Row(
                children: [
                  Expanded(
                    child: _ModeToggleChip(
                      icon: Icons.elevator_rounded,
                      label: 'Use Lift',
                      selected: _preferLift,
                      onTap: () => _toggleLiftStairs(true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeToggleChip(
                      icon: Icons.stairs_rounded,
                      label: 'Use Stairs',
                      selected: !_preferLift,
                      onTap: () => _toggleLiftStairs(false),
                    ),
                  ),
                ],
              ),
              if (_route.steps.isNotEmpty) ...[
                const SizedBox(height: 12),
                _StepProgressStrip(
                  steps: _route.steps,
                  activeIndex: _stepIndex,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Active Step Body
        if (!_route.isReachable || currentStep == null)
          SyncGlassCard(
            child: Column(
              children: [
                const Icon(
                  Icons.wrong_location_rounded,
                  color: Colors.amberAccent,
                  size: 32,
                ),
                const SizedBox(height: 8),
                const Text(
                  'No route found for this destination.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => setState(() => _replan()),
                  child: const Text('Reset Route'),
                ),
              ],
            ),
          )
        else if (currentStep is OutdoorWalkStep)
          _buildOutdoorStep(currentStep)
        else if (currentStep is FloorTransitionStep)
          _buildFloorTransitionStep(currentStep)
        else if (currentStep is IndoorWalkStep)
          _buildIndoorStep(currentStep)
        else if (currentStep is ArrivedStep)
          _buildArrivedStep(currentStep),
      ],
    );
  }

  Widget _buildOutdoorStep(OutdoorWalkStep step) {
    final Offset dotOffset;
    if (_usingLiveGps && _gpsPos != null) {
      final norm = _config.outdoorMap.latLngToNormalized(
        _gpsPos!.lat,
        _gpsPos!.lng,
      );
      dotOffset = Offset(norm.x, norm.y);
    } else {
      final pt = _interpolatePath(step.waypoints, _simProgress);
      dotOffset = Offset(pt.x, pt.y);
    }

    final remainingMeters = (step.distanceMeters * (1.0 - _simProgress))
        .round();
    final isSimulating = _simTimer?.isActive ?? false;

    return SyncGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SyncStatusPill(
                label: _usingLiveGps ? 'LIVE GPS' : 'OUTDOOR MAP',
                showDot: true,
                dotColor: const Color(0xFF38BDF8),
              ),
              const Spacer(),
              Text(
                '$remainingMeters m to ${step.entranceNode.label}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_config.outdoorMap.imageUrl != null &&
                      _config.outdoorMap.imageUrl!.isNotEmpty)
                    Image.network(
                      _config.outdoorMap.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  CustomPaint(
                    painter: _OutdoorMapPainter(
                      nodes: _config.nodes.where((n) => n.isOutdoor).toList(),
                      routeWaypoints: step.waypoints,
                      blueDot: dotOffset,
                      hasBackgroundImage:
                          _config.outdoorMap.imageUrl != null &&
                          _config.outdoorMap.imageUrl!.isNotEmpty,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _toggleSimulateWalk(step),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                ),
                icon: Icon(
                  isSimulating
                      ? Icons.pause_rounded
                      : Icons.directions_walk_rounded,
                  size: 18,
                ),
                label: Text(isSimulating ? 'Pause' : 'Simulate Walk'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _advanceStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: Text(
                    'Reached ${step.entranceNode.label}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFloorTransitionStep(FloorTransitionStep step) {
    final isUp = step.floorDelta >= 0;
    final floorsCount = step.floorDelta.abs();
    final viaLabel = step.mode == VenueEdgeMode.lift
        ? step.viaNode.label
        : step.viaNode.label;

    return SyncGlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF5EEAD4).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  step.mode == VenueEdgeMode.lift
                      ? Icons.elevator_rounded
                      : Icons.stairs_rounded,
                  color: const Color(0xFF5EEAD4),
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Go to ${step.toFloor.label}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Via $viaLabel · ${isUp ? 'Up' : 'Down'} $floorsCount ${floorsCount == 1 ? 'floor' : 'floors'}',
                      style: const TextStyle(
                        color: Color(0xFF99F6E4),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _advanceStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF14B8A6),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.check_circle_rounded),
            label: Text(
              'Reached ${step.toFloor.label}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 14),
          // Quick +1 / -1 Floor correction & floor picker
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Wrong floor? Adjust where you are:',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _stepFloorDelta(step, -1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        icon: const Icon(
                          Icons.arrow_downward_rounded,
                          size: 16,
                        ),
                        label: const Text('-1 Floor'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _stepFloorDelta(step, 1),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                        label: const Text('+1 Floor'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _config.sortedFloors.map((f) {
                    final isCurrent = f.floorId == step.fromFloor.floorId;
                    return ChoiceChip(
                      label: Text(f.floorId),
                      selected: isCurrent,
                      onSelected: (_) => _jumpToFloor(f.floorId),
                      selectedColor: const Color(0xFF5EEAD4),
                      labelStyle: TextStyle(
                        color: isCurrent ? Colors.black : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIndoorStep(IndoorWalkStep step) {
    final floorNodes = _config.nodes
        .where((n) => n.floor == step.floor.floorId)
        .toList();
    final floorEdges = _config.edges.where((e) {
      final a = _config.nodeById(e.from);
      final b = _config.nodeById(e.to);
      return a?.floor == step.floor.floorId && b?.floor == step.floor.floorId;
    }).toList();

    return SyncGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SyncStatusPill(
                label: step.floor.label.toUpperCase(),
                showDot: true,
                dotColor: const Color(0xFF5EEAD4),
              ),
              const Spacer(),
              Text(
                '${step.distanceMeters.round()} m to ${step.targetNode.label}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (step.floor.imageUrl != null &&
                      step.floor.imageUrl!.isNotEmpty)
                    Image.network(
                      step.floor.imageUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  CustomPaint(
                    painter: _FloorPlanPainter(
                      nodes: floorNodes,
                      edges: floorEdges,
                      routeWaypoints: step.waypoints,
                      hasBackgroundImage:
                          step.floor.imageUrl != null &&
                          step.floor.imageUrl!.isNotEmpty,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _advanceStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF14B8A6),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.flag_rounded, size: 18),
            label: Text(
              'Arrived at ${step.targetNode.label}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArrivedStep(ArrivedStep step) {
    return SyncGlassCard(
      padding: const EdgeInsets.all(22),
      borderRadius: 18,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E).withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF4ADE80),
              size: 42,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Arrived at ${step.destination.label}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${step.destination.building ?? _config.venueName} · Floor ${step.destination.floor}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              _simProgress = 0.0;
              _gpsPos = null;
              _replan(startNodeId: _config.startNodeId);
            }),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
            ),
            icon: const Icon(Icons.replay_rounded, size: 18),
            label: const Text('Navigate Again'),
          ),
        ],
      ),
    );
  }
}

class _ModeToggleChip extends StatelessWidget {
  const _ModeToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF5EEAD4).withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? const Color(0xFF5EEAD4)
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? const Color(0xFF99F6E4) : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepProgressStrip extends StatelessWidget {
  const _StepProgressStrip({
    required this.steps,
    required this.activeIndex,
  });

  final List<RouteStep> steps;
  final int activeIndex;

  String _stepLabel(RouteStep s) {
    return switch (s) {
      OutdoorWalkStep() => 'Outdoor',
      FloorTransitionStep(:final toFloor) => 'Floor ${toFloor.floorId}',
      IndoorWalkStep(:final floor) => 'Plan ${floor.floorId}',
      ArrivedStep() => 'Arrived',
    };
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: i == activeIndex
                    ? const Color(0xFF5EEAD4)
                    : i < activeIndex
                    ? const Color(0xFF22C55E).withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${i + 1}. ${_stepLabel(steps[i])}',
                style: TextStyle(
                  color: i == activeIndex ? Colors.black : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (i + 1 < steps.length)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white38,
                  size: 14,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _OutdoorMapPainter extends CustomPainter {
  _OutdoorMapPainter({
    required this.nodes,
    required this.routeWaypoints,
    required this.blueDot,
    required this.hasBackgroundImage,
  });

  final List<VenueNode> nodes;
  final List<VenueNode> routeWaypoints;
  final Offset blueDot;
  final bool hasBackgroundImage;

  @override
  void paint(Canvas canvas, Size size) {
    if (!hasBackgroundImage) {
      // Dark satellite-style campus backdrop
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF0D1B2A),
      );
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.05)
        ..strokeWidth = 1;
      for (var i = 1; i < 8; i++) {
        final x = size.width * (i / 8);
        final y = size.height * (i / 8);
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      // Subtle campus block footprint near entrances
      for (final n in nodes.where((n) => n.kind == VenueNodeKind.entrance)) {
        final p = Offset(n.x * size.width, n.y * size.height);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: p.translate(20, -14),
              width: 76,
              height: 48,
            ),
            const Radius.circular(8),
          ),
          Paint()..color = const Color(0xFF1E293B),
        );
      }
    }

    // Route polyline
    if (routeWaypoints.length >= 2) {
      final path = Path();
      for (var i = 0; i < routeWaypoints.length; i++) {
        final pt = Offset(
          routeWaypoints[i].x * size.width,
          routeWaypoints[i].y * size.height,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Node pins & labels
    for (final n in nodes) {
      final p = Offset(n.x * size.width, n.y * size.height);
      final isEntrance = n.kind == VenueNodeKind.entrance;
      canvas.drawCircle(
        p,
        isEntrance ? 7 : 5,
        Paint()
          ..color = isEntrance
              ? const Color(0xFF14B8A6)
              : const Color(0xFFF59E0B),
      );
      _drawLabel(canvas, n.label, p.translate(0, -14));
    }

    // Pulsing blue GPS dot
    final dotPx = Offset(blueDot.dx * size.width, blueDot.dy * size.height);
    canvas.drawCircle(
      dotPx,
      14,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.28),
    );
    canvas.drawCircle(dotPx, 8, Paint()..color = Colors.white);
    canvas.drawCircle(dotPx, 5.5, Paint()..color = const Color(0xFF0284C7));
  }

  void _drawLabel(Canvas canvas, String text, Offset center) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _OutdoorMapPainter oldDelegate) => true;
}

class _FloorPlanPainter extends CustomPainter {
  _FloorPlanPainter({
    required this.nodes,
    required this.edges,
    required this.routeWaypoints,
    required this.hasBackgroundImage,
  });

  final List<VenueNode> nodes;
  final List<VenueEdge> edges;
  final List<VenueNode> routeWaypoints;
  final bool hasBackgroundImage;

  @override
  void paint(Canvas canvas, Size size) {
    if (!hasBackgroundImage) {
      // Architectural blueprint backdrop
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = const Color(0xFF0B1320),
      );
      final wallRect = Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.1,
        size.width * 0.84,
        size.height * 0.8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(wallRect, const Radius.circular(10)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // Draw all corridor edges subtly
      final nodeMap = {for (final n in nodes) n.id: n};
      final edgePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..strokeWidth = 2;
      for (final e in edges) {
        final a = nodeMap[e.from];
        final b = nodeMap[e.to];
        if (a == null || b == null) continue;
        canvas.drawLine(
          Offset(a.x * size.width, a.y * size.height),
          Offset(b.x * size.width, b.y * size.height),
          edgePaint,
        );
      }
    }

    // Highlighted route path
    if (routeWaypoints.length >= 2) {
      final path = Path();
      for (var i = 0; i < routeWaypoints.length; i++) {
        final pt = Offset(
          routeWaypoints[i].x * size.width,
          routeWaypoints[i].y * size.height,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5EEAD4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Direction arrow near the end of the path
      final a = routeWaypoints[routeWaypoints.length - 2];
      final b = routeWaypoints.last;
      final pA = Offset(a.x * size.width, a.y * size.height);
      final pB = Offset(b.x * size.width, b.y * size.height);
      final angle = math.atan2(pB.dy - pA.dy, pB.dx - pA.dx);
      final mid = Offset.lerp(pA, pB, 0.65)!;
      const arrowLen = 10.0;
      final arrowPath = Path()
        ..moveTo(
          mid.dx + math.cos(angle) * arrowLen,
          mid.dy + math.sin(angle) * arrowLen,
        )
        ..lineTo(
          mid.dx + math.cos(angle + 2.4) * arrowLen,
          mid.dy + math.sin(angle + 2.4) * arrowLen,
        )
        ..lineTo(
          mid.dx + math.cos(angle - 2.4) * arrowLen,
          mid.dy + math.sin(angle - 2.4) * arrowLen,
        )
        ..close();
      canvas.drawPath(arrowPath, Paint()..color = const Color(0xFF5EEAD4));
    }

    // Nodes (rooms, lifts, stairs)
    for (final n in nodes) {
      final p = Offset(n.x * size.width, n.y * size.height);
      final color = switch (n.kind) {
        VenueNodeKind.room => const Color(0xFF4ADE80),
        VenueNodeKind.lift => const Color(0xFF38BDF8),
        VenueNodeKind.stairs => const Color(0xFFFBBF24),
        _ => Colors.white70,
      };
      canvas.drawCircle(
        p,
        n.kind == VenueNodeKind.room ? 8 : 6,
        Paint()..color = color,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: n.label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p.translate(-tp.width / 2, -18));
    }
  }

  @override
  bool shouldRepaint(covariant _FloorPlanPainter oldDelegate) => true;
}

class _Guided3DWayfindingView extends StatefulWidget {
  const _Guided3DWayfindingView({
    required this.plan,
    required this.title,
  });

  final GuidedWayfindingPlan plan;
  final String title;

  @override
  State<_Guided3DWayfindingView> createState() =>
      _Guided3DWayfindingViewState();
}

class _Guided3DWayfindingViewState extends State<_Guided3DWayfindingView>
    with SingleTickerProviderStateMixin {
  int _stepIdx = 0;
  bool _reachedDestination = false;
  bool _is3dMode = false;
  double _tiltX = 0.0;
  double _yawZ = 0.0;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant _Guided3DWayfindingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) {
      _stepIdx = 0;
      _reachedDestination = false;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_stepIdx + 1 < widget.plan.steps.length) {
      setState(() => _stepIdx++);
    } else {
      setState(() => _reachedDestination = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reachedDestination) {
      return SyncGlassCard(
        padding: const EdgeInsets.all(24),
        borderRadius: 22,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF4ADE80).withValues(alpha: 0.2),
                border: Border.all(color: const Color(0xFF4ADE80), width: 2),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF4ADE80),
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.plan.destinationMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _stepIdx = 0;
                _reachedDestination = false;
              }),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Restart Navigation'),
            ),
          ],
        ),
      );
    }

    final step = widget.plan.steps[_stepIdx];
    final total = widget.plan.steps.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SyncGlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          borderRadius: 18,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STEP ${_stepIdx + 1} OF $total',
                      style: const TextStyle(
                        color: Color(0xFF5EEAD4),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              ChoiceChip(
                selected: _is3dMode,
                label: Text(_is3dMode ? '2.5D' : 'Top'),
                selectedColor: const Color(0xFF5EEAD4),
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                labelStyle: TextStyle(
                  color: _is3dMode ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
                onSelected: (v) => setState(() {
                  _is3dMode = v;
                  _tiltX = v ? 0.62 : 0.0;
                  _yawZ = v ? -0.14 : 0.0;
                }),
              ),
            ],
          ),
        ),
        if (step.htmlCode.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: KeyedSubtree(
              key: ValueKey('guided_html_$_stepIdx'),
              child: SandboxedSceneEmbed(
                html: step.htmlCode,
                height: 300,
              ),
            ),
          ),
        ] else if (step.imageUrl.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: KeyedSubtree(
              key: ValueKey('guided_step_$_stepIdx'),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A0E18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Stack(
                    children: [
                      GestureDetector(
                        onPanUpdate: _is3dMode
                            ? (d) {
                                setState(() {
                                  _yawZ = (_yawZ + d.delta.dx * 0.006).clamp(
                                    -0.9,
                                    0.9,
                                  );
                                  _tiltX = (_tiltX - d.delta.dy * 0.005).clamp(
                                    0.0,
                                    0.95,
                                  );
                                });
                              }
                            : null,
                        child: InteractiveViewer(
                          minScale: 0.85,
                          maxScale: 3.5,
                          child: Center(
                            child: AnimatedBuilder(
                              animation: _pulseCtrl,
                              builder: (context, _) {
                                final matrix = Matrix4.identity()
                                  ..setEntry(3, 2, 0.0012);
                                if (_is3dMode) {
                                  matrix
                                    ..rotateX(_tiltX)
                                    ..rotateZ(_yawZ);
                                }
                                return Transform(
                                  alignment: Alignment.center,
                                  transform: matrix,
                                  child: Container(
                                    width: _is3dMode ? 280 : double.infinity,
                                    height: _is3dMode ? 200 : 260,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: const Color(0xFF131A2C),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFF5EEAD4,
                                          ).withValues(alpha: 0.18),
                                          blurRadius: 24,
                                          offset: const Offset(0, 12),
                                        ),
                                      ],
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          if (step.imageUrl.trim().isNotEmpty)
                                            buildWayfindingMapImage(
                                              step.imageUrl,
                                            ),
                                          CustomPaint(
                                            painter: _GuidedPathPainter(
                                              points: step.points,
                                              progress: _pulseCtrl.value,
                                              showGrid: step.imageUrl
                                                  .trim()
                                                  .isEmpty,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _is3dMode
                                ? 'Drag to tilt/rotate 3D • Pinch to zoom'
                                : 'Pinch to zoom',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SyncGlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                step.instruction.isNotEmpty
                    ? step.instruction
                    : 'Follow the highlighted path to continue.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _nextStep,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF5EEAD4),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  step.buttonLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuidedPathPainter extends CustomPainter {
  const _GuidedPathPainter({
    required this.points,
    required this.progress,
    required this.showGrid,
  });

  final List<PathPoint> points;
  final double progress;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    if (showGrid) {
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 1;
      for (var i = 1; i < 6; i++) {
        final x = size.width * (i / 6);
        final y = size.height * (i / 6);
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    if (points.isEmpty) return;

    final offsets = points
        .map((p) => Offset(p.x * size.width, p.y * size.height))
        .toList();

    if (offsets.length >= 2) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (var i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.28)
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF5EEAD4)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // Moving beacon along the path.
      final metrics = path.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final totalLen = metrics.fold<double>(0, (s, m) => s + m.length);
        var dist = totalLen * progress;
        for (final m in metrics) {
          if (dist <= m.length) {
            final tangent = m.getTangentForOffset(dist);
            if (tangent != null) {
              canvas.drawCircle(
                tangent.position,
                7,
                Paint()..color = Colors.white,
              );
              canvas.drawCircle(
                tangent.position,
                12,
                Paint()
                  ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.35),
              );
            }
            break;
          }
          dist -= m.length;
        }
      }
    }

    // Start & End markers.
    canvas.drawCircle(
      offsets.first,
      7,
      Paint()..color = const Color(0xFF38BDF8),
    );
    canvas.drawCircle(
      offsets.last,
      8,
      Paint()..color = const Color(0xFF4ADE80),
    );
  }

  @override
  bool shouldRepaint(covariant _GuidedPathPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.points != points;
}
