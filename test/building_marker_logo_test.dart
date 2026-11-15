import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/home/presentation/home_building_marker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
  });
  test(
    'building logo renders inside avatar at multiple pixel densities',
    () async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.red, BlendMode.src);
      final picture = recorder.endRecording();
      final logo = await picture.toImage(24, 24);
      for (final ratio in [1.0, 3.0]) {
        final bytes = await drawBuildingMarker(
          pixelRatio: ratio,
          label: 'WayFlo Mall · Trung tâm thương mại rất dài',
          selected: true,
          logo: logo,
        );
        final codec = await ui.instantiateImageCodec(bytes);
        final image = (await codec.getNextFrame()).image;
        expect(image.width, (buildingMarkerLabelWidth * ratio).round());
        expect(image.height, (buildingMarkerHeight * ratio).round());
        final rgba = (await image.toByteData())!;
        final offset =
            (((18 * ratio).floor() * image.width) + (20 * ratio).floor()) * 4;
        expect(rgba.getUint8(offset), 244);
        expect(rgba.getUint8(offset + 1), 67);
        expect(rgba.getUint8(3), 0, reason: 'rounded corner stays transparent');
        image.dispose();
        codec.dispose();
      }
      logo.dispose();
      picture.dispose();
    },
  );
  test('zoom out hides labels even for the selected marker', () {
    expect(showBuildingMarkerLabel(8), isFalse);
    expect(showBuildingMarkerLabel(13.99), isFalse);
    expect(showBuildingMarkerLabel(14), isTrue);
  });
  test('renders readable selected and default marker previews', () async {
    final output = Directory('build/building-marker-preview')
      ..createSync(recursive: true);
    for (final selected in [false, true]) {
      final bytes = await drawBuildingMarker(
        pixelRatio: 3,
        label: 'WayFlo Mall',
        fallbackName: 'WayFlo Mall',
        selected: selected,
      );
      File('${output.path}/marker-$selected.png').writeAsBytesSync(bytes);
      expect(bytes, isNotEmpty);
    }
  });
}
