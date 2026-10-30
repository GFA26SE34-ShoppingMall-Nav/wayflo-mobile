import 'dart:ui' as ui;
import 'package:flutter/material.dart';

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
      child: ColoredBox(color: const Color(0xEDFFFFFF), child: child),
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
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Column(
        children: [
          IndoorGlass(
            radius: 24,
            child: Row(
              children: [
                IconButton(
                  tooltip: backLabel,
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFF007AFF),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onSearch,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search,
                            size: 18,
                            color: Color(0xFF64748B),
                          ),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Tìm gian hàng, tiện ích…',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Quét QR điểm xuất phát',
                  onPressed: onQr,
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 22,
                    color: Color(0xFF007AFF),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: height - 52,
            child: Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    buildingName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Tùy chọn bản đồ',
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (v) => v == 'help' ? onHelp() : onOverview(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'help',
                      child: Text('Hướng dẫn xem 3D'),
                    ),
                    PopupMenuItem(
                      value: 'overview',
                      child: Text('Tổng quát 3D'),
                    ),
                  ],
                ),
              ],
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
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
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
            color: const Color(0xFFEAF4FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF007AFF), size: 23),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                text,
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
