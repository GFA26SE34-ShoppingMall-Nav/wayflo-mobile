import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Plays once when an existing, unsaved item becomes saved.
class WayFloFavoriteIcon extends StatefulWidget {
  const WayFloFavoriteIcon({
    super.key,
    required this.saved,
    this.size,
    this.color,
    this.placeholder,
  });

  final bool? saved;
  final double? size;
  final Color? color;
  final Widget? placeholder;

  @override
  State<WayFloFavoriteIcon> createState() => _WayFloFavoriteIconState();
}

class _WayFloFavoriteIconState extends State<WayFloFavoriteIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 55,
    ),
  ]).animate(_motion);

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: WayFloTokens.motionStandard,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant WayFloFavoriteIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.saved == false &&
        widget.saved == true &&
        !MediaQuery.disableAnimationsOf(context)) {
      _motion.forward(from: 0);
    } else if (widget.saved != true && _motion.isAnimating) {
      _motion.value = 1;
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon =
        widget.placeholder ??
        Icon(
          widget.saved == true
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: widget.size,
          color: widget.saved == true ? WayFloTokens.brandBlue : widget.color,
        );
    return MediaQuery.disableAnimationsOf(context)
        ? icon
        : ScaleTransition(scale: _scale, child: icon);
  }
}
