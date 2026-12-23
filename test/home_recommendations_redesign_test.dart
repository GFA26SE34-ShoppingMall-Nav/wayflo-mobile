import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendations_page.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendation_card.dart';
import 'support/fake_recommendation_source.dart';

Recommendations _data({int count = 4}) => Recommendations(
  personalized: true,
  sections: [
    RecommendationSection(
      kind: RecommendationSectionKind.forYou,
      title: 'Dành cho bạn',
      items: List.generate(
        count,
        (i) => PoiRecommendation(
          id: 'personal-$i',
          name: ['Gong Cha', 'Katinat', 'Highlands Coffee', '30Shine'][i % 4],
          subtitle: i.isEven ? 'WayFlo Mall · Tầng 3' : '',
          buildingName: 'WayFlo Mall',
          floorName: 'Tầng 3',
          reason: i == 0 ? 'Hợp với sở thích của bạn' : 'Vì bạn hay ghé cà phê',
        ),
      ),
    ),
    const RecommendationSection(
      kind: RecommendationSectionKind.popular,
      title: 'Nổi bật',
      items: [
        PoiRecommendation(
          id: 'popular',
          name: 'Quán nổi bật thử nghiệm',
          subtitle: 'Mall · Tầng 1',
        ),
      ],
    ),
  ],
);

class _Delayed extends FakeRecommendationSource {
  _Delayed() : super(_data());
  final gate = Completer<void>();
  @override
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  }) async {
    final result = await super.fetch(
      surface,
      buildingId: buildingId,
      floorId: floorId,
      poiId: poiId,
      limit: limit,
    );
    await gate.future;
    return result;
  }
}

