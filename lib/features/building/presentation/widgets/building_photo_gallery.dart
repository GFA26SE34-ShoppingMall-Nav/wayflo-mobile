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
    return Image.network(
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
}) async {
  if (photos.isEmpty) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _BuildingPhotoViewer(
        photos: photos,
        initialIndex: initialIndex,
        title: title,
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
  });
  final List<BuildingPhoto> photos;
  final int initialIndex;
  final String title;
  @override
  State<_BuildingPhotoViewer> createState() => _BuildingPhotoViewerState();
}

class _BuildingPhotoViewerState extends State<_BuildingPhotoViewer> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: Scaffold(
      backgroundColor: WayFloTokens.textPrimary,
      appBar: AppBar(
        backgroundColor: WayFloTokens.textPrimary,
        foregroundColor: WayFloTokens.bgPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20
            ? 112
            : 76,
        leading: AppBackButton(
          tooltip: 'Đóng ảnh',
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Column(
          children: [
            Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WayFloTypography.headline,
            ),
            const SizedBox(height: 4),
            Text(
              '${_index + 1} / ${widget.photos.length}',
              style: WayFloTypography.body.copyWith(
                color: WayFloTokens.mediaLabelMuted,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: widget.photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => InteractiveViewer(
                  minScale: 1,
                  maxScale: 3,
                  child: Center(
                    child: SizedBox(
                      width: double.infinity,
                      child: BuildingPhotoImage(
                        photo: widget.photos[i],
                        decodeWidth: 900,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Text(
                'Chụm hai ngón để thu phóng',
                textAlign: TextAlign.center,
                style: WayFloTypography.caption.copyWith(
                  color: WayFloTokens.mediaLabelSecondary,
                ),
              ),
            ),
            if (widget.photos[_index].isMock)
              const Text(
                'Ảnh minh họa',
                style: TextStyle(color: WayFloTokens.mediaLabelSecondary),
              ),
            SizedBox(
              height: 32,
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < widget.photos.length; i++)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _index
                                ? WayFloTokens.bgPrimary
                                : WayFloTokens.mediaLabelFaint,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    ),
  );
}
