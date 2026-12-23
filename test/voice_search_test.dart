import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/voice_search_dialog.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'support/fake_search_source.dart';
import 'search_redesign_ui_test.dart' show NoEvents;

void main() {
  testWidgets(
    'voice search requests Vietnamese and submits the recognized query once',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
      final messenger = tester.binding.defaultBinaryMessenger;
      var permitted = false;
      var cancellations = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return permitted;
          case 'locales':
            return ['en-US:English', 'vi_VN:Tiếng Việt'];
          case 'listen':
            expect(call.arguments['localeId'], 'vi_VN');
            return true;
          case 'cancel':
            cancellations++;
            return null;
        }
        fail('Unexpected speech call: ${call.method}');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final source = FakeSearchSource();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => TextButton(
                  child: const Text('Micro'),
                  onPressed: () async {
                    final query = await showDialog<String>(
                      context: context,
                      builder: (_) => const VoiceSearchDialog(),
                    );
                    if (!context.mounted || query == null) return;
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BuildingSearchPage(
                          initialQuery: query,
                          initialBuildings: const [
                            BuildingModel(
                              id: 'b',
                              name: 'Mall',
                              address: '',
                              latitude: null,
                              longitude: null,
                            ),
                          ],
                          isLoading: false,
                          hasLoadError: false,
                          distanceForBuilding: (_) => null,
                          categoryLoader: () async => const [],
                          searchSource: source,
                          eventSource: NoEvents(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Micro'));
      await tester.pumpAndSettle();
      expect(find.textContaining('kiểm tra quyền micro'), findsOneWidget);
      expect(source.calls, isEmpty);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();

      permitted = true;
      await tester.tap(find.text('Micro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      Future<void> emit(String method, String value) async {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method, value)),
          (_) {},
        );
      }

      await emit('notifyStatus', 'listening');
      await tester.pumpAndSettle();
      expect(find.text('Đang nghe…'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(cancellations, 1);
      expect(source.calls, isEmpty);

      await tester.tap(find.text('Micro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await emit('notifyStatus', 'listening');
      await emit(
        'textRecognition',
        jsonEncode({
          'alternates': [
            {'recognizedWords': '  Cà phê  ', 'confidence': 1.0},
          ],
          'resultType': 2,
        }),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Cà phê',
      );
      expect(source.calls.single.query, 'Cà phê');
      expect(source.calls.single.trigger, SearchTrigger.submit);
      expect(cancellations, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
