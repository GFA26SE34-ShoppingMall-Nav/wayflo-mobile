import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

import 'support/fake_route_source.dart';

PoiDetail _poi(Map<String, List<List<String>>> hours) =>
    PoiDetail(poiId: 'p', name: 'Cafe', floorId: 'f1', openingHours: hours);

void main() {
  group('RouteResult', () {
    final json = {
      'from': 'Zara',
      'to': 'Haidilao',
      'arrival': 'beside',
      'distanceM': 1250.4,
      'durationS': 3700,
      'legs': [
        {
          'floorId': 'f1',
          'distanceM': 80.0,
          'coordinates': [
            [0, 0],
            [10.5, 2],
          ],
        },
      ],
      'transitions': [
        {
          'type': 'stairs',
          'fromFloorId': 'f1',
          'toFloorId': 'f2',
          'afterLeg': 0,
        },
      ],
      'steps': [
        {'kind': 'walk', 'floorId': 'f1', 'text': 'Đi 80 m', 'distanceM': 80.0},
        {
          'kind': 'vertical',
          'floorId': 'f1',
          'text': 'Dùng thang bộ lên Tầng 2',
          'rideType': 'stairs',
        },
        {'kind': 'arrive', 'floorId': 'f2', 'text': 'Đến Haidilao'},
      ],
    };

    test('reads what the backend sends', () {
      final route = RouteResult.fromJson(json);

      expect(route.endsBeside, isTrue);
      expect(route.legs.single.coordinates.last, [10.5, 2.0]);
      expect(route.transitions.single.type, 'stairs');
      expect(route.steps[1].kind, RouteStepKind.vertical);
      expect(route.steps[1].rideType, 'stairs');
      expect(route.steps.last.distanceM, isNull);
    });

    test('words the time and the distance', () {
      final route = RouteResult.fromJson(json);

      expect(route.durationLabel, '1 giờ 2 phút');
      expect(route.distanceLabel, '1.3 km');
      expect(twoFloorRoute().distanceLabel, '120 m');
      expect(twoFloorRoute().durationLabel, '4 phút');
      expect(RouteResult.fromJson({'durationS': 5}).durationLabel, '1 phút');
    });

    test('lists the floors the route goes through, in order', () {
      expect(twoFloorRoute().floorIds, ['f1', 'f2']);
    });

    test('finds the leg a walking step follows', () {
      final route = twoFloorRoute();

      expect(route.legIndexOfStep(0), 0);
      expect(route.legIndexOfStep(1), isNull);
      expect(route.legIndexOfStep(2), 1);
      expect(route.legIndexOfStep(3), isNull);
    });

    test('skips a leg too short to have a step when matching', () {
      final route = RouteResult(
        from: 'a',
        to: 'b',
        arrival: 'inside',
        distanceM: 0,
        durationS: 0,
        legs: const [
          RouteLeg(floorId: 'f1', distanceM: 0.4, coordinates: []),
          RouteLeg(floorId: 'f2', distanceM: 30, coordinates: []),
        ],
        transitions: const [],
        steps: const [
          RouteStep(kind: RouteStepKind.walk, text: 'Đi 30 m'),
          RouteStep(kind: RouteStepKind.arrive, text: 'Đến'),
        ],
      );

      expect(route.legIndexOfStep(0), 1);
    });

    test('follows the turns the backend splits a leg into', () {
      final route = RouteResult.fromJson({
        'legs': [
          {
            'floorId': 'f1',
            'distanceM': 18.0,
            'coordinates': [
              [0, 0],
              [10, 0],
              [10, 8],
            ],
          },
        ],
        'steps': [
          {
            'kind': 'walk',
            'maneuver': 'depart',
            'text': 'Ra khỏi Zara, đi 10 m',
            'legIndex': 0,
            'fromIndex': 0,
            'toIndex': 1,
            'point': [0, 0],
          },
          {
            'kind': 'walk',
            'maneuver': 'turn_left',
            'text': 'Rẽ trái tại Highlands Coffee, đi 8 m',
            'landmark': 'Highlands Coffee',
            'legIndex': 0,
            'fromIndex': 1,
            'toIndex': 2,
            'point': [10, 0],
          },
          {'kind': 'arrive', 'maneuver': 'arrive', 'text': 'Đến Haidilao'},
        ],
      });

      final turn = route.steps[1];
      expect(turn.maneuver, 'turn_left');
      expect(turn.landmark, 'Highlands Coffee');
      expect(turn.point, [10.0, 0.0]);
      expect(route.legIndexOfStep(0), 0);
      expect(route.legIndexOfStep(1), 0);
      expect(route.stepLine(0), [
        [0.0, 0.0],
        [10.0, 0.0],
      ]);
      expect(route.stepLine(1), [
        [10.0, 0.0],
        [10.0, 8.0],
      ]);
      expect(route.stepLine(2), isNull);
    });

    test('a walk without a range follows its whole leg', () {
      expect(twoFloorRoute().stepLine(0), twoFloorRoute().legs[0].coordinates);
    });
  });

  group('RouteMode', () {
    test('reads a preference; old codes as their new mode, an unknown one as the fastest', () {
      expect(RouteMode.fromPreference('ELEVATOR'), RouteMode.elevator);
      expect(RouteMode.fromPreference('escalator'), RouteMode.escalator);
      expect(RouteMode.fromPreference('ACCESSIBLE'), RouteMode.elevator);
      expect(RouteMode.fromPreference('avoid_stairs'), RouteMode.escalator);
      expect(RouteMode.fromPreference('FEWEST_TRANSFERS'), RouteMode.fastest);
      expect(RouteMode.fromPreference('WHEELCHAIR'), RouteMode.fastest);
      expect(RouteMode.fromPreference(null), RouteMode.fastest);
    });

    test('a route says which modes reach the place', () {
      final route = RouteResult.fromJson({
        'modes': [
          {'mode': 'FASTEST', 'available': true},
          {'mode': 'ESCALATOR', 'available': true},
          {'mode': 'ELEVATOR', 'available': false},
        ],
      });
      expect(route.availableModes, {RouteMode.fastest, RouteMode.escalator});
      expect(RouteResult.fromJson({}).availableModes, isNull);
    });
  });

  group('PoiDetail opening hours', () {
    final monday10 = DateTime(2026, 10, 5, 10, 0); // a Monday
    final monday23 = DateTime(2026, 10, 5, 23, 0);

    test('are open or closed by the clock', () {
      final detail = _poi({
        'monday': [
          ['09:00', '22:00'],
        ],
      });

      expect(detail.isOpenAt(monday10), isTrue);
      expect(detail.isOpenAt(monday23), isFalse);
      expect(detail.hoursTextOn(monday10), '09:00 – 22:00');
    });

    test('read three-letter names, numbers and an every-day entry', () {
      expect(
        _poi({
          'Mon': [
            ['09:00', '22:00'],
          ],
        }).isOpenAt(monday10),
        isTrue,
      );
      expect(
        _poi({
          '1': [
            ['09:00', '22:00'],
          ],
        }).isOpenAt(monday10),
        isTrue,
      );
      expect(
        _poi({
          'all': [
            ['09:00', '22:00'],
          ],
        }).isOpenAt(monday10),
        isTrue,
      );
      // A day with its own entry wins over the every-day one.
      expect(
        _poi({
          'all': [
            ['09:00', '22:00'],
          ],
          'mon': <List<String>>[],
        }).isOpenAt(monday10),
        isFalse,
      );
    });

    test('run past midnight', () {
      final bar = _poi({
        'mon': [
          ['18:00', '02:00'],
        ],
      });

      expect(bar.isOpenAt(DateTime(2026, 10, 5, 23, 30)), isTrue);
      expect(bar.isOpenAt(DateTime(2026, 10, 5, 1, 0)), isTrue);
      expect(bar.isOpenAt(DateTime(2026, 10, 5, 12, 0)), isFalse);
    });

    test('are unknown, not closed, when the owner gave none for the day', () {
      final detail = _poi({
        'tue': [
          ['09:00', '22:00'],
        ],
      });

      expect(detail.isOpenAt(monday10), isNull);
      expect(detail.hoursTextOn(monday10), '');
      expect(_poi(const {}).isOpenAt(monday10), isNull);
    });

    test('say so when a day has no period', () {
      expect(_poi({'mon': <List<String>>[]}).hoursTextOn(monday10), 'Đóng cửa');
    });

    test('are read from the JSON the backend sends', () {
      final detail = PoiDetail.fromJson({
        'poiId': 'p',
        'poiName': 'Cafe',
        'floorId': 'f1',
        'floorNumber': '2',
        'googleRating': 4.25,
        'openingHours': {
          'mon': [
            ['08:00', '17:00'],
          ],
        },
      });

      expect(detail.floorTitle, 'Tầng 2');
      expect(detail.googleRating, 4.25);
      expect(detail.isOpenAt(DateTime(2026, 10, 5, 9)), isTrue);
    });
  });
}
