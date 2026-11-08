import 'package:flutter/material.dart';
import 'dash_visitor_ui.dart';

/// Approved Visitor tab system, scoped independently of Staff and map canvases.
const visitorTabBackground = WayFloTokens.bgTint;

class VisitorTabPage extends StatelessWidget {
  const VisitorTabPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });
  final String title, subtitle;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    child: DashAssetBackdrop(
      background: 'app-soft-blue-portrait.png',
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: WayFloTypography.title1),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: WayFloTypography.body.copyWith(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

class VisitorTextTabs extends StatelessWidget {
  const VisitorTextTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.underlined = false,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool underlined;
  @override
  Widget build(BuildContext context) => underlined
      ? Material(
          color: WayFloTokens.transparent,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: WayFloTokens.separatorOpaque),
              ),
            ),
            child: Row(
              children: [
                for (final (index, label) in labels.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == selected,
                      child: InkWell(
                        onTap: index == selected
                            ? null
                            : () => onSelected(index),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: WayFloTokens.space4,
                                  vertical: WayFloTokens.space12,
                                ),
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: WayFloTypography.body.copyWith(
                                    fontWeight: WayFloTypography.semibold,
                                    color: index == selected
                                        ? WayFloTokens.brandBlue
                                        : WayFloTokens.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: .65,
                              child: ColoredBox(
                                color: index == selected
                                    ? WayFloTokens.brandBlue
                                    : WayFloTokens.transparent,
                                child: const SizedBox(height: 2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        )
      : Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: WayFloTokens.radiusControl,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Row(
              children: [
                for (final (index, label) in labels.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == selected,
                      child: InkWell(
                        onTap: () => onSelected(index),
                        borderRadius: WayFloTokens.radiusControl,
                        child: AnimatedContainer(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : WayFloTokens.motionFast,
                          constraints: const BoxConstraints(minHeight: 44),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: index == selected
                                ? Theme.of(context).colorScheme.surface
                                : WayFloTokens.transparent,
                            borderRadius: WayFloTokens.radiusControl,
                            boxShadow: index == selected
                                ? WayFloTokens.shadowSoft
                                : null,
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: WayFloTypography.caption.copyWith(
                              fontWeight: WayFloTypography.semibold,
                              color: index == selected
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
}

enum VisitorArtworkKind { assistant, saved, offers }

/// Fill a quiet viewport on tall phones, but let content grow and scroll on
/// landscape/large text rather than constraining an empty-state Column.
class VisitorFillSpace extends StatelessWidget {
  const VisitorFillSpace({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) => SliverToBoxAdapter(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight:
              (constraints.viewportMainAxisExtent -
                      constraints.precedingScrollExtent)
                  .clamp(0, double.infinity),
        ),
        child: child,
      ),
    ),
  );
}

/// Small code-native artwork: decorative, not a screenshot replacing the UI.
class VisitorTabArtwork extends StatelessWidget {
  const VisitorTabArtwork({super.key, required this.kind, this.width = 150});
  final VisitorArtworkKind kind;
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: width * .76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _TabArtworkPainter(kind)),
          ),
          Positioned(
            right: width * .18,
            top: width * .16,
            child: Icon(
              kind == VisitorArtworkKind.offers
                  ? Icons.percent_rounded
                  : kind == VisitorArtworkKind.saved
                  ? Icons.favorite_rounded
                  : Icons.location_on_rounded,
              color: WfDashColors.primary,
              size: width * .28,
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: width * .15,
              color: WfDashColors.primary,
            ),
          ),
        ],
      ),
    ),
  );
}

class _TabArtworkPainter extends CustomPainter {
  const _TabArtworkPainter(this.kind);
  final VisitorArtworkKind kind;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 150, size.height / 114);
    final paint = Paint()..color = WayFloTokens.successFill;
    canvas.drawOval(const Rect.fromLTWH(8, 94, 134, 14), paint);
    if (kind == VisitorArtworkKind.offers) {
      canvas.save();
      canvas.translate(72, 60);
      canvas.rotate(-.25);
      paint.color = WayFloTokens.lightAccent;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-57, -29, 114, 58),
          const Radius.circular(7),
        ),
        paint,
      );
      paint.color = WayFloTokens.lightAccent;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-39, -29, 78, 58),
          const Radius.circular(3),
        ),
        paint,
      );
      paint.color = visitorTabBackground;
      canvas.drawCircle(const Offset(-57, 0), 7, paint);
      canvas.drawCircle(const Offset(57, 0), 7, paint);
      canvas.restore();
    } else {
      for (final (points, color) in [
        (
          [
            const Offset(18, 31),
            const Offset(55, 18),
            const Offset(55, 89),
            const Offset(18, 101),
          ],
          WayFloTokens.lightAccent,
        ),
        (
          [
            const Offset(55, 18),
            const Offset(94, 31),
            const Offset(94, 101),
            const Offset(55, 89),
          ],
          WayFloTokens.successFill,
        ),
        (
          [
            const Offset(94, 31),
            const Offset(129, 19),
            const Offset(129, 89),
            const Offset(94, 101),
          ],
          WayFloTokens.lightAccent,
        ),
      ]) {
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (final point in points.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        path.close();
        canvas.drawPath(path, paint..color = color);
      }
      paint
        ..color = WfDashColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (final x in [31.0, 41.0, 51.0, 61.0, 71.0]) {
        canvas.drawLine(
          Offset(x, 69 - (x - 50).abs() / 3),
          Offset(x + 3, 70 - (x - 50).abs() / 3),
          paint,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TabArtworkPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

class VisitorEmptyState extends StatelessWidget {
  const VisitorEmptyState({
    super.key,
    required this.kind,
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
  });
  final VisitorArtworkKind kind;
  final String title, message, action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        VisitorTabArtwork(kind: kind),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: WayFloTypography.title1,
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: WayFloTypography.body.copyWith(
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: WfDashColors.primary,
                foregroundColor: WayFloTokens.bgPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(action, textAlign: TextAlign.center),
            ),
          ),
        ),
      ],
    ),
  );
}
