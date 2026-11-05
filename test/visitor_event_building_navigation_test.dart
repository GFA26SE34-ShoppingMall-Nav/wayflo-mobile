import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_building_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';

void main() {
  final building = BuildingModel(
    id: 'building-1',
    name: 'WayFlo Demo Mall',
    address: 'TP. Hồ Chí Minh',
    latitude: null,
    longitude: null,
  );

  test('a building-level event resolves to canonical building detail', () {
    final destination = eventBuildingDetailsDestination(building);

    expect(destination, isA<BuildingDetailsPage>());
    expect((destination as BuildingDetailsPage).backLabel, 'Quay lại sự kiện');
  });

  test('an assistant building resolves to canonical building detail', () {
    final destination = assistantBuildingDetailsDestination(building);

    expect(destination, isA<BuildingDetailsPage>());
    expect((destination as BuildingDetailsPage).backLabel, 'Quay lại trợ lý');
  });

  test('a search POI resolves to canonical POI detail, not indoor map', () {
    const poi = VisitorPoi(
      id: 'poi-1',
      name: 'Starbucks',
      buildingId: 'building-1',
      buildingName: 'WayFlo Demo Mall',
      spaceId: 'space-1',
      placed: true,
    );
    final destination = searchPoiDetailsDestination(poi, [building]);

    expect(destination, isA<VisitorPoiDetailPage>());
    final page = destination as VisitorPoiDetailPage;
    expect(page.poi.id, 'poi-1');
    expect(page.building?.id, 'building-1');
  });
}
