import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// The startup indicator, also used inside buttons and compact controls.
class WayFloActivityIndicator extends StatefulWidget {
  const WayFloActivityIndicator({
    super.key,
    this.radius = 11,
    this.color = WayFloTokens.brandBlue,
    this.semanticLabel = 'Đang tải',
  });

  final double radius;
  final Color color;
  final String semanticLabel;

  @override
  State<WayFloActivityIndicator> createState() =>
      _WayFloActivityIndicatorState();
}

class _WayFloActivityIndicatorState extends State<WayFloActivityIndicator> {
  late AppLifecycleState? _lifecycle = WidgetsBinding.instance.lifecycleState;
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onStateChange: (state) => setState(() => _lifecycle = state),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticLabel,
    child: CupertinoActivityIndicator(
      radius: widget.radius,
      color: widget.color,
      animating:
          !MediaQuery.disableAnimationsOf(context) &&
          (_lifecycle == null ||
              _lifecycle == AppLifecycleState.resumed ||
              _lifecycle == AppLifecycleState.inactive),
    ),
  );
}

/// A centered loading state for pages, sheets and content sections.
class WayFloLoading extends StatelessWidget {
  const WayFloLoading({super.key, this.label = 'Đang tải…', this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WayFloTokens.space16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon case final glyph?)
              Icon(glyph, size: 24, color: WayFloTokens.brandBlue)
            else
              const WayFloActivityIndicator(),
            const SizedBox(height: WayFloTokens.space12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: WayFloTypography.caption,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Keeps Flutter's pull gesture and refresh lifecycle with the shared indicator.
class WayFloRefreshIndicator extends StatefulWidget {
  const WayFloRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  State<WayFloRefreshIndicator> createState() => _WayFloRefreshIndicatorState();
}

class _WayFloRefreshIndicatorState extends State<WayFloRefreshIndicator> {
  bool _visible = false;

  void _onStatus(RefreshIndicatorStatus? status) {
    final visible =
        status == RefreshIndicatorStatus.drag ||
        status == RefreshIndicatorStatus.armed ||
        status == RefreshIndicatorStatus.snap ||
        status == RefreshIndicatorStatus.refresh;
    if (visible != _visible) setState(() => _visible = visible);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      RefreshIndicator.noSpinner(
        onRefresh: widget.onRefresh,
        onStatusChange: _onStatus,
        child: widget.child,
      ),
      if (_visible)
        const PositionedDirectional(
          top: WayFloTokens.space12,
          start: 0,
          end: 0,
          child: IgnorePointer(
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WayFloTokens.bgPrimary,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(WayFloTokens.space8),
                  child: WayFloActivityIndicator(semanticLabel: 'Đang làm mới'),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
