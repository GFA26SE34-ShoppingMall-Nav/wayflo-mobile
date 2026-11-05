import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

/// Blur is bounded to small controls, never to the map canvas.
class IndoorGlass extends StatelessWidget {
  const IndoorGlass({super.key, required this.child, this.radius = 20});
  final Widget child;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: ColoredBox(color: WayFloTokens.glassSurface, child: child),
    ),
  );
}

class IndoorMapHeader extends StatelessWidget implements PreferredSizeWidget {
  const IndoorMapHeader({
    super.key,
    required this.buildingName,
    required this.onBack,
    required this.onSearch,
    required this.onQr,
    required this.onHelp,
    required this.onOverview,
    required this.height,
    this.backLabel = 'Quay lại tòa nhà',
  });
  final String buildingName;
  final String backLabel;
  final VoidCallback onBack, onSearch, onQr, onHelp, onOverview;
  final double height;
  @override
  Size get preferredSize => Size.fromHeight(height);
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Row(
        children: [
          LiquidGlassSurface(
            borderRadius: BorderRadius.circular(26),
            child: IconButton(
              tooltip: backLabel,
              onPressed: onBack,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: WayFloTokens.brandBlue,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LiquidGlassSurface(
              borderRadius: BorderRadius.circular(26),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onSearch,
                      child: const SizedBox(
                        height: 48,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: WayFloTokens.textMuted,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tìm gian hàng, tiện ích…',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: WayFloTypography.compactBodySize,
                                    color: WayFloTokens.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quét QR điểm xuất phát',
                    onPressed: onQr,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 22,
                      color: WayFloTokens.brandBlue,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class IndoorMapHelp extends StatelessWidget {
  const IndoorMapHelp({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Khám phá bản đồ',
                  style: TextStyle(
                    fontSize: WayFloTypography.title2Size,
                    fontWeight: WayFloTypography.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Đóng hướng dẫn',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const _HelpRow(
            Icons.rotate_right_outlined,
            'Xoay bản đồ',
            'Xoay hai ngón để đổi hướng. Kéo một ngón để xoay trong 3D.',
          ),
          const _HelpRow(
            Icons.pinch_outlined,
            'Phóng to, thu nhỏ',
            'Chụm hoặc tách hai ngón.',
          ),
          const _HelpRow(
            Icons.touch_app_outlined,
            'Chọn địa điểm',
            'Chạm gian hàng hoặc chọn từ danh sách.',
          ),
          const _HelpRow(
            Icons.layers_outlined,
            'Đổi tầng',
            'Chọn tầng ở cạnh bản đồ.',
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Đã hiểu'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HelpRow extends StatelessWidget {
  const _HelpRow(this.icon, this.title, this.text);
  final IconData icon;
  final String title, text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: WayFloTokens.selectedFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: WayFloTokens.brandBlue, size: 23),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: WayFloTypography.calloutSize,
                  fontWeight: WayFloTypography.semibold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: const TextStyle(
                  fontSize: WayFloTypography.compactBodySize,
                  color: WayFloTokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
