import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/location_permission_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({
    super.key,
    required this.draft,
    required this.options,
  });

  final VisitorProfileDraft draft;
  final PersonalizationOptions options;

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  List<PoiCategory> _poiCategories = const [];
  bool _isLoadingCategories = true;
  String? _categoryError;

  @override
  void initState() {
    super.initState();
    _poiCategories = widget.options.poiCategories;
    _isLoadingCategories = false;
    if (_poiCategories.isEmpty) {
      _loadPoiCategories();
    }
  }

  Future<void> _loadPoiCategories() async {
    setState(() {
      _isLoadingCategories = true;
      _categoryError = null;
    });

    final result = await AppDependencies.getPoiCategories();
    if (!mounted) return;

    switch (result) {
      case Success<List<PoiCategory>>(:final data):
        setState(() {
          _poiCategories = data;
          _isLoadingCategories = false;
        });
      case ResultFailure<List<PoiCategory>>(:final failure):
        setState(() {
          _categoryError = failure.message;
          _isLoadingCategories = false;
        });
    }
  }

  void _toggleInterest(PoiCategory category) {
    setState(() {
      final ids = widget.draft.preferredCategoryIds;
      final names = widget.draft.preferredCategoryNames;
      if (ids.contains(category.categoryId)) {
        ids.remove(category.categoryId);
        names.remove(category.categoryId);
      } else {
        ids.add(category.categoryId);
        names[category.categoryId] = category.name;
      }
    });
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationPermissionPage(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashSetupPage(
      background: 'ice-minimal-portrait.png',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SetupBottomActions(
            horizontal: true,
            primaryText: 'Hoàn tất',
            primaryEnabled: widget.draft.preferredCategoryIds.isNotEmpty,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashSetupBack(),
          const SizedBox(height: 16),
          const SetupStepHeader(step: 3, total: 3, trailing: ''),
          const SizedBox(height: 20),
          const DashSetupHeading(
            'Bạn quan tâm điều gì?',
            'Chọn những lĩnh vực bạn yêu thích để WayFlo gợi ý địa điểm phù hợp hơn cho bạn.',
          ),
          const SizedBox(height: 16),
          _buildPoiCategories(),
          const SizedBox(height: 12),
          if (widget.draft.preferredCategoryIds.isNotEmpty) ...[
            DashVisitorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đã chọn ${widget.draft.preferredCategoryIds.length} lĩnh vực',
                    style: WfDashType.cardTitle,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in _poiCategories.where(
                        (item) => widget.draft.preferredCategoryIds.contains(
                          item.categoryId,
                        ),
                      ))
                        InputChip(
                          label: Text(category.name),
                          onDeleted: () => _toggleInterest(category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildPoiCategories() {
    if (_isLoadingCategories) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    if (_categoryError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: WfDashColors.dangerBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: WfDashSemantic.dangerText,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _categoryError!,
                style: const WfDashTextStyle.body(
                  color: WfDashSemantic.dangerText,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadPoiCategories,
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (_poiCategories.isEmpty) {
      return const Text(
        'Hệ thống chưa có danh mục POI.',
        style: WfDashTextStyle.body(color: setupMuted),
      );
    }

    return Column(
      children: [
        for (final category in _poiCategories)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SetupOptionTile(
              compact: true,
              multiSelect: true,
              title: category.name,
              icon: _categoryIcon(category),
              selected: widget.draft.preferredCategoryIds.contains(
                category.categoryId,
              ),
              onTap: () => _toggleInterest(category),
            ),
          ),
      ],
    );
  }

  IconData _categoryIcon(PoiCategory category) {
    final name = category.name.toLowerCase();
    if (name.contains('cà phê') || name.contains('đồ uống')) {
      return Icons.local_cafe_outlined;
    }
    if (name.contains('ẩm thực') || name.contains('ăn uống')) {
      return Icons.restaurant_outlined;
    }
    if (name.contains('thời trang')) return Icons.checkroom_outlined;
    if (name.contains('điện ảnh') || name.contains('phim')) {
      return Icons.local_movies_outlined;
    }
    if (name.contains('sức khỏe') ||
        name.contains('gym') ||
        category.iconUrl == 'gym-icon' ||
        category.iconUrl == 'fitness-icon') {
      return Icons.fitness_center_outlined;
    }
    if (name.contains('siêu thị')) return Icons.local_grocery_store_outlined;
    return personalizationOptionIcon(
      category.iconUrl,
      fallback: Icons.category_outlined,
    );
  }
}
