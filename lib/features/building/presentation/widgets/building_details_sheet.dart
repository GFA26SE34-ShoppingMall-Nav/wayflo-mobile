import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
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

/// Standalone details route; the map remains mounted underneath it.
class BuildingDetailsPage extends StatelessWidget {
  const BuildingDetailsPage({
    super.key,
    required this.building,
    this.distanceMeters,
    this.onStartDirections,
    this.favorites,
    this.recommendationSource,
  });
  final BuildingModel building;
  final double? distanceMeters;
  final VoidCallback? onStartDirections;
  final FavoritesSource? favorites;
  final RecommendationSource? recommendationSource;

  @override
  Widget build(BuildContext context) => DiscoveryTheme(
    child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Chi tiết tòa nhà', style: TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        top: false,
        child: BuildingDetailsSheet(
          building: building,
          distanceMeters: distanceMeters,
          onStartDirections: onStartDirections,
          favorites: favorites,
          recommendationSource: recommendationSource,
          fullPage: true,
          onClose: () => Navigator.of(context).pop(),
        ),
      ),
    ),
  );
}

/// Uses normal scrolling for a page and draggable scrolling for map previews.
class _DetailsViewport extends StatefulWidget {
  const _DetailsViewport({
    required this.fullPage,
    required this.controller,
    required this.initialChildSize,
    required this.minChildSize,
    required this.maxChildSize,
    required this.snap,
    required this.snapSizes,
    required this.shouldCloseOnMinExtent,
    required this.builder,
  });
  final bool fullPage, snap, shouldCloseOnMinExtent;
  final double initialChildSize, minChildSize, maxChildSize;
  final List<double> snapSizes;
  final DraggableScrollableController controller;
  final ScrollableWidgetBuilder builder;
  @override
  State<_DetailsViewport> createState() => _DetailsViewportState();
}

