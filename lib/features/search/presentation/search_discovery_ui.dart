import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';

/// Lightweight edge artwork: no photograph, bitmap decode or backdrop blur.
class SearchDiscoveryBackground extends StatelessWidget {
  const SearchDiscoveryBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF8FAFD),
    child: CustomPaint(painter: _EdgeArtwork(), child: child),
  );
}

class _EdgeArtwork extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .86)
      ..cubicTo(
        size.width * .5,
        size.height * .95,
        size.width * .85,
        size.height * .98,
        size.width,
        size.height * .68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFEAF2FF));
    final line = Path()
      ..moveTo(size.width * .35, size.height * .95)
      ..quadraticBezierTo(
        size.width * .88,
        size.height,
        size.width,
        size.height * .8,
      );
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFFDDEAFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _EdgeArtwork oldDelegate) => false;
}

IconData searchCategoryIcon(String name) {
  final key = name.toLowerCase();
  if (key.contains('cà phê') ||
      key.contains('coffee') ||
      key.contains('đồ uống')) {
    return Icons.local_cafe_outlined;
  }
  if (key.contains('ăn') || key.contains('ẩm thực') || key.contains('food')) {
    return Icons.restaurant_outlined;
  }
  if (key.contains('điện tử') || key.contains('công nghệ')) {
    return Icons.devices_outlined;
  }
  if (key.contains('mỹ phẩm') || key.contains('làm đẹp')) {
    return Icons.face_retouching_natural_outlined;
  }
  if (key.contains('vệ sinh') || key.contains('toilet')) {
    return Icons.wc_outlined;
  }
  if (key.contains('phim') ||
      key.contains('giải trí') ||
      key.contains('cinema')) {
    return Icons.movie_outlined;
  }
  if (key.contains('sách')) return Icons.menu_book_outlined;
  if (key.contains('sức khỏe') || key.contains('gym')) {
    return Icons.fitness_center_outlined;
  }
  if (key.contains('siêu thị')) return Icons.shopping_cart_outlined;
  return Icons.shopping_bag_outlined;
}

class SearchCategoryShortcut extends StatelessWidget {
  const SearchCategoryShortcut({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected
                      ? WfDashColors.primary
                      : const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 23,
                  color: selected ? Colors.white : WfDashColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: WfDashColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A wrapper distinguishes clearing the filter from dismissing the sheet.
class SearchCategorySelection {
  const SearchCategorySelection(this.category);
  final PoiCategoryModel? category;
}

class SearchCategoryRow extends StatelessWidget {
  const SearchCategoryRow({
    super.key,
    required this.category,
    required this.onTap,
    this.selected = false,
  });
  final PoiCategoryModel category;
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? const Color(0xFFEAF2FF) : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: WfDashColors.cardBorder)),
          ),
          child: Row(
            children: [
              Icon(
                searchCategoryIcon(category.name),
                size: 20,
                color: selected ? WfDashColors.primary : WfDashColors.text,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? WfDashColors.primary : WfDashColors.text,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: WfDashColors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Search result identity, using only the real API image and address.
class SearchBuildingResult extends StatelessWidget {
  const SearchBuildingResult({
    super.key,
    required this.name,
    required this.address,
    required this.onTap,
    this.imageUrl,
  });
  final String name, address;
  final String? imageUrl;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: WfDashColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, box) {
              final small =
                  box.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24;
              final size = small ? 56.0 : 72.0;
              const fallback = ColoredBox(
                color: Color(0xFFEAF2FF),
                child: Center(
                  child: Icon(
                    Icons.apartment_rounded,
                    color: WfDashColors.primary,
                    size: 28,
                  ),
                ),
              );
              return Row(
                children: [
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: size,
                        height: size,
                        child: imageUrl?.trim().isNotEmpty == true
                            ? Image.network(
                                imageUrl!,
                                fit: BoxFit.cover,
                                cacheWidth: 216,
                                errorBuilder: (_, _, _) => fallback,
                                loadingBuilder: (_, child, progress) =>
                                    progress == null ? child : fallback,
                              )
                            : fallback,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: WfDashColors.text,
                          ),
                        ),
                        if (address.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  address,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: WfDashColors.primary,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class SearchCategorySheet extends StatefulWidget {
  const SearchCategorySheet({
    super.key,
    required this.categories,
    required this.loader,
    this.selectedId,
    this.onLoaded,
  });
  final List<PoiCategoryModel> categories;
  final String? selectedId;
  final Future<List<PoiCategoryModel>> Function() loader;
  final ValueChanged<List<PoiCategoryModel>>? onLoaded;
  @override
  State<SearchCategorySheet> createState() => _SearchCategorySheetState();
}

class _SearchCategorySheetState extends State<SearchCategorySheet> {
  late List<PoiCategoryModel> _items = widget.categories;
  bool _loading = false, _failed = false;
  @override
  void initState() {
    super.initState();
    if (_items.isEmpty) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await widget.loader();
      if (!mounted) return;
      setState(() => _items = items);
      widget.onLoaded?.call(items);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: WfDashColors.cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Danh mục',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: WfDashColors.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Đóng danh mục',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          Flexible(
            child: _loading
                ? const SizedBox(
                    height: 120,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _failed
                ? SizedBox(
                    height: 140,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Chưa tải được danh mục.'),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _items.isEmpty
                ? const SizedBox(
                    height: 120,
                    child: Center(child: Text('Chưa có danh mục.')),
                  )
                : SingleChildScrollView(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final columns =
                            box.maxWidth < 260 ||
                                MediaQuery.textScalerOf(context).scale(14) > 22
                            ? 1
                            : 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 0,
                          children: [
                            for (final category in _items)
                              SizedBox(
                                width:
                                    (box.maxWidth - (columns - 1) * 8) /
                                    columns,
                                child: SearchCategoryRow(
                                  category: category,
                                  selected:
                                      category.categoryId == widget.selectedId,
                                  onTap: () => Navigator.pop(
                                    context,
                                    SearchCategorySelection(category),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, const SearchCategorySelection(null)),
            child: const Text('Bỏ lọc'),
          ),
        ],
      ),
    ),
  );
}
