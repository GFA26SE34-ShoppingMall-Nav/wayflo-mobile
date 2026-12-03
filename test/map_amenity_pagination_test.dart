import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/map_search_controller.dart';
import 'support/fake_search_source.dart';

void main() {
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