class _DetailsViewportState extends State<_DetailsViewport> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.fullPage
      ? widget.builder(context, _scroll)
      : DraggableScrollableSheet(
          controller: widget.controller,
          initialChildSize: widget.initialChildSize,
          minChildSize: widget.minChildSize,
          maxChildSize: widget.maxChildSize,
          snap: widget.snap,
          snapSizes: widget.snapSizes,
          shouldCloseOnMinExtent: widget.shouldCloseOnMinExtent,
          builder: widget.builder,
        );
}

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
    this.fullPage = false,
  });

  final BuildingModel building;
  final bool fullPage;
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
  static const _blue = WfColors.actionPrimary;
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

  void _openMap() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Building3DPage(building: widget.building),
    ),
  );

  void _openShops() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => BuildingPoiListPage(building: widget.building),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.fullPage) return _fullPage(context);
    final building = widget.building;
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final resting =
            ((194 + (scale - 1) * 70 + widget.bottomInset) / box.maxHeight)
                .clamp(.2, .7)
                .toDouble();
        return NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            if (n.extent <= .02) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _handleClose();
              });
            }
            return false;
          },
          child: _DetailsViewport(
            fullPage: widget.fullPage,
            controller: _controller,
            initialChildSize: widget.initiallyExpanded ? .78 : resting,
            minChildSize: 0,
            maxChildSize: 1,
            snap: true,
            snapSizes: [resting, .78],
            shouldCloseOnMinExtent: false,
            builder: (context, scroll) => DiscoveryTheme(
              child: Material(
                color: Colors.white,
                elevation: 4,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(WfRadius.sheet),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    final expanded =
                        widget.fullPage ||
                        (_controller.isAttached
                            ? _controller.size > resting + .06
                            : widget.initiallyExpanded);
                    return CustomScrollView(
                      key: const ValueKey('building-details-scroll'),
                      controller: scroll,
                      slivers: [
                        if (!widget.fullPage)
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _SheetHandle(
                              onExpand: () async {
                                await scroll.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 120),
                                  curve: Curves.easeOut,
                                );
                                if (!mounted || !_controller.isAttached) return;
                                await _controller.animateTo(
                                  expanded ? resting : .78,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                );
                              },
                            ),
                          ),
                        if (!expanded)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              16 + widget.bottomInset,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: ReferenceBuildingCard(
                                name: building.name,
                                address: _subtitle,
                                imageUrl:
                                    building.images.firstOrNull ??
                                    building.logoUrl,
                                on3d: _openMap,
                                onDirections:
                                    widget.onStartDirections ??
                                    (_directions == null
                                        ? null
                                        : () => _open(_directions!)),
                                routing: widget.isRouting,
                                saved: _saved,
                                onSaved: _savedReady && !_saving
                                    ? _toggleSaved
                                    : null,
                              ),
                            ),
                          ),
                        if (expanded)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              18,
                              0,
                              18,
                              28 + widget.bottomInset,
                            ),
                            sliver: SliverList.list(
                              children: [
                                _photos(),
                                const SizedBox(height: 18),
                                Text(building.name, style: WfType.pageTitle),
                                const SizedBox(height: 10),
                                _info(Icons.location_on_outlined, _subtitle),
                                _info(Icons.schedule_rounded, _hours),
                                const SizedBox(height: 14),
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final compact =
                                        constraints.maxWidth < 350 ||
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(14) >
                                            18;
                                    final main = FilledButton.icon(
                                      onPressed: _openMap,
                                      icon: const Icon(
                                        Icons.apartment_outlined,
                                      ),
                                      label: const Text('Xem bản đồ 3D'),
                                    );
                                    final actions = Row(
                                      children: [
                                        Expanded(
                                          child: _detailAction(
                                            Icons.near_me_outlined,
                                            'Chỉ đường',
                                            widget.onStartDirections ??
                                                (_directions == null
                                                    ? null
                                                    : () =>
                                                          _open(_directions!)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _detailAction(
                                            _saved
                                                ? Icons.favorite_rounded
                                                : Icons.favorite_border_rounded,
                                            'Yêu thích',
                                            _savedReady && !_saving
                                                ? _toggleSaved
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _detailAction(
                                            Icons.open_in_new_rounded,
                                            'Website',
                                            _website == null
                                                ? null
                                                : () => _open(_website!),
                                          ),
                                        ),
                                      ],
                                    );
                                    return compact
                                        ? Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              main,
                                              const SizedBox(height: 10),
                                              actions,
                                            ],
                                          )
                                        : Row(
                                            children: [
                                              Expanded(flex: 5, child: main),
                                              const SizedBox(width: 8),
                                              Expanded(flex: 6, child: actions),
                                            ],
                                          );
                                  },
                                ),
                                const Divider(height: 34),
                                const Text(
                                  'Giới thiệu',
                                  style: WfType.sectionTitle,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  building.description?.trim().isNotEmpty ==
                                          true
                                      ? building.description!
                                      : 'Tòa nhà chưa cập nhật giới thiệu.',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.65,
                                    color: WfColors.textSecondary,
                                  ),
                                ),
                                ReferenceSection(
                                  'Cửa hàng & tiện ích',
                                  action: TextButton(
                                    onPressed: _openShops,
                                    child: const Text('Xem tất cả ›'),
                                  ),
                                ),
                                ReferenceSurface(
                                  onTap: _openShops,
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.storefront_outlined,
                                          color: _blue,
                                        ),
                                        const SizedBox(width: 12),
                                        const Expanded(
                                          child: Text(
                                            'Khám phá cửa hàng và tiện ích',
                                            style: TextStyle(fontSize: 14),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: _blue,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const Divider(height: 32),
                                const Text(
                                  'Thông tin liên hệ',
                                  style: WfType.sectionTitle,
                                ),
                                _contact(
                                  Icons.call_outlined,
                                  building.hotline ?? 'Chưa cập nhật hotline',
                                  building.hotline?.trim().isNotEmpty == true
                                      ? () => _open(
                                          Uri(
                                            scheme: 'tel',
                                            path: building.hotline,
                                          ),
                                        )
                                      : null,
                                ),
                                _contact(
                                  Icons.language_rounded,
                                  building.website ?? 'Chưa cập nhật website',
                                  _website == null
                                      ? null
                                      : () => _open(_website!),
                                ),
                                _contact(
                                  Icons.location_on_outlined,
                                  building.address.isEmpty
                                      ? 'Chưa cập nhật địa chỉ'
                                      : building.address,
                                  _directions == null
                                      ? null
                                      : () => _open(_directions!),
                                ),
                                RecommendationBlock(
                                  key: ValueKey('reco:${building.id}'),
                                  surface: RecommendationSurface.building,
                                  buildingId: building.id,
                                  building: building,
                                  source: widget.recommendationSource,
                                  layout: RecommendationLayout.list,
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _fullPage(BuildContext context) {
    final building = widget.building;
    final description = building.description?.trim();
    final hotline = building.hotline?.trim();
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: const ValueKey('building-details-scroll'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              _photos(),
              const SizedBox(height: 24),
              Text(
                building.name,
                style: const TextStyle(
                  fontSize: 26,
                  height: 1.18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.6,
                  color: Color(0xFF152235),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                building.address.isEmpty
                    ? 'Chưa cập nhật địa chỉ'
                    : building.address,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: Color(0xFF657183),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _pageMeta(Icons.schedule_outlined, _hours),
                  if (_distance != null)
                    _pageMeta(Icons.near_me_outlined, _distance!),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _pageAction(
                      Icons.near_me_outlined,
                      'Chỉ đường',
                      widget.onStartDirections ??
                          (_directions == null
                              ? null
                              : () => _open(_directions!)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _pageAction(
                      _saved
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      _saved ? 'Đã lưu' : 'Lưu địa điểm',
                      _savedReady && !_saving ? _toggleSaved : null,
                    ),
                  ),
                ],
              ),
              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: 30),
                _pageHeading('Về tòa nhà'),
                const SizedBox(height: 10),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    color: Color(0xFF526174),
                  ),
                ),
              ],
              const SizedBox(height: 30),
              _pageHeading('Khám phá bên trong'),
              const SizedBox(height: 12),
              Material(
                color: const Color(0xFFF3F5F7),
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _openShops,
                  child: const Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          color: Color(0xFF526174),
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cửa hàng & tiện ích',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF152235),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Xem danh sách địa điểm',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF657183),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF657183),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if ((hotline != null && hotline.isNotEmpty) ||
                  _website != null) ...[
                const SizedBox(height: 30),
                _pageHeading('Liên hệ'),
                const SizedBox(height: 8),
                if (hotline != null && hotline.isNotEmpty)
                  _pageContact(
                    Icons.call_outlined,
                    hotline,
                    () => _open(Uri(scheme: 'tel', path: hotline)),
                  ),
                if (_website != null)
                  _pageContact(
                    Icons.language_outlined,
                    _website!.host,
                    () => _open(_website!),
                  ),
              ],
              RecommendationBlock(
                key: ValueKey('reco:${building.id}'),
                surface: RecommendationSurface.building,
                buildingId: building.id,
                building: building,
                source: widget.recommendationSource,
                layout: RecommendationLayout.list,
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFEEF0F3))),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _openMap,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Xem bản đồ 3D',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pageHeading(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: Color(0xFF152235),
      letterSpacing: -.2,
    ),
  );

  Widget _pageMeta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: const Color(0xFF657183)),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, color: Color(0xFF526174)),
        ),
      ),
    ],
  );

  Widget _pageAction(IconData icon, String label, VoidCallback? onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF263A50),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          side: BorderSide.none,
          // Match the pill-shaped gradient supplied by DiscoveryTheme so the
          // white Material does not protrude at the corners.
          shape: const StadiumBorder(),
        ),
      );

  Widget _pageContact(IconData icon, String label, VoidCallback onTap) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, size: 20, color: const Color(0xFF657183)),
        title: Text(
          label,
          style: const TextStyle(fontSize: 14, color: Color(0xFF263A50)),
        ),
        trailing: const Icon(
          Icons.north_east_rounded,
          size: 16,
          color: Color(0xFF657183),
        ),
        onTap: onTap,
      );

  Widget _detailAction(IconData icon, String label, VoidCallback? onTap) =>
      OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          minimumSize: const Size(0, 58),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      );

  Widget _contact(IconData icon, String text, VoidCallback? onTap) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: Icon(icon, color: _blue),
        title: Text(
          text,
          style: const TextStyle(fontSize: 14, color: WfColors.textSecondary),
        ),
        trailing: onTap == null
            ? null
            : const Icon(Icons.chevron_right_rounded, size: 20),
      ),
      const Divider(height: 1),
    ],
  );

  Widget _info(IconData icon, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: WfColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: WfColors.textSecondary,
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
        height: ((MediaQuery.sizeOf(context).width - 40) * .625).clamp(
          160,
          280,
        ),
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
