import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass_control.dart';

/// Shared material and touch geometry for assistant toolbar/composer actions.
class AssistantGlassIconButton extends StatelessWidget {
  const AssistantGlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = WayFloTokens.mapControlSize,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: LiquidGlassSurface(
      borderRadius: skyGlassPillRadius,
      tint: WayFloTokens.glassTint,
      boxShadow: WayFloTokens.shadowControl,
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          tooltip: label,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            foregroundColor: WayFloTokens.brandBlue,
            disabledForegroundColor: WayFloTokens.disabledLabel,
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: Icon(icon, size: WayFloTokens.space24),
        ),
      ),
    ),
  );
}

enum AssistantQrSource { camera, gallery, typed }

class AssistantQrSourceSheet extends StatelessWidget {
  const AssistantQrSourceSheet({super.key});
  @override
  Widget build(BuildContext context) => LiquidGlassSurface(
    borderRadius: WayFloTokens.radiusSheet,
    tint: WayFloTokens.glassTint,
    shadow: false,
    child: SafeArea(
      top: false,
      child: SheetScrollContent(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        header: [
          Center(
            child: Container(
              width: WayFloTokens.sheetHandleWidth,
              height: 4,
              decoration: const BoxDecoration(
                color: WayFloTokens.separatorOpaque,
                borderRadius: skyGlassPillRadius,
              ),
            ),
          ),
          const SizedBox(height: WayFloTokens.space12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Chọn điểm bắt đầu',
                  style: WayFloTypography.title2,
                ),
              ),
              const SizedBox(width: WayFloTokens.space8),
              AssistantGlassIconButton(
                icon: Icons.close_rounded,
                label: 'Đóng',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: WayFloTokens.space4),
          Text(
            'Dùng mã QR để xác định vị trí',
            style: WayFloTypography.subheadline.copyWith(
              color: WayFloTokens.textSecondary,
            ),
          ),
          const SizedBox(height: WayFloTokens.space20),
        ],
        children: [
          _sourceRow(
            context,
            AssistantQrSource.camera,
            'Quét mã QR',
            'Mở camera để quét mã',
            Icons.qr_code_scanner_rounded,
            primary: true,
          ),
          const SizedBox(height: WayFloTokens.space8),
          _sourceRow(
            context,
            AssistantQrSource.gallery,
            'Chọn ảnh có sẵn',
            'Từ thư viện ảnh',
            Icons.photo_library_outlined,
          ),
          const Divider(
            height: 1,
            indent: 60,
            color: WayFloTokens.separatorOpaque,
          ),
          _sourceRow(
            context,
            AssistantQrSource.typed,
            'Nhập mã dưới tem',
            'Ví dụ: K7Q2-M9XP',
            Icons.keyboard_outlined,
          ),
        ],
      ),
    ),
  );

  Widget _sourceRow(
    BuildContext context,
    AssistantQrSource source,
    String title,
    String subtitle,
    IconData icon, {
    bool primary = false,
  }) => Material(
    color: primary
        ? WayFloTokens.selectedFill.withValues(alpha: .6)
        : WayFloTokens.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: WayFloTokens.radiusControl,
      side: primary
          ? const BorderSide(color: WayFloTokens.lightAccent)
          : BorderSide.none,
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.pop(context, source),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: primary ? 12 : 4,
          vertical: 12,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: WayFloTokens.mapControlSize,
              child: primary
                  ? DecoratedBox(
                      decoration: const BoxDecoration(
                        color: WayFloTokens.brandBlue,
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      child: Icon(
                        icon,
                        size: WayFloTokens.space24,
                        color: WayFloTokens.textInverse,
                      ),
                    )
                  : LiquidGlassSurface(
                      borderRadius: WayFloTokens.radiusControl,
                      boxShadow: WayFloTokens.shadowControl,
                      child: Icon(
                        icon,
                        size: WayFloTokens.space24,
                        color: WayFloTokens.brandBlue,
                      ),
                    ),
            ),
            const SizedBox(width: WayFloTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: WayFloTypography.headline),
                  const SizedBox(height: WayFloTokens.space4),
                  Text(
                    subtitle,
                    style: WayFloTypography.footnote.copyWith(
                      color: WayFloTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: WayFloTokens.space8),
            const Icon(
              Icons.chevron_right_rounded,
              size: WayFloTokens.space24,
              color: WayFloTokens.brandBlue,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Consistent glass material, dismissal control and keyboard-safe layout for assistant sheets.
Future<T?> showAssistantGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: WayFloTokens.transparent,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusSheet,
      tint: WayFloTokens.glassTint,
      shadow: false,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                children: [
                  const Expanded(child: SizedBox()),
                  Container(
                    width: WayFloTokens.sheetHandleWidth,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: WayFloTokens.separatorOpaque,
                      borderRadius: skyGlassPillRadius,
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: AssistantGlassIconButton(
                        icon: Icons.close_rounded,
                        label: 'Đóng',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: builder(context)),
          ],
        ),
      ),
    ),
  ),
);
