import '../widgets/dash_setup_ui.dart' show DashSetupButton;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import '../widgets/mall_setup_background.dart';

import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/profile_ready_page.dart';

class LocationPermissionPage extends StatefulWidget {
  const LocationPermissionPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<LocationPermissionPage> createState() => _LocationPermissionPageState();
}

class _LocationPermissionPageState extends State<LocationPermissionPage> {
  bool _isRequesting = false;

  void _finish(BuildContext context, {required bool allowed}) {
    widget.draft.locationAllowed = allowed;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileReadyPage(draft: widget.draft),
      ),
    );
  }

  Future<void> _requestLocation() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    final result = await AppDependencies.locationService.getCurrentLocation(
      requestPermission: true,
    );

    if (!mounted) return;
    setState(() => _isRequesting = false);

    switch (result.status) {
      case LocationRequestStatus.success:
        final location = result.location!;
        widget.draft
          ..locationAllowed = true
          ..latitude = location.latitude
          ..longitude = location.longitude;
        _finish(context, allowed: true);
        return;
      case LocationRequestStatus.serviceDisabled:
        AppTopNotification.showInfo(
          context,
          'Hãy bật dịch vụ vị trí để WayFlo xác định vị trí của bạn.',
        );
        await AppDependencies.locationService.openLocationSettings();
        return;
      case LocationRequestStatus.permissionDenied:
        AppTopNotification.showError(
          context,
          'Bạn chưa cho phép WayFlo truy cập vị trí.',
        );
        return;
      case LocationRequestStatus.permissionDeniedForever:
        AppTopNotification.showInfo(
          context,
          'Hãy bật quyền vị trí cho WayFlo trong Cài đặt.',
        );
        await AppDependencies.locationService.openAppSettings();
        return;
      case LocationRequestStatus.unavailable:
        AppTopNotification.showError(
          context,
          'Chưa lấy được vị trí hiện tại. Vui lòng thử lại.',
        );
        return;
    }
  }

  @override
  Widget build(BuildContext context) => DashEntryPage(
    backgroundLayer: const MallSetupBackground(),
    footer: Row(
      children: [
        Expanded(
          flex: 2,
          child: DashSetupButton(
            'Để sau',
            outlined: true,
            onPressed: _isRequesting
                ? null
                : () => _finish(context, allowed: false),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: DashSetupButton(
            'Bật vị trí',
            loading: _isRequesting,
            onPressed: _isRequesting ? null : _requestLocation,
          ),
        ),
      ],
    ),
    child: Column(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: DashEntryBrand(size: 24),
        ),
        const SizedBox(height: 56),
        const ExcludeSemantics(
          child: Icon(
            Icons.my_location_outlined,
            size: 48,
            color: WfDashColors.primary,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Trung tâm gần bạn',
          textAlign: TextAlign.center,
          style: WayFloTypography.title1,
        ),
        const SizedBox(height: 12),
        Text(
          'Bật vị trí để tìm trung tâm thương mại gần bạn.',
          textAlign: TextAlign.center,
          style: WayFloTypography.body.copyWith(
            color: WfDashColors.textSecondary,
          ),
        ),
        const SizedBox(height: 36),
        const _LocationBenefit(
          Icons.location_on_outlined,
          'Khám phá quanh bạn',
        ),
        const SizedBox(height: 20),
        const _LocationBenefit(
          Icons.near_me_outlined,
          'Dẫn đường đến trung tâm',
        ),
        const SizedBox(height: 24),
      ],
    ),
  );
}

class _LocationBenefit extends StatelessWidget {
  const _LocationBenefit(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      ExcludeSemantics(
        child: Icon(icon, size: 22, color: WfDashColors.primary),
      ),
      const SizedBox(width: 16),
      Expanded(child: Text(label, style: WayFloTypography.body)),
    ],
  );
}
