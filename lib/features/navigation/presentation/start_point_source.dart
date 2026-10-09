import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/poi_picker_page.dart';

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
  });

  final List<MapSpace> pois;
  final List<MapFloor> floors;
  final String? excludePoiId;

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
        ),
      ),
    );
  }
}

/// Scan the marker posted in the building; not built yet.
class QrStartSource implements StartPointSource {
  const QrStartSource();

  @override
  String get label => 'Quét mã QR tại tòa nhà';

  @override
  String get hint => 'Xác định vị trí bằng mã QR gần bạn';

  @override
  IconData get icon => Icons.qr_code_scanner_rounded;

  @override
  bool get available => false;

  @override
  String? get unavailableMessage => 'Quét mã QR sẽ có ở bản cập nhật sau.';

  @override
  Future<StartPoint?> pick(BuildContext context) async => null;
}
