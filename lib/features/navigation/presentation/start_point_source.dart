import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/poi_picker_page.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';

/// A way to say where you are; a new way (scanning a marker) is one more source.
abstract interface class StartPointSource {
  String get label;
  String get hint;
  IconData get icon;

  /// False for a source that is announced but not built yet.
  bool get available;
  String? get unavailableMessage;

  Future<StartPoint?> pick(BuildContext context);
}

class PoiStartSource implements StartPointSource {
  const PoiStartSource({
    required this.pois,
    required this.floors,
    this.excludePoiId,
    this.loadLogo,
    this.pickerTitle = 'Chọn điểm đi',
  });

  final List<MapSpace> pois;
  final List<MapFloor> floors;
  final String? excludePoiId;
  final Future<String?> Function(String poiId)? loadLogo;
  final String pickerTitle;

  @override
  String get label => 'Chọn địa điểm trong tòa nhà';

  @override
  String get hint => 'Cửa hàng hoặc tiện ích gần bạn';

  @override
  IconData get icon => Icons.storefront_rounded;

  @override
  bool get available => true;

  @override
  String? get unavailableMessage => null;

  @override
  Future<StartPoint?> pick(BuildContext context) {
    return Navigator.of(context).push<StartPoint>(
      MaterialPageRoute(
        builder: (_) => PoiPickerPage(
          pois: pois,
          floors: floors,
          excludePoiId: excludePoiId,
          loadLogo: loadLogo,
          title: pickerTitle,
        ),
      ),
    );
  }
}

/// Scan the marker posted in the building; not built yet.
class QrStartSource implements StartPointSource {
  const QrStartSource({
    required this.buildingId,
    required this.dataSource,
    this.scannerBuilder,
  });

  final String buildingId;
  final StartPointRemoteDataSource dataSource;
  final ScannerBuilder? scannerBuilder;

  @override
  String get label => 'Quét mã QR tại tòa nhà';

  @override
  String get hint => 'Xác định vị trí bằng mã QR gần bạn';

  @override
  IconData get icon => Icons.qr_code_scanner_rounded;

  @override
  bool get available => true;

  @override
  String? get unavailableMessage => null;

  @override
  Future<StartPoint?> pick(BuildContext context) async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => QrScanPage(scannerBuilder: scannerBuilder),
      ),
    );
    if (code == null || !context.mounted) return null;
    try {
      final spot = await dataSource.resolve(code);
      if (!context.mounted) return null;
      if (spot.buildingId != buildingId) {
        AppTopNotification.showError(
          context,
          'Mã này thuộc ${spot.buildingName}. Hãy mở tòa nhà đó rồi quét lại.',
        );
        return null;
      }
      return StartPoint(
        endpoint: PointEndpoint(floorId: spot.floorId, x: spot.x, y: spot.y),
        title: spot.label,
        subtitle: spot.subtitle.isEmpty ? null : spot.subtitle,
      );
    } on AppException catch (error) {
      if (context.mounted) AppTopNotification.showError(context, error.message);
      return null;
    }
  }
}
