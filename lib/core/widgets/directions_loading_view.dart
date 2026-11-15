import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'approved_entry_background.dart';

/// Preparation state for directions opened from a place or an offer.
class DirectionsLoadingView extends StatelessWidget {
  const DirectionsLoadingView({super.key});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ApprovedEntryBackground(),
      SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppBackButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            const Expanded(child: WayFloLoading(label: 'Đang tải bản đồ…')),
          ],
        ),
      ),
    ],
  );
}
