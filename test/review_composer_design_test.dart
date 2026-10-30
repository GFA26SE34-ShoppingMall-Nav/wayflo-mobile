import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'visitor_reviews_flow_test.dart' show FakeReviews;

final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aDogAAAAASUVORK5CYII=',
);

void main() {
  testWidgets('tap outside comment dismisses keyboard without losing text', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: VisitorReviewComposerPage(
          buildingId: 'b',
          placeName: 'Mall',
          initialRating: 5,
          source: FakeReviews(),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Nhận xét đang viết');
    await t.pump();
    expect(t.testTextInput.isVisible, isTrue);
    await t.tap(find.text('Nhận xét'));
    await t.pumpAndSettle();
    expect(t.testTextInput.isVisible, isFalse);
    expect(find.text('Nhận xét đang viết'), findsOneWidget);
  });
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final scale in [1.0, 1.6]) {
    testWidgets('compact writer stays usable with photos and keyboard $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = FakeReviews();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const ValueKey('writer-preview'),
            child: VisitorReviewComposerPage(
              buildingId: 'b',
              placeName: 'Wayflo Demo Mall',
              initialRating: 4,
              source: source,
              photoPicker: () async => [XFile.fromData(png, name: 'photo.png')],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('4 sao · Hài lòng'), findsOneWidget);
      expect(find.byType(VisitorFlowCard), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Wayflo Demo Mall'),
          matching: find.byType(VisitorFlowCard),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.byTooltip('1 sao'),
          matching: find.byType(VisitorFlowCard),
        ),
        findsNothing,
      );
      if (const bool.fromEnvironment('REVIEW_COMPOSER_PREVIEW') && scale == 1) {
        final context = t.element(find.byType(VisitorReviewComposerPage));
        await t.runAsync(
          () => precacheImage(
            const AssetImage(
              'assets/backgrounds/entry/app-soft-blue-portrait.png',
            ),
            context,
          ),
        );
        await t.pumpAndSettle();
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('writer-preview')),
        );
        await t.runAsync(() async {
          final capture = await boundary.toImage(pixelRatio: 2);
          final bytes = await capture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File('build/review-composer-preview.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          capture.dispose();
        });
      }
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('add-review-photos')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Thêm ảnh'));
      await t.pumpAndSettle();
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 1'), findsOneWidget);
      await t.ensureVisible(find.byTooltip('Bỏ ảnh 1'));
      await t.tap(find.byTooltip('Bỏ ảnh 1'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 1'), findsNothing);
      await t.ensureVisible(find.text('Thêm ảnh'));
      await t.tap(find.text('Thêm ảnh'));
      await t.pumpAndSettle();
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byType(TextField));
      await t.enterText(find.byType(TextField), 'Không gian sạch sẽ');
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Gửi đánh giá'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.text('Gửi đánh giá'));
      await t.pumpAndSettle();
      expect(source.submitted?.photos.single, orderedEquals(png));
      expect(source.submitted?.content, 'Không gian sạch sẽ');
      expect(t.takeException(), isNull);
      t.view.resetViewInsets();
    });
  }

  testWidgets(
    'camera capture attaches a photo and limits are hidden initially',
    (t) async {
      var captures = 0;
      await t.pumpWidget(
        MaterialApp(
          home: VisitorReviewComposerPage(
            buildingId: 'b',
            placeName: 'Mall',
            initialRating: 4,
            source: FakeReviews(),
            cameraPicker: () async {
              captures++;
              return XFile.fromData(png, name: 'camera.png');
            },
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Tối đa 3 ảnh · 5 MB/ảnh'), findsNothing);
      final first = t.getCenter(find.byTooltip('1 sao'));
      final last = t.getCenter(find.byTooltip('5 sao'));
      expect(last.dx - first.dx, 176);
      await t.scrollUntilVisible(
        find.text('Thêm ảnh'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.byKey(const ValueKey('add-review-photos')));
      await t.pumpAndSettle();
      await t.tap(find.text('Thêm ảnh'));
      await t.pumpAndSettle();
      await t.tap(find.text('Chụp ảnh'));
      await t.pumpAndSettle();
      expect(captures, 1);
      expect(find.byTooltip('Bỏ ảnh 1'), findsOneWidget);
    },
  );

  testWidgets(
    'photo selection enforces three photos and rejects unsupported files',
    (t) async {
      var selection = [
        XFile.fromData(utf8.encode('not an image'), name: 'fake.jpg'),
      ];
      await t.pumpWidget(
        MaterialApp(
          home: VisitorReviewComposerPage(
            buildingId: 'b',
            placeName: 'Mall',
            initialRating: 4,
            source: FakeReviews(),
            photoPicker: () async => selection,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Thêm ảnh'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.byKey(const ValueKey('add-review-photos')));
      await t.pumpAndSettle();
      await t.tap(find.text('Thêm ảnh'));
      await t.pumpAndSettle();
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      expect(
        find.text('Chọn ảnh JPG, PNG hoặc WebP không quá 5 MB.'),
        findsOneWidget,
      );
      selection = List.generate(4, (i) => XFile.fromData(png, name: '$i.png'));
      await t.ensureVisible(find.text('Thêm ảnh'));
      await t.tap(find.text('Thêm ảnh'));
      await t.pumpAndSettle();
      await t.tap(find.text('Chọn từ thư viện'));
      await t.pumpAndSettle();
      expect(find.byTooltip('Bỏ ảnh 3'), findsOneWidget);
      expect(find.byTooltip('Bỏ ảnh 4'), findsNothing);
      expect(find.text('Mỗi đánh giá tối đa 3 ảnh.'), findsOneWidget);
    },
  );
}
