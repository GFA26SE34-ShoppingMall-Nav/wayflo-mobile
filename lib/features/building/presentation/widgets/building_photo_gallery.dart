import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'dart:ui' as ui;

import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/building_review.dart';

/// Bounded decoding keeps large BE uploads and local artwork off the full-size
/// image cache on low-memory phones. No new network-image dependency.
class BuildingPhotoImage extends StatelessWidget {
  const BuildingPhotoImage({
    super.key,
    required this.photo,
    this.decodeWidth = 900,
    this.fit = BoxFit.cover,
    this.fallback,
  });
  final BuildingPhoto photo;
  final int decodeWidth;
  final BoxFit fit;
  final Widget? fallback;
  @override
  Widget build(BuildContext context) {
    Widget frame(BuildContext context, Widget child, int? frame, bool sync) =>
        frame != null || sync
        ? child
        : fallback ??
              const ColoredBox(
                color: WayFloTokens.bgSecondary,
                child: Center(
                  child: Icon(
                    Icons.photo_outlined,
                    color: WayFloTokens.actionBlue,
                  ),
                ),
              );
    Widget error(BuildContext _, Object error, StackTrace? stack) =>
        fallback ??
        ColoredBox(
          color: WayFloTokens.bgSecondary,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  color: WayFloTokens.textMuted,
                ),
                SizedBox(height: 4),
                Text(
                  'Không tải được ảnh',
                  textAlign: TextAlign.center,
                  style: WayFloTypography.caption.copyWith(
                    color: WayFloTokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
    if (photo.isAsset) {
      return Image.asset(
        photo.source,
        fit: fit,
        cacheWidth: decodeWidth,
        errorBuilder: error,
        excludeFromSemantics: true,
        frameBuilder: frame,
      );
    }
    return WayFloNetworkImage(
      photo.source,
      fit: fit,
      cacheWidth: decodeWidth,
      excludeFromSemantics: true,
      errorBuilder: error,
      frameBuilder: frame,
    );
  }
}

Future<void> openBuildingPhotos(
  BuildContext context,
  List<BuildingPhoto> photos, {
  int initialIndex = 0,
  String title = 'Ảnh tòa nhà',
  bool initiallyFullscreen = false,
}) async {
  if (photos.isEmpty) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _BuildingPhotoViewer(
        photos: photos,
        initialIndex: initialIndex.clamp(0, photos.length - 1),
        title: title,
        initiallyFullscreen: initiallyFullscreen,
      ),
    ),
  );
}

class BuildingPhotoGallery extends StatefulWidget {
  const BuildingPhotoGallery({
    super.key,
    required this.photos,
    this.title = 'Ảnh trung tâm',
  });
  final String title;
  final List<BuildingPhoto> photos;
  @override
  State<BuildingPhotoGallery> createState() => _BuildingPhotoGalleryState();
}

class _BuildingPhotoGalleryState extends State<BuildingPhotoGallery> {
  void _open(int index) => openBuildingPhotos(
    context,
    widget.photos,
    initialIndex: index,
    title: widget.title,
  );

