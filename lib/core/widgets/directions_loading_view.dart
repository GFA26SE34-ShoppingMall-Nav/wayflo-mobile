import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:flutter/material.dart';
import 'approved_entry_background.dart';
import 'wayflo_components.dart';
import '../../app/theme/wayflo_dash_tokens.dart';

/// Shared preparation state for directions opened from a place or an offer.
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
              alignment: Alignment.centerLeft,
              child: AppBackButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            Expanded(
              child: Center(
                child: SizedBox.square(
                  dimension: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: WayFloTokens.brandBlue,
                    semanticsLabel: 'Đang tải bản đồ',
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  color: WayFloTokens.bgPrimary,
                  borderRadius: WayFloTokens.radiusSheet,
                ),
                child: Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: Theme.of(context).colorScheme.copyWith(
                      surfaceContainerHighest: WayFloTokens.selectedFill,
                    ),
                  ),
                  child: const SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: WayFloSkeleton(width: 36, height: 4)),
                        SizedBox(height: 16),
                        WayFloSkeleton(height: 100),
                        SizedBox(height: 20),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .7,
                          child: WayFloSkeleton(height: 24),
                        ),
                        SizedBox(height: 16),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .85,
                          child: WayFloSkeleton(height: 14),
                        ),
                        SizedBox(height: 12),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .55,
                          child: WayFloSkeleton(height: 14),
                        ),
                        SizedBox(height: 24),
                        WayFloSkeleton(height: 48),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
