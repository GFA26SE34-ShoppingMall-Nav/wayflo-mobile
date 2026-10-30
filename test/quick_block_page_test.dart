import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/blocks/presentation/controllers/staff_block_controller.dart';
import 'package:wayflo_mobile/features/blocks/presentation/widgets/quick_block_page.dart';
import 'support/fake_block_source.dart';
import 'support/fake_map_source.dart';

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets(
      'full page back, selection and visible API error at scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final source = FakeBlockSource();
        final controller = StaffBlockController(
          buildingId: 'b',
          accountId: 'me',
          blocks: source,
          map: FakeMapSource(),
        );
        await controller.load();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    child: const Text('Mở vận hành'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QuickBlockPage(controller: controller),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Mở vận hành'));
        await tester.pumpAndSettle();
        expect(find.byType(DraggableScrollableSheet), findsNothing);
        expect(
          tester
              .widget<FilledButton>(
                find.byWidgetPredicate((w) => w is FilledButton),
              )
              .onPressed,
          isNull,
        );
        await tester.scrollUntilVisible(
          find.text('Zara'),
          100,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('quick-block-form')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Zara'));
        await tester.pumpAndSettle();
        expect(find.text('Đã chọn: Zara'), findsOneWidget);
        source.failWith = const ServerException(
          'Bạn cần bắt đầu ca trực trước khi chặn.',
        );
        await tester.tap(find.text('Chặn ngay'));
        await tester.pumpAndSettle();
        final error = find.byKey(const ValueKey('quick-block-error'));
        expect(error.hitTestable(), findsOneWidget);
        expect(
          tester.getBottomLeft(error).dy,
          lessThan(tester.getTopLeft(find.text('Chặn ngay')).dy),
        );
        expect(source.created, isEmpty);
        if (scale == 1) {
          await tester.tap(find.byTooltip('Quay lại sự cố và chặn lối đi'));
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(find.text('Mở vận hành').hitTestable(), findsOneWidget);
        expect(find.byType(QuickBlockPage), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