  Widget _tile(int index, {String? overlay}) => Semantics(
    button: true,
    label: 'Xem ảnh tòa nhà ${index + 1}',
    child: Material(
      color: WayFloTokens.bgSecondary,
      borderRadius: WayFloTokens.radiusControl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(index),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BuildingPhotoImage(photo: widget.photos[index]),
            if (overlay != null) ...[
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x99000000)],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Text(
                  overlay,
                  textAlign: TextAlign.center,
                  style: WayFloTypography.headline.copyWith(
                    color: WayFloTokens.textInverse,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) return const SizedBox.shrink();
    final count = widget.photos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Ảnh tòa nhà', style: WayFloTypography.headline),
            ),
            TextButton(
              onPressed: () => _open(0),
              child: const Text('Xem tất cả'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          key: const ValueKey('building-photo-mosaic'),
          height: (MediaQuery.sizeOf(context).width * .58).clamp(176, 240),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: count == 1 ? 1 : 3,
                child: _tile(0, overlay: count == 1 ? '1 ảnh' : null),
              ),
              if (count > 1) ...[
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: count == 2
                      ? _tile(1)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _tile(1)),
                            const SizedBox(height: 6),
                            Expanded(
                              child: _tile(
                                2,
                                overlay: count > 3 ? '+${count - 3} ảnh' : null,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
        if (widget.photos.any((p) => p.isMock))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Ảnh minh họa',
              style: WayFloTypography.caption.copyWith(
                color: WayFloTokens.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class _BuildingPhotoViewer extends StatefulWidget {
  const _BuildingPhotoViewer({
    required this.photos,
    required this.initialIndex,
    required this.title,
    required this.initiallyFullscreen,
  });
  final List<BuildingPhoto> photos;
  final int initialIndex;
  final String title;
  final bool initiallyFullscreen;
  @override
  State<_BuildingPhotoViewer> createState() => _BuildingPhotoViewerState();
}

class _BuildingPhotoViewerState extends State<_BuildingPhotoViewer> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  final _thumbnails = ScrollController();
  late int _index = widget.initialIndex;
  late bool _fullscreen = widget.initiallyFullscreen;
  bool _controlsVisible = true;
  bool _zoomed = false;
  bool get _canClose => !_fullscreen || widget.initiallyFullscreen;

  void _back() {
    if (_canClose) {
      Navigator.of(context).pop();
    } else {
      _setFullscreen(false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealThumbnail());
  }

  void _revealThumbnail() {
    if (!_thumbnails.hasClients) return;
    final position = _thumbnails.position;
    final target = (_index * 64 - (position.viewportDimension - 64) / 2)
        .clamp(0.0, position.maxScrollExtent)
        .toDouble();
    _thumbnails.animateTo(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  void _changePage(int index) {
    if (index == _index) return;
    setState(() {
      _index = index;
      _zoomed = false;
    });
    _revealThumbnail();
  }

  void _setFullscreen(bool value) {
    final selectedIndex = _index;
    setState(() {
      _fullscreen = value;
      _controlsVisible = true;
      _zoomed = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_pages.hasClients) _pages.jumpToPage(selectedIndex);
      if (!value) _revealThumbnail();
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _thumbnails.dispose();
    super.dispose();
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppBackButton(
          tooltip: _canClose ? 'Đóng ảnh' : 'Thoát toàn màn hình',
          onPressed: _back,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_fullscreen) ...[
                  Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: WayFloTypography.headline,
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  '${_index + 1} / ${widget.photos.length}',
                  key: const ValueKey('building-photo-counter'),
                  style: WayFloTypography.body.copyWith(
                    color: _fullscreen
                        ? WayFloTokens.textInverse
                        : WayFloTokens.textSecondary,
                  ),
                ),
                if (_fullscreen && widget.photos[_index].isMock)
                  Text(
                    'Ảnh minh họa',
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.textInverse,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppBackButton.targetSize + 8),
      ],
    ),
  );

  Widget _filmstrip() => SizedBox(
    height: 64,
    child: LayoutBuilder(
      builder: (context, box) {
        final contentWidth = widget.photos.length * 64.0;
        return ListView.builder(
          controller: _thumbnails,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: contentWidth < box.maxWidth
                ? (box.maxWidth - contentWidth) / 2
                : 12,
          ),
          itemCount: widget.photos.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Semantics(
              button: true,
              selected: i == _index,
              label: 'Xem ảnh ${i + 1} trên ${widget.photos.length}',
              child: Material(
                key: ValueKey('building-photo-thumbnail-$i'),
                color: WayFloTokens.bgPrimary,
                borderRadius: WayFloTokens.radiusControl,
                child: InkWell(
                  borderRadius: WayFloTokens.radiusControl,
                  onTap: () => _pages.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                  ),
                  child: Container(
                    width: 56,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: WayFloTokens.radiusControl,
                      border: Border.all(
                        width: 2,
                        color: i == _index
                            ? WayFloTokens.brandBlue
                            : WayFloTokens.transparent,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: BuildingPhotoImage(
                        photo: widget.photos[i],
                        decodeWidth: 144,
                        fallback: const ColoredBox(
                          color: WayFloTokens.bgTint,
                          child: Icon(
                            Icons.photo_outlined,
                            color: WayFloTokens.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _photoPage(int i) {
    final image = BuildingPhotoImage(
      photo: widget.photos[i],
      decodeWidth: _fullscreen ? 1600 : 1000,
      fit: BoxFit.contain,
    );
    if (_fullscreen) {
      return _ZoomableBuildingPhoto(
        key: ValueKey('building-photo-zoom-$i'),
        onTap: () => setState(() => _controlsVisible = !_controlsVisible),
        onDismiss: widget.initiallyFullscreen ? _back : null,
        onZoomChanged: (zoomed) {
          if (i == _index && _zoomed != zoomed) {
            setState(() => _zoomed = zoomed);
          }
        },
        child: image,
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Semantics(
          label: 'Ảnh ${i + 1} trên ${widget.photos.length}',
          child: ClipRRect(
            borderRadius: WayFloTokens.radiusCard,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                SizedBox(width: double.infinity, child: image),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filledTonal(
                    key: ValueKey('building-photo-expand-$i'),
                    tooltip: 'Xem toàn màn hình',
                    style: IconButton.styleFrom(
                      backgroundColor: WayFloTokens.glassSurface,
                      foregroundColor: WayFloTokens.textSecondary,
                      minimumSize: const Size.square(
                        WayFloTokens.minimumTouchTarget,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                    ),
                    onPressed: () => _setFullscreen(true),
                    icon: const Icon(Icons.fullscreen_rounded),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: _fullscreen
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: PopScope<void>(
        canPop: _canClose,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !_canClose) _setFullscreen(false);
        },
        child: Scaffold(
          backgroundColor: WayFloTokens.bgPrimary,
          body: Stack(
            fit: StackFit.expand,
            children: [
              _PhotoAmbientBackground(
                photo: widget.photos[_index],
                dark: _fullscreen,
              ),
              SafeArea(
                child: Column(
                  children: [
                    _fullscreen ? const SizedBox.shrink() : _header(),
                    Expanded(
                      child: PageView.builder(
                        key: const ValueKey('building-photo-pages'),
                        controller: _pages,
                        physics: _zoomed
                            ? const NeverScrollableScrollPhysics()
                            : null,
                        itemCount: widget.photos.length,
                        onPageChanged: _changePage,
                        itemBuilder: (_, i) => _photoPage(i),
                      ),
                    ),
                    if (!_fullscreen) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: Text(
                          widget.photos.length > 1
                              ? 'Vuốt để xem ảnh tiếp theo'
                              : 'Chạm nút mở rộng để thu phóng',
                          textAlign: TextAlign.center,
                          style: WayFloTypography.caption.copyWith(
                            color: WayFloTokens.textSecondary,
                          ),
                        ),
                      ),
                      _filmstrip(),
                      if (widget.photos[_index].isMock)
                        const Text(
                          'Ảnh minh họa',
                          style: WayFloTypography.caption,
                        ),
                      const SizedBox(height: 24),
                    ],
                  ],
                ),
              ),
              if (_fullscreen && _controlsVisible)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(bottom: false, child: _header()),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Blur only a small decoded image, isolated from the sharp interactive photo.
/// ImageFiltered avoids repeatedly sampling the entire moving screen.
class _PhotoAmbientBackground extends StatelessWidget {
  const _PhotoAmbientBackground({required this.photo, required this.dark});
  final BuildingPhoto photo;
  final bool dark;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: 28,
                  sigmaY: 28,
                  tileMode: ui.TileMode.clamp,
                ),
                child: BuildingPhotoImage(
                  photo: photo,
                  decodeWidth: 160,
                  fallback: const ColoredBox(color: WayFloTokens.selectedFill),
                ),
              ),
            ),
            ColoredBox(
              color: dark
                  ? WayFloTokens.mediaShadow
                  : WayFloTokens.bgPrimary.withValues(alpha: .84),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ZoomableBuildingPhoto extends StatefulWidget {
  const _ZoomableBuildingPhoto({
    super.key,
    required this.child,
    required this.onTap,
    required this.onZoomChanged,
    this.onDismiss,
  });
  final Widget child;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomChanged;
  final VoidCallback? onDismiss;
  @override
  State<_ZoomableBuildingPhoto> createState() => _ZoomableBuildingPhotoState();
}

class _ZoomableBuildingPhotoState extends State<_ZoomableBuildingPhoto> {
  final _transform = TransformationController();
  Offset _doubleTapPosition = Offset.zero;
  Offset? _dismissStart;
  double _pullDown = 0;
  bool get _zoomed => _transform.value.getMaxScaleOnAxis() > 1.01;
  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _doubleTap() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
    } else {
      _transform.value = Matrix4.translationValues(
        -_doubleTapPosition.dx * 1.5,
        -_doubleTapPosition.dy * 1.5,
        0,
      )..scaleByDouble(2.5, 2.5, 1, 1);
    }
    widget.onZoomChanged(_zoomed);
  }

  void _startPull(ScaleStartDetails details) {
    _dismissStart = details.pointerCount == 1 && !_zoomed
        ? details.focalPoint
        : null;
  }

  void _updatePull(ScaleUpdateDetails details) {
    final start = _dismissStart;
    if (start == null) return;
    if (details.pointerCount != 1 || _zoomed) {
      _dismissStart = null;
      if (_pullDown > 0) setState(() => _pullDown = 0);
      return;
    }
    final delta = details.focalPoint - start;
    final distance = delta.dy > delta.dx.abs() ? delta.dy : 0.0;
    if (_pullDown != distance) setState(() => _pullDown = distance);
  }

  void _endPull(ScaleEndDetails details) {
    if (_dismissStart == null) return;
    _dismissStart = null;
    if (_pullDown >= 100 ||
        (_pullDown >= 24 && details.velocity.pixelsPerSecond.dy > 650)) {
      widget.onDismiss?.call();
    } else if (_pullDown > 0) {
      setState(() => _pullDown = 0);
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.onTap,
    onDoubleTapDown: (details) => _doubleTapPosition = details.localPosition,
    onDoubleTap: _doubleTap,
    child: InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 4,
      panEnabled: _zoomed,
      onInteractionStart: widget.onDismiss == null ? null : _startPull,
      onInteractionUpdate: (details) {
        widget.onZoomChanged(_zoomed);
        _updatePull(details);
      },
      onInteractionEnd: widget.onDismiss == null ? null : _endPull,
      child: SizedBox.expand(
        child: Center(
          child: Transform.translate(
            offset: Offset(0, _pullDown),
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}
