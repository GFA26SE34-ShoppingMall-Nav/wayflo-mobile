import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/profile_ready_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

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
    return SetupScaffold(
      title: 'Quyền vị trí chính xác',
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.my_location_rounded,
              color: setupBlue,
              size: 32,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Tự động nhận diện tòa nhà gần bạn',
            style: TextStyle(
              color: setupText,
              fontSize: 29,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'WayFlo chỉ dùng vị trí ngoài trời để hiển thị sơ đồ trung tâm thương mại bạn đang đứng. Khi vào trong tòa nhà, hệ thống định vị qua mã QR lối vào — hoàn toàn tôn trọng quyền riêng tư.',
            style: TextStyle(color: setupMuted, fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFE7EBF2)),
            ),
            child: const Column(
              children: [
                _PrivacyLine(text: 'Chỉ truy cập khi mở ứng dụng'),
                SizedBox(height: 13),
                _PrivacyLine(
                  text: 'Không lưu vết lộ trình hoặc chia sẻ cho bên thứ ba',
                ),
                SizedBox(height: 13),
                _PrivacyLine(
                  text: 'Dễ dàng tùy chỉnh hoặc tắt lại bất kỳ lúc nào',
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: TextButton(
                    onPressed: () => _finish(context, allowed: false),
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFEAF2FF),
                      foregroundColor: setupText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Để sau',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isRequesting ? null : _requestLocation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: setupBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _isRequesting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.near_me_rounded, size: 18),
                    label: Text(
                      _isRequesting ? 'Đang xác định...' : 'Cho phép vị trí',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 1),
          width: 18,
          height: 18,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF2FF),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: setupBlue, size: 13),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: setupText,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
