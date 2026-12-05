import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/map_search_controller.dart';
import 'support/fake_search_source.dart';

void main() {
  test(
    'group counts wait for all utility pages even without a floor filter',
    () async {
      final source = FakeSearchSource(
        respond: (call) async => SearchResult(
          query: call.query,
          sections: [
            SearchSection(SearchResultType.amenity, 2, [
              SearchItem(
                type: SearchResultType.amenity,
                id: 'stop-${call.page}',
                name: 'Lift',
                amenity: 'ELEVATOR',
                floorId: 'f${call.page}',
              ),
            ]),
          ],
        ),
      );
      final controller = MapSearchController(
        buildingId: 'b',
        source: source,
        completeUtilities: true,
      );
      addTearDown(controller.dispose);
      controller.changed('thang');
      controller.submit();
      await Future<void>.delayed(Duration.zero);
      expect(source.calls.map((c) => c.page), [0, 1]);
      expect(controller.amenities.length, 2);
      expect(controller.utilitiesComplete, isTrue);
    },
  );

  test(
    'repeated page does not silently turn partial counts into complete counts',
    () async {
      final source = FakeSearchSource(
        respond: (call) async => SearchResult(
          query: call.query,
          sections: [
            const SearchSection(SearchResultType.amenity, 2, [
              SearchItem(
                type: SearchResultType.amenity,
                id: 'same',
                name: 'WC',
              ),
            ]),
          ],
        ),
      );
      final controller = MapSearchController(
        buildingId: 'b',
        source: source,
        completeUtilities: true,
      );
      addTearDown(controller.dispose);
      controller.changed('WC');
      controller.submit();
      await Future<void>.delayed(Duration.zero);
      expect(controller.utilitiesComplete, isFalse);
      expect(controller.error, isNotNull);
      expect(source.calls.length, 2);
    },
  );

  test(
    'kiosk label requests KIOSK and keeps its real endpoint across pages',
    () async {
      final source = FakeSearchSource(
        respond: (call) async => SearchResult.fromJson({
          'query': call.query,
          'sections': [
            {
              'type': 'KIOSK',
              'total': 2,
              'items': [
                {
                  'id': 'k-${call.page}',
                  'name': 'Kiosk',
                  'spaceId': 's-${call.page}',
                  'floorId': call.page == 0 ? 'f1' : 'f2',
                },
              ],
            },
          ],
        }),
      );
      final controller = MapSearchController(buildingId: 'b', source: source);
      addTearDown(controller.dispose);
      controller.changed('thiet bi kiosk');
      controller.submit();
      await Future<void>.delayed(Duration.zero);
      expect(source.calls.single.query, 'kiosk');
      expect(source.calls.single.types, contains(SearchResultType.kiosk));
      expect(controller.amenities.single.type, SearchResultType.kiosk);
      expect(controller.amenityTotal, 2);
      controller.filterAmenitiesByFloor('f2');
      await Future<void>.delayed(Duration.zero);
      expect(controller.amenities.single.spaceId, 's-1');
      expect(controller.hasMoreAmenities, isFalse);
    },
  );

  test('a failed filtered page keeps data and retries the same page', () async {
    var fail = true;
    final source = FakeSearchSource(
      respond: (call) async {
        if (call.page == 1 && fail) throw StateError('offline');
        return SearchResult(
          query: call.query,
          sections: [
            SearchSection(SearchResultType.amenity, 2, [
              SearchItem(
                type: SearchResultType.amenity,
                id: 'room-${call.page}',
                name: 'Nhà vệ sinh',
                floorId: call.page == 0 ? 'f1' : 'f2',
              ),
            ]),
          ],
        );
      },
    );
    final controller = MapSearchController(buildingId: 'b', source: source);
    addTearDown(controller.dispose);
    controller.filterAmenitiesByFloor('f2');
    controller.changed('WC');
    controller.submit();
    await Future<void>.delayed(Duration.zero);
    expect(controller.error, isNotNull);
    expect(controller.amenities, isEmpty);
    fail = false;
    await controller.retryAmenities();
    expect(source.calls.last.page, 1);
    expect(controller.error, isNull);
    expect(controller.amenities.single.id, 'room-1');
    controller.filterAmenitiesByFloor(null);
    expect(controller.amenities.length, 2);
  });
  test(
    'loads later floors without merging distinct rooms that share a name',
    () async {
      final source = FakeSearchSource(
        respond: (call) async => SearchResult(
          query: call.query,
          sections: [
            SearchSection(
              SearchResultType.amenity,
              6,
              List.generate(
                call.page == 0 ? 5 : 1,
                (i) => SearchItem(
                  type: SearchResultType.amenity,
                  id: '${call.page}-$i',
                  spaceId: '${call.page}-$i',
                  name: 'Nhà vệ sinh',
                  floorId: call.page == 0 ? 'f1' : 'f2',
                  floorName: call.page == 0 ? 'Tầng 1' : 'Tầng 2',
                  amenity: 'RESTROOM',
                ),
              ),
            ),
          ],
        ),
      );
      final controller = MapSearchController(
        buildingId: 'building',
        source: source,
      );
      addTearDown(controller.dispose);
      controller.changed('nhà vệ sinh');
      controller.submit();
      await Future<void>.delayed(Duration.zero);
      expect(controller.amenities.length, 5);
      expect(controller.amenityTotal, 6);
      expect(controller.hasMoreAmenities, isTrue);
      controller.filterAmenitiesByFloor('f2');
      await Future<void>.delayed(Duration.zero);
      expect(source.calls.last.page, 1);
      expect(controller.amenities.length, 1);
      expect(controller.amenityTotal, 1);
      expect(controller.amenities.last.floorId, 'f2');
      expect(controller.hasMoreAmenities, isFalse);
      controller.filterAmenitiesByFloor(null);
      expect(controller.amenities.length, 6);
      controller.changed('ATM');
      expect(controller.amenities, isEmpty);
    },
  );
}
