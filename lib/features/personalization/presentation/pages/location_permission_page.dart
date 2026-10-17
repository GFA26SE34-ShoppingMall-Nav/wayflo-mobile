import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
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
  Widget build(BuildContext context) {
    return DashSetupPage(
      background: 'mall-navigation-portrait.png',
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
              'Cho phép vị trí',
              loading: _isRequesting,
              onPressed: _requestLocation,
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          const DashSetupEmblem(Icons.near_me_outlined),
          const DashSetupHeading(
            'Tìm tòa nhà gần bạn',
            'Cho phép WayFlo sử dụng vị trí của bạn để hiển thị các tòa nhà và địa điểm gần đây trên bản đồ.',
            center: true,
          ),
          const SizedBox(height: 24),
          const DashVisitorCard(
            child: Column(
              children: [
                DashSetupInfoRow(
                  icon: Icons.near_me_outlined,
                  title: 'Vị trí ngoài trời',
                  description:
                      'Sử dụng GPS để tìm tòa nhà gần vị trí hiện tại của bạn.',
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: WfDashColors.cardBorder),
                ),
                DashSetupInfoRow(
                  icon: Icons.shield_outlined,
                  title: 'Bạn luôn kiểm soát',
                  description:
                      'Bạn có thể thay đổi quyền truy cập vị trí trong cài đặt thiết bị.',
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: WfDashColors.cardBorder),
                ),
                DashSetupInfoRow(
                  icon: Icons.explore_outlined,
                  title: 'Không bắt buộc',
                  description:
                      'Bạn vẫn có thể khám phá bản đồ khi chưa cho phép vị trí.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
