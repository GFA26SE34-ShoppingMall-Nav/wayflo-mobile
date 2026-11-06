import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';

/// Search is a utility surface, so it uses a calm grouped background.
class SearchDiscoveryBackground extends StatelessWidget {
  const SearchDiscoveryBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: WayFloTokens.bgPrimary, child: child);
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
      color: WayFloTokens.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiquidGlassSurface(
                borderRadius: BorderRadius.circular(32),
                blurSigma: 16,
                tint: selected ? WayFloTokens.selectedFill : null,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(
                    icon,
                    size: 22,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: WayFloTypography.medium,
                  color: Theme.of(context).colorScheme.onSurface,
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
      color: selected
          ? Theme.of(context).colorScheme.primaryContainer
          : WayFloTokens.transparent,
      borderRadius: WayFloTokens.radiusControl,
      child: InkWell(
        onTap: onTap,
        borderRadius: WayFloTokens.radiusControl,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                searchCategoryIcon(category.name),
                size: 22,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: selected
                        ? WayFloTypography.semibold
                        : WayFloTypography.regular,
                    color: selected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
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
      color: Theme.of(context).colorScheme.surface,
      elevation: 0,
      shadowColor: WayFloTokens.shadowFloating,
      shape: RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusCard,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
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
              final fallback = ColoredBox(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Center(
                  child: Icon(
                    Icons.apartment_rounded,
                    color: Theme.of(context).colorScheme.primary,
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
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(fontWeight: WayFloTypography.semibold),
                        ),
                        if (address.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  address,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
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
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                    fontSize: WayFloTypography.cardTitleSize,
                    fontWeight: WayFloTypography.semibold,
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
                    child: Material(
                      color: WayFloTokens.bgPrimary,
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.grid_view_outlined,
                              color: WfDashColors.primary,
                              size: 22,
                            ),
                            title: const Text('Tất cả'),
                            trailing: Icon(
                              widget.selectedId == null
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: widget.selectedId == null
                                  ? WfDashColors.primary
                                  : WfDashColors.textSecondary,
                              size: 22,
                            ),
                            onTap: () => Navigator.pop(
                              context,
                              const SearchCategorySelection(null),
                            ),
                          ),
                          for (final category in _items)
                            SearchCategoryRow(
                              category: category,
                              selected:
                                  category.categoryId == widget.selectedId,
                              onTap: () => Navigator.pop(
                                context,
                                SearchCategorySelection(category),
                              ),
                            ),
                        ],
                      ),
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

/// Search-only field; callbacks preserve query/debounce ownership in the page.
class DiscoverySearchField extends StatefulWidget {
  const DiscoverySearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onSubmitted,
    this.onClear,
    this.onFilter,
    this.minimal = false,
    this.compact = false,
    this.focusNode,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged, onSubmitted;
  final VoidCallback? onClear, onFilter;
  final bool minimal;
  final bool compact;
  final FocusNode? focusNode;
  @override
  State<DiscoverySearchField> createState() => _DiscoverySearchFieldState();
}

class _DiscoverySearchFieldState extends State<DiscoverySearchField> {
  final _internalFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _internalFocus;
  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant DiscoverySearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocus).removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _internalFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: widget.minimal
              ? WayFloSearchField(
                  controller: widget.controller,
                  focusNode: _focus,
                  hint: widget.hint,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  trailing: widget.onClear == null
                      ? null
                      : WayFloIconButton(
                          label: 'Xóa tìm kiếm',
                          icon: Icons.cancel_rounded,
                          onPressed: widget.onClear,
                        ),
                )
              : LiquidGlassSurface(
                  borderRadius: BorderRadius.circular(26),
                  blurSigma: 22,
                  shadow: !widget.compact,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: widget.compact
                          ? WayFloTokens.controlHeight
                          : 62,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: widget.controller,
                            focusNode: _focus,
                            textInputAction: TextInputAction.search,
                            onChanged: widget.onChanged,
                            onSubmitted: widget.onSubmitted,
                            style: Theme.of(context).textTheme.bodyLarge,
                            decoration: InputDecoration(
                              hintText: widget.hint,
                              hintStyle: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(color: colors.onSurfaceVariant),
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 12,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                size: 27,
                                color: _focus.hasFocus
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              suffixIcon: widget.onClear == null
                                  ? null
                                  : IconButton(
                                      tooltip: 'Xóa tìm kiếm',
                                      onPressed: widget.onClear,
                                      icon: Icon(
                                        Icons.cancel_rounded,
                                        size: 20,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        if (widget.onFilter != null && !widget.minimal) ...[
                          SizedBox(
                            height: 30,
                            child: VerticalDivider(
                              width: 1,
                              thickness: .5,
                              color: colors.outlineVariant,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Lọc danh mục',
                            onPressed: widget.onFilter,
                            constraints: const BoxConstraints(
                              minWidth: 52,
                              minHeight: 62,
                            ),
                            icon: Icon(
                              Icons.tune_rounded,
                              color: colors.primary,
                              size: 25,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
        if (_focus.hasFocus) ...[
          const SizedBox(width: 4),
          TextButton(onPressed: _focus.unfocus, child: const Text('Hủy')),
        ],
      ],
    );
  }
}
