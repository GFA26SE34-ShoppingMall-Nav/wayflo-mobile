import 'package:wayflo_mobile/app/di/app_dependencies.dart';

enum ViewSource {
  search,
  recommendation,
  map,
  list,
  saved,
  recent,
  assistant,
  notification,
  event,
  promotion,
  home,
  qr,
  link;

  String get wire => name.toUpperCase();
}

enum ViewTarget { promotion, event }

Future<void> trackView(
  String? buildingId,
  ViewTarget target,
  String? targetId,
  ViewSource source,
) async {
  if (buildingId == null ||
      buildingId.isEmpty ||
      targetId == null ||
      targetId.isEmpty) {
    return;
  }
  try {
    await AppDependencies.dioClient.dio.post<void>(
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/views',
      data: {
        'targetType': target.name.toUpperCase(),
        'targetId': targetId,
        'source': source.wire,
      },
    );
  } catch (_) {}
}