Future<void> _mount(
  WidgetTester tester,
  FakeRecommendationSource source, {
  double scale = 1,
  ValueChanged<PoiRecommendation>? onSelected,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(fontFamily: 'Geist', platform: TargetPlatform.iOS),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: RepaintBoundary(
        key: const ValueKey('recommendation-preview'),
        child: HomeRecommendationsPage(
          source: source,
          onPoiSelected: onSelected,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets('tabs isolate personalized and popular results without refetch', (
    tester,
  ) async {
    final source = FakeRecommendationSource(_data());
    await _mount(tester, source);
    expect(find.text('Gong Cha'), findsOneWidget);
    expect(find.text('Quán nổi bật thử nghiệm'), findsNothing);
    await tester.tap(find.text('Nổi bật'));
    await tester.pumpAndSettle();
    expect(find.text('Quán nổi bật thử nghiệm'), findsOneWidget);
    expect(find.text('Gong Cha'), findsNothing);
    await tester.tap(find.text('Dành cho bạn'));
    await tester.pumpAndSettle();
    expect(find.text('Gong Cha'), findsOneWidget);
    expect(source.fetches.length, 1);
    expect(source.fetches.single.surface, RecommendationSurface.home);
    expect(find.byIcon(Icons.bookmark_border_rounded), findsNothing);
    expect(find.byType(IconButton), findsNothing);
  });

  testWidgets('cards have equal size and selection retains attribution', (
    tester,
  ) async {
    final source = FakeRecommendationSource(_data());
    PoiRecommendation? selected;
    await _mount(tester, source, onSelected: (item) => selected = item);
    final first = find.byKey(const ValueKey('home-poi-personal-0'));
    final second = find.byKey(const ValueKey('home-poi-personal-1'));
    expect(tester.getSize(first), tester.getSize(second));
    expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
    await tester.tap(first);
    await tester.pump();
    expect(selected?.id, 'personal-0');
  });

  testWidgets(
    'missing personal section stays empty instead of mixing popular',
    (tester) async {
      final source = FakeRecommendationSource(
        const Recommendations(
          sections: [
            RecommendationSection(
              kind: RecommendationSectionKind.popular,
              title: 'Nổi bật',
              items: [PoiRecommendation(id: 'p', name: 'Popular only')],
            ),
          ],
        ),
      );
      await _mount(tester, source);
      expect(find.text('Chưa có gợi ý phù hợp lúc này.'), findsOneWidget);
      expect(find.text('Popular only'), findsNothing);
      await tester.tap(find.text('Nổi bật'));
      await tester.pumpAndSettle();
      expect(find.text('Popular only'), findsOneWidget);
    },
  );

  testWidgets('pending load, retry and refresh use the existing source', (
    tester,
  ) async {
    final source = _Delayed();
    await _mount(tester, source);
    expect(find.byType(WayFloLoading), findsOneWidget);
    source.gate.complete();
    await tester.pumpAndSettle();
    source.failure = StateError('offline');
    final refresh = tester
        .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
        .show();
    await tester.pumpAndSettle();
    await refresh;
    expect(find.text('Chưa tải được gợi ý. Vui lòng thử lại.'), findsOneWidget);
    source.failure = null;
    await tester.tap(find.text('Tải lại gợi ý'));
    await tester.pumpAndSettle();
    expect(find.text('Gong Cha'), findsOneWidget);
    expect(source.fetches.length, 3);
  });

  testWidgets('load more appends results and preserves visible order', (
    tester,
  ) async {
    final source = FakeRecommendationSource(_data(count: 8));
    await _mount(tester, source);
    source.answer = _data(count: 10);
    await tester.scrollUntilVisible(
      find.text('Khám phá thêm địa điểm'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Khám phá thêm địa điểm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khám phá thêm địa điểm'));
    await tester.pumpAndSettle();
    expect(source.fetches.last.limit, 16);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('home-poi-personal-9')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('home-poi-personal-9')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 640),
    const Size(393, 852),
    const Size(740, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('grid stays readable $size text=$scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
        addTearDown(tester.view.reset);
        await _mount(tester, FakeRecommendationSource(_data()), scale: scale);
        expect(tester.takeException(), isNull);
        const locationText = 'WayFlo Mall · Tầng\u00A03';
        for (final index in [0, 1]) {
          final card = find.byKey(ValueKey('home-poi-personal-$index'));
          await tester.scrollUntilVisible(
            card,
            140,
            scrollable: find.byType(Scrollable).first,
          );
          final location = find.descendant(
            of: card,
            matching: find.text(locationText),
          );
          final paragraph = tester.renderObject<RenderParagraph>(location);
          final floor = paragraph.getBoxesForSelection(
            TextSelection(
              baseOffset: locationText.indexOf('Tầng'),
              extentOffset: locationText.length,
            ),
          );
          expect(floor, isNotEmpty);
          expect(floor.map((box) => box.top).toSet(), hasLength(1));
          expect(
            tester.getRect(card).bottom - tester.getRect(location).bottom,
            greaterThanOrEqualTo(11),
          );
        }
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('home-poi-personal-3')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const ValueKey('home-poi-personal-3')),
        );
        await tester.pumpAndSettle();
        final visible = tester
            .getRect(find.byKey(const ValueKey('home-poi-personal-3')))
            .intersect(Offset.zero & size);
        expect(visible.height, greaterThan(44));
        if (const bool.fromEnvironment('RECOMMENDATIONS_PREVIEW') &&
            size.width == 393 &&
            scale == 1) {
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, 1000),
          );
          await tester.pumpAndSettle();
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('recommendation-preview')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/recommendations-preview.png');
            output.writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }

  testWidgets('logo artwork fits inside the card header without cropping', (
    tester,
  ) async {
    final source = FakeRecommendationSource(
      const Recommendations(
        sections: [
          RecommendationSection(
            kind: RecommendationSectionKind.forYou,
            title: 'Dành cho bạn',
            items: [
              PoiRecommendation(
                id: 'logo-a',
                name: 'Quán A',
                logoUrl: 'https://example.com/a.png',
                imageUrl: 'https://example.com/a.png',
              ),
              PoiRecommendation(
                id: 'logo-b',
                name: 'Quán B',
                logoUrl: 'https://example.com/b.png',
              ),
            ],
          ),
        ],
      ),
    );
    await _mount(tester, source);
    final tile = find.byKey(const ValueKey('home-poi-logo-a'));
    final offset =
        tester.getTopLeft(find.text('Quán A')).dy - tester.getTopLeft(tile).dy;
    expect(
      offset,
      lessThan(130),
    ); // Previously the logo used the tall photo cover.
    final band = find.descendant(
      of: tile,
      matching: find.byKey(const ValueKey('recommendation-artwork')),
    );
    expect(band, findsOneWidget);
    final image = find.descendant(of: tile, matching: find.byType(Image)).first;
    expect(tester.getSize(image), const Size.square(80));
    expect(tester.getSize(image).width, lessThan(tester.getSize(band).width));
    expect(tester.getCenter(image), tester.getCenter(band));
    expect(
      find.ancestor(of: image, matching: find.byType(ClipRRect)),
      findsWidgets,
    );
    expect(tester.widget<Image>(image).fit, BoxFit.contain);
    expect(
      tester.getSize(tile),
      tester.getSize(find.byKey(const ValueKey('home-poi-logo-b'))),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo fills header; logo fallback keeps its full proportions', (
    tester,
  ) async {
    Future<void> card(PoiRecommendation poi) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 180,
              height: 350,
              child: HomeRecommendationCard(
                poi: poi,
                imageHeight: 150,
                showReason: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await card(
      const PoiRecommendation(
        id: 'a',
        name: 'Store',
        imageUrl: 'https://example.com/photo.jpg',
        logoUrl: 'https://example.com/logo.png',
      ),
    );
    final photo = tester.widget<Image>(
      find
          .descendant(
            of: find.byType(HomeRecommendationCard),
            matching: find.byType(Image),
          )
          .first,
    );
    final provider = (photo.image as ResizeImage).imageProvider;
    expect(provider, isA<CachedNetworkImageProvider>());
    expect(
      (provider as CachedNetworkImageProvider).url,
      'https://example.com/photo.jpg',
    );
    expect(photo.fit, BoxFit.cover);
    await card(
      const PoiRecommendation(
        id: 'b',
        name: 'Logo',
        logoUrl: 'https://example.com/logo.png',
      ),
    );
    expect(
      tester
          .widget<Image>(
            find
                .descendant(
                  of: find.byType(HomeRecommendationCard),
                  matching: find.byType(Image),
                )
                .first,
          )
          .fit,
      BoxFit.contain,
    );
    expect(tester.takeException(), isNull);
  });
}
