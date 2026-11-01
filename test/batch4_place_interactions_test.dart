import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_opening_status.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_share.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'daily hours include opening, exclude closing and support overnight',
    () {
      expect(
        buildingIsOpen('09:00:00', '22:00:00', DateTime(2026, 1, 1, 9)),
        isTrue,
      );
      expect(
        buildingIsOpen('09:00', '22:00', DateTime(2026, 1, 1, 22)),
        isFalse,
      );
      expect(buildingIsOpen('22:00', '02:00', DateTime(2026, 1, 2, 1)), isTrue);
      expect(
        buildingIsOpen('22:00', '02:00', DateTime(2026, 1, 2, 12)),
        isFalse,
      );
      expect(buildingIsOpen(null, '22:00', DateTime.now()), isNull);
      expect(buildingIsOpen('99:99', '22:00', DateTime.now()), isNull);
      expect(buildingIsOpen('00:00', '00:00', DateTime.now()), isNull);
    },
  );
  test(
    'native share receives real public place details without a fabricated app link',
    () async {
      const channel = MethodChannel('wayflo/place_share');
      MethodCall? received;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            received = call;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      const building = BuildingModel(
        id: 'b',
        name: 'Test Mall',
        address: 'Test address',
        latitude: 10,
        longitude: 106,
      );
      await BuildingShare.open(building);
      expect(received!.method, 'shareText');
      final args = received!.arguments as Map;
      expect(args['title'], 'Test Mall');
      expect(args['text'], contains('Test address'));
      expect(args['text'], contains('query=10.0%2C106.0'));
      const noGps = BuildingModel(
        id: 'b',
        name: 'Mall',
        address: '',
        latitude: null,
        longitude: null,
      );
      expect(BuildingShare.text(noGps), 'Mall');
    },
  );
  testWidgets(
    'gallery swipes between real photos, retains pinch zoom and pops back',
    (t) async {
      const photos = [
        BuildingPhoto('assets/images/sky_glass/facade.png'),
        BuildingPhoto('assets/images/sky_glass/coffee.png'),
      ];
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    openBuildingPhotos(context, photos, title: 'Test Mall'),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(find.text('Test Mall'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsWidgets);
      await t.drag(find.byType(PageView), const Offset(-700, 0));
      await t.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      await t.tap(find.byTooltip('Đóng ảnh'));
      await t.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
