import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

/// A persistent map sheet: drag its content to expand, then scroll the details.
class BuildingDetailsSheet extends StatefulWidget {
  const BuildingDetailsSheet({
    super.key,
    required this.building,
    required this.onClose,
    this.distanceMeters,
    this.onStartDirections,
    this.isRouting = false,
    this.bottomInset = 0,
    this.initiallyExpanded = false,
    this.favorites,
    this.recommendationSource,
  });

  final BuildingModel building;
  final VoidCallback onClose;
  final double? distanceMeters;
  final VoidCallback? onStartDirections;
  final bool isRouting;
  final double bottomInset;
  final bool initiallyExpanded;
  final RecommendationSource? recommendationSource;

  /// Where the heart is kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;

  @override
  State<BuildingDetailsSheet> createState() => _BuildingDetailsSheetState();
}

class _BuildingDetailsSheetState extends State<BuildingDetailsSheet> {
  static const _blue = AppColors.primary;
  static const _ink = AppColors.textPrimary;
  final _controller = DraggableScrollableController();
  bool _saved = false;
  bool _saving = false;
  bool _savedReady = false;
  bool _closing = false;
  int _photoIndex = 0;

  void _handleClose() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_readSaved());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  FavoritesSource get _favorites =>
      widget.favorites ?? AppDependencies.favorites;

  Future<void> _readSaved() async {
    try {
      final ids = await _favorites.ids();
      if (!mounted) return;
      setState(() {
        _saved = ids.buildingIds.contains(widget.building.id);
        _savedReady = true;
      });
    } catch (_) {
      if (mounted) _error('Không thể đọc danh sách đã lưu.');
    }
  }

  Future<void> _toggleSaved() async {
    if (_saving || !_savedReady) return;
    setState(() => _saving = true);
    try {
      final next = !_saved;
      await _favorites.setBuilding(widget.building.id, next);
      if (mounted) setState(() => _saved = next);
    } catch (_) {
      if (mounted) _error('Không thể lưu tòa nhà. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _error(String message) => AppTopNotification.showError(context, message);

  Uri? get _directions {
    final building = widget.building;
    if (!building.hasCoordinates) return null;
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${building.latitude},${building.longitude}',
    });
  }

  Uri? get _website {
    final value = widget.building.website?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value.contains('://') ? value : 'https://$value');
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return null;
    }
    return uri;
  }

  Future<void> _open(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // A device may not have an app that handles this URI.
    }
    if (mounted) _error('Không mở được ứng dụng. Vui lòng thử lại.');
  }

  String get _hours {
    String short(String value) =>
        value.length >= 5 ? value.substring(0, 5) : value;
    final building = widget.building;
    if (building.openingTime == null || building.closingTime == null) {
      return 'Chưa cập nhật giờ mở cửa';
    }
    return '${short(building.openingTime!)} – ${short(building.closingTime!)}';
  }

  String? get _distance {
    final meters = widget.distanceMeters;
    if (meters == null) return null;
    return meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String get _subtitle {
    final addressText = widget.building.address.isNotEmpty
        ? widget.building.address
        : 'Chưa cập nhật địa chỉ';
    if (_distance == null) return addressText;
    return '$addressText · $_distance';
  }

  @override
  Widget build(BuildContext context) {
    final building = widget.building;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final headerHeight = 166 + (scale - 1) * 32 + widget.bottomInset;
        final minSize = (headerHeight / constraints.maxHeight)
            .clamp(0.15, 0.75)
            .toDouble();
        return NotificationListener<DraggableScrollableNotification>(
          onNotification: (notification) {
            if (notification.extent <= 0.02) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _handleClose();
              });
            }
            return false;
          },
          child: DraggableScrollableSheet(
            controller: _controller,
            initialChildSize: widget.initiallyExpanded ? 1 : minSize,
            minChildSize: 0,
            maxChildSize: 1,
            snap: true,
            snapSizes: [minSize],
            shouldCloseOnMinExtent: false,
            builder: (context, scrollController) => Material(
              elevation: 12,
              shadowColor: const Color(0x33142540),
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (_controller.isAttached &&
                      _controller.size >= minSize - 0.01 &&
                      _controller.size <= minSize + 0.01 &&
                      notification.metrics.pixels > 0) {
                    scrollController.jumpTo(0);
                  }
                  return false;
                },
                child: CustomScrollView(
                  key: const ValueKey('building-details-scroll'),
                  controller: scrollController,
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _SheetHandle(
                        onExpand: () async {
                          final collapse = _controller.size > 0.8;
                          if (collapse) {
                            await scrollController.animateTo(
                              0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOut,
                            );
                          }
                          if (!mounted || !_controller.isAttached) return;
                          await _controller.animateTo(
                            collapse ? minSize : 1,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: ColoredBox(
                        color: Colors.white,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16 + widget.bottomInset,
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: _blue,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: building.logoUrl == null
                                        ? const Icon(
                                            Icons.apartment_rounded,
                                            color: Colors.white,
                                            size: 28,
                                          )
                                        : Image.network(
                                            building.logoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, error, stack) =>
                                                const Icon(
                                                  Icons.apartment_rounded,
                                                  color: Colors.white,
                                                ),
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                building.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: _ink,
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.surfaceSoft,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: const Text(
                                                '3D',
                                                style: TextStyle(
                                                  color: _blue,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () =>
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => Building3DPage(
                                                building: building,
                                              ),
                                            ),
                                          ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 48),
                                        backgroundColor: _blue,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.view_in_ar_outlined,
                                        size: 19,
                                      ),
                                      label: const Text(
                                        'Xem bản đồ 3D',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _squareButton(
                                    Icons.near_me_outlined,
                                    'Chỉ đường',
                                    widget.onStartDirections ??
                                        (_directions == null
                                            ? null
                                            : () => _open(_directions!)),
                                    primary: false,
                                    loading: widget.isRouting,
                                  ),
                                  const SizedBox(width: 8),
                                  _squareButton(
                                    _saved
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    _saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                                    _savedReady && !_saving
                                        ? _toggleSaved
                                        : null,
                                    primary: false,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      sliver: SliverList.list(
                        children: [
                          _photos(),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _action(
                                  Icons.near_me_outlined,
                                  'Chỉ đường',
                                  widget.onStartDirections ??
                                      (_directions == null
                                          ? null
                                          : () => _open(_directions!)),
                                  loading: widget.isRouting,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _action(
                                  Icons.language_rounded,
                                  'Website',
                                  _website == null
                                      ? null
                                      : () => _open(_website!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (building.description?.isNotEmpty == true) ...[
                            _section('Giới thiệu', [
                              Text(
                                building.description!,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  height: 1.6,
                                ),
                              ),
                            ]),
                            const SizedBox(height: 16),
                          ],
                          RecommendationBlock(
                            key: ValueKey('reco:${building.id}'),
                            surface: RecommendationSurface.building,
                            buildingId: building.id,
                            building: building,
                            source: widget.recommendationSource,
                          ),
                          VisitorPlaceTile(
                            title: 'Cửa hàng & tiện ích',
                            subtitle: 'Xem danh sách POI của ${building.name}',
                            onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BuildingPoiListPage(building: building),
                              ),
                            ),
                          ),
                          _section('Thông tin tòa nhà', [
                            _info(
                              Icons.location_on_outlined,
                              building.address.isEmpty
                                  ? 'Chưa cập nhật địa chỉ'
                                  : building.address,
                            ),
                            const Divider(height: 1),
                            _info(Icons.schedule_rounded, _hours),
                            const Divider(height: 1),
                            _info(
                              Icons.call_outlined,
                              building.hotline ?? 'Chưa cập nhật hotline',
                            ),
                            const Divider(height: 1),
                            _info(
                              Icons.language_rounded,
                              building.website ?? 'Chưa cập nhật website',
                            ),
                          ]),
                          const SizedBox(height: 16),
                          _section('Bản đồ trong nhà 3D', [
                            const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.view_in_ar_outlined,
                                  color: _blue,
                                  size: 28,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Tính năng xem tầng và tìm đường trong tòa nhà sẽ được cập nhật sau.',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ]),
                          const SizedBox(height: 16),
                          const Text(
                            'Thông tin do tòa nhà cung cấp. Mục yêu thích được lưu vào tài khoản của bạn.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _squareButton(
    IconData icon,
    String tooltip,
    VoidCallback? onPressed, {
    bool primary = false,
    bool loading = false,
  }) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton.outlined(
        tooltip: tooltip,
        onPressed: loading ? null : onPressed,
        style: IconButton.styleFrom(
          backgroundColor: primary ? _blue : Colors.white,
          foregroundColor: primary ? Colors.white : AppColors.textPrimary,
          side: BorderSide(color: primary ? _blue : AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: loading ? _routeSpinner() : Icon(icon, size: 21),
      ),
    );
  }

  Widget _routeSpinner() => const SizedBox.square(
    dimension: 19,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: _blue,
      semanticsLabel: 'Đang xử lý chỉ đường',
    ),
  );

  Widget _action(
    IconData icon,
    String label,
    VoidCallback? onPressed, {
    bool loading = false,
  }) {
    return TextButton(
      onPressed: loading ? null : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: AppColors.background,
        foregroundColor: _blue,
        disabledForegroundColor: const Color(0xFF9AA6B8),
        minimumSize: const Size(0, 64),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: onPressed == null
                  ? const Color(0xFFF3F5F8)
                  : AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: loading
                ? Center(child: _routeSpinner())
                : Icon(icon, size: 19),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, size: 16),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );

  Widget _info(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              text,
              style: const TextStyle(color: _ink, fontSize: 13, height: 1.6),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _photos() {
    final images = widget.building.images;
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE5EEFF), Color(0xFFF5F8FF)],
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment_rounded, color: Color(0xFF88A7D8), size: 64),
            SizedBox(height: 10),
            Text(
              'Chưa có ảnh tòa nhà',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (images.isEmpty)
              fallback
            else
              PageView.builder(
                itemCount: images.length,
                onPageChanged: (value) => setState(() => _photoIndex = value),
                itemBuilder: (context, index) => Image.network(
                  images[index],
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, stack) => fallback,
                ),
              ),
            if (images.isNotEmpty)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_photoIndex + 1}/${images.length} ảnh',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SheetHandle extends SliverPersistentHeaderDelegate {
  _SheetHandle({required this.onExpand});
  final VoidCallback onExpand;

  @override
  double get minExtent => 40;
  @override
  double get maxExtent => 40;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: Colors.white,
    child: Semantics(
      label: 'Mở rộng hoặc thu gọn chi tiết tòa nhà',
      button: true,
      child: InkWell(
        onTap: onExpand,
        child: Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  bool shouldRebuild(covariant _SheetHandle oldDelegate) => true;
}
