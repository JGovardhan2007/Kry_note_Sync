import 'dart:convert';

import 'package:test/test.dart';
import 'package:keynote/core/wayfinding/venue_graph.dart';
import 'package:keynote/core/wayfinding/wayfinding_planner.dart';

void main() {
  group('WayfindingPlanner', () {
    test('plans outdoor -> lift -> floor 3 indoor route by default', () {
      final config = VenueConfig.sampleCampus();
      final route = WayfindingPlanner.plan(config: config, preferLift: true);

      expect(route.isReachable, isTrue);
      expect(route.destination?.id, 'f3_auditorium');
      expect(route.steps.length, 5);
      expect(route.steps[0], isA<OutdoorWalkStep>());
      expect(route.steps[1], isA<IndoorWalkStep>()); // Ground lobby -> Lift 1
      expect(route.steps[2], isA<FloorTransitionStep>());
      expect(
        route.steps[3],
        isA<IndoorWalkStep>(),
      ); // Floor 3 Lift 1 -> Auditorium
      expect(route.steps[4], isA<ArrivedStep>());

      final transition = route.steps[2] as FloorTransitionStep;
      expect(transition.fromFloor.floorId, 'G');
      expect(transition.toFloor.floorId, '3');
      expect(transition.mode, VenueEdgeMode.lift);
      expect(transition.floorDelta, 3);
    });

    test('switches to stairs when preferLift is false', () {
      final config = VenueConfig.sampleCampus();
      final route = WayfindingPlanner.plan(config: config, preferLift: false);

      expect(route.isReachable, isTrue);
      final transition = route.steps.whereType<FloorTransitionStep>().first;
      expect(transition.mode, VenueEdgeMode.stairs);
      expect(transition.viaNode.label, 'East Stairs');
    });

    test(
      'replans immediately when attendee jumps to Floor 2 (wrong floor)',
      () {
        final config = VenueConfig.sampleCampus();
        final floor2Node = WayfindingPlanner.findNodeOnFloor(
          config,
          '2',
          preferLift: true,
        );
        expect(floor2Node, isNotNull);

        final route = WayfindingPlanner.plan(
          config: config,
          startNodeId: floor2Node!.id,
          preferLift: true,
        );

        expect(route.isReachable, isTrue);
        final transition = route.steps.whereType<FloorTransitionStep>().first;
        expect(transition.fromFloor.floorId, '2');
        expect(transition.toFloor.floorId, '3');
        expect(transition.floorDelta, 1);
      },
    );

    test('parses arbitrary custom venue JSON dynamically', () {
      final customJson = jsonEncode({
        'venueName': 'Hackathon Annex',
        'startNodeId': 'gate_west',
        'destinationNodeId': 'room_b202',
        'outdoorMap': {
          'minLat': 10.0,
          'maxLat': 10.01,
          'minLng': 20.0,
          'maxLng': 20.01,
        },
        'floors': [
          {'floorId': '1', 'label': 'Floor 1', 'sortOrder': 1},
          {'floorId': '2', 'label': 'Floor 2', 'sortOrder': 2},
        ],
        'nodes': [
          {
            'id': 'gate_west',
            'label': 'West Gate',
            'kind': 'gate',
            'floor': 'outdoor',
            'x': 0.1,
            'y': 0.8,
            'lat': 10.001,
            'lng': 20.001,
          },
          {
            'id': 'b_entry',
            'label': 'Block B Entry',
            'kind': 'entrance',
            'floor': 'outdoor',
            'x': 0.6,
            'y': 0.4,
            'lat': 10.006,
            'lng': 20.006,
          },
          {
            'id': 'f1_lift',
            'label': 'Lift B',
            'kind': 'lift',
            'floor': '1',
            'x': 0.3,
            'y': 0.5,
          },
          {
            'id': 'f2_lift',
            'label': 'Lift B',
            'kind': 'lift',
            'floor': '2',
            'x': 0.3,
            'y': 0.5,
          },
          {
            'id': 'room_b202',
            'label': 'Room B202',
            'kind': 'room',
            'floor': '2',
            'x': 0.8,
            'y': 0.3,
          },
        ],
        'edges': [
          {'from': 'gate_west', 'to': 'b_entry', 'weight': 60, 'mode': 'walk'},
          {'from': 'b_entry', 'to': 'f1_lift', 'weight': 10, 'mode': 'walk'},
          {'from': 'f1_lift', 'to': 'f2_lift', 'weight': 10, 'mode': 'lift'},
          {'from': 'f2_lift', 'to': 'room_b202', 'weight': 20, 'mode': 'walk'},
        ],
      });

      final parsed = VenueConfig.tryParse(customJson);
      expect(parsed, isNotNull);
      final route = WayfindingPlanner.plan(config: parsed!, preferLift: true);

      expect(route.isReachable, isTrue);
      expect(route.destination?.label, 'Room B202');
      expect(route.steps.first, isA<OutdoorWalkStep>());
      expect(
        route.steps.whereType<FloorTransitionStep>().single.toFloor.floorId,
        '2',
      );
    });
  });
}
