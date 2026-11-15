import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/nearby_building_card.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'nearby card opens details and saves separately $width/$scale',
        (t) async {
          t.view.physicalSize = Size(width, 844);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          var opened = 0;
          var saved = 0;
          await t.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: NearbyBuildingCard(
                    building: const BuildingModel(
                      id: 'b',
                      name: 'WayFlo Mall',
                      address:
                          '12 Đường Song Hành, Phường An Phú, TP. Thủ Đức, TP. Hồ Chí Minh',
                      latitude: 10,
                      longitude: 106,
                    ),
                    distance: '6.8 km',
                    saved: false,
                    onTap: () => opened++,
                    onSaved: () => saved++,
                  ),
                ),
              ),
            ),
          );
          await t.tap(find.text('WayFlo Mall'));
          expect(opened, 1);
          await t.tap(find.byIcon(Icons.apartment_rounded));
          expect(opened, 2);
          await t.tap(find.byTooltip('Lưu tòa nhà'));
          expect(saved, 1);
          expect(opened, 2);
          expect(find.text('Xem 3D'), findsNothing);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
