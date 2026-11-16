import 'package:flutter/material.dart';
import '../network/wayflo_image_cache.dart';
import 'dash_visitor_ui.dart';

/// Decoding sizes may differ; the downloaded file remains shared on disk.
class WayFloNetworkImage extends StatefulWidget {
  const WayFloNetworkImage(
    this.url, {
    super.key,
    this.isLogo = false,
    this.width,
    this.height,
    this.fit,
    this.cacheWidth = 900,
    this.errorBuilder,
    this.frameBuilder,
    this.loadingBuilder,
    this.excludeFromSemantics = false,
  });
  final String url;
  final bool isLogo;
  final double? width, height;
  final BoxFit? fit;
  final int? cacheWidth;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageFrameBuilder? frameBuilder;
  final ImageLoadingBuilder? loadingBuilder;
  final bool excludeFromSemantics;
  @override
  State<WayFloNetworkImage> createState() => _WayFloNetworkImageState();
}

class _WayFloNetworkImageState extends State<WayFloNetworkImage> {
  bool _retrying = false;
  int _attempt = 0;
  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await WayFloImageCache.evict(widget.url);
    } catch (_) {
      // A failed cleanup must not disable the user's retry action.
    } finally {
      if (mounted) {
        setState(() {
          _retrying = false;
          _attempt++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Image(
    key: ValueKey((widget.url, _attempt)),
    image: WayFloImageCache.provider(widget.url, width: widget.cacheWidth),
    width: widget.width,
    height: widget.height,
    fit: widget.isLogo ? BoxFit.contain : widget.fit,
    excludeFromSemantics: widget.excludeFromSemantics,
    frameBuilder: widget.frameBuilder,
    loadingBuilder: widget.loadingBuilder,
    errorBuilder: (context, error, stack) => Semantics(
      button: true,
      label: 'Thử tải lại ảnh',
      child: InkWell(
        onTap: _retrying ? null : _retry,
        child:
            widget.errorBuilder?.call(context, error, stack) ??
            const ColoredBox(
              color: WayFloTokens.bgSecondary,
              child: Center(
                child: Icon(
                  Icons.refresh_rounded,
                  color: WayFloTokens.brandBlue,
                ),
              ),
            ),
      ),
    ),
  );
}
