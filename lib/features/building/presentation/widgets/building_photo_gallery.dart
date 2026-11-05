import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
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
        const ColoredBox(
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
                  style: TextStyle(
                    fontSize: WayFloTypography.captionSize,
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
  final _pages = PageController(viewportFraction: .94);
  int _index = 0;
  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) return const SizedBox.shrink();
    final index = _index.clamp(0, widget.photos.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: (MediaQuery.sizeOf(context).width * .43).clamp(136, 210),
          child: Stack(
            children: [
              PageView.builder(
                key: const ValueKey('building-photo-carousel'),
                controller: _pages,
                padEnds: false,
                itemCount: widget.photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    button: true,
                    label: 'Xem ảnh tòa nhà ${i + 1}',
                    child: InkWell(
                      onTap: () => openBuildingPhotos(
                        context,
                        widget.photos,
                        initialIndex: i,
                        title: widget.title,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: BuildingPhotoImage(photo: widget.photos[i]),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 24,
                bottom: 10,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: WayFloTokens.textPrimary.withValues(alpha: .65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        '${index + 1}/${widget.photos.length}',
                        style: const TextStyle(
                          color: WayFloTokens.bgPrimary,
                          fontSize: WayFloTypography.captionSize,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.photos.any((p) => p.isMock))
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Ảnh minh họa',
              style: TextStyle(
                fontSize: WayFloTypography.captionSize,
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
  Widget build(BuildContext context) => MapExperienceTheme(
    child: Scaffold(
      backgroundColor: WayFloTokens.textPrimary,
      appBar: AppBar(
        backgroundColor: WayFloTokens.textPrimary,
        foregroundColor: WayFloTokens.bgPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20
            ? 112
            : 76,
        leading: IconButton(
          tooltip: 'Đóng ảnh',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Column(
          children: [
            Text(
              widget.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: WayFloTypography.bodySize,
                fontWeight: WayFloTypography.semibold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_index + 1} / ${widget.photos.length}',
              style: const TextStyle(
                fontSize: WayFloTypography.compactBodySize,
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
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Text(
                'Chụm hai ngón để thu phóng',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: WayFloTokens.mediaLabelSecondary,
                  fontSize: WayFloTypography.footnoteSize,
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
