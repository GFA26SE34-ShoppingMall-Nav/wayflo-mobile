import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/presentation/map_search_controller.dart';
import 'support/fake_search_source.dart';

void main() {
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
      await controller.loadMoreAmenities();
      expect(source.calls.last.page, 1);
      expect(controller.amenities.length, 6);
      expect(controller.amenities.last.floorId, 'f2');
      expect(controller.hasMoreAmenities, isFalse);
      controller.changed('ATM');
      expect(controller.amenities, isEmpty);
    },
  );
}
