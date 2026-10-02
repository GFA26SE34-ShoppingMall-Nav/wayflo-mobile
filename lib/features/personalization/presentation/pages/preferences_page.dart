import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/location_permission_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  static const _cuisines = <String>[
    'Món Việt',
    'Lẩu - Nướng',
    'Nhật',
    'Hàn',
    'Đồ ăn nhanh',
    'Chay',
  ];
  static const _budgets = <String>[
    'Dưới 100k',
    '100k - 300k',
    '300k - 600k',
    'Trên 600k',
  ];

  List<PoiCategory> _poiCategories = const [];
  bool _isLoadingCategories = true;
  String? _categoryError;

  @override
  void initState() {
    super.initState();
    _loadPoiCategories();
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

  void _toggle(Set<String> values, String value) {
    setState(
      () => values.contains(value) ? values.remove(value) : values.add(value),
    );
  }

  void _toggleInterest(PoiCategory category) {
    setState(() {
      final interests = widget.draft.interests;
      if (interests.containsKey(category.categoryId)) {
        interests.remove(category.categoryId);
      } else {
        interests[category.categoryId] = category.name;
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
    return SetupScaffold(
      title: 'Thiết lập sở thích',
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SetupStepHeader(step: 3, total: 3, trailing: '3/3'),
          const SizedBox(height: 14),
          const Text(
            'Bạn quan tâm điều gì?',
            style: TextStyle(
              color: setupText,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Chọn ít nhất một nhóm để WayFlo biết nên ưu tiên gì.',
            style: TextStyle(color: setupMuted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          const Text(
            'Danh mục quan tâm',
            style: TextStyle(
              color: setupText,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          _buildPoiCategories(),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Món bạn hay ăn',
                  style: TextStyle(
                    color: setupText,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: _cuisines
                      .map(
                        (item) => _ChoiceChip(
                          label: item,
                          selected: widget.draft.cuisines.contains(item),
                          onTap: () => _toggle(widget.draft.cuisines, item),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Mức chi tiêu thường thấy',
            style: TextStyle(
              color: setupText,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tính cho một người, một lần ghé',
            style: TextStyle(color: setupMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
                childAspectRatio: 2.2,
              ),
              itemCount: _budgets.length,
              itemBuilder: (_, index) {
                final item = _budgets[index];
                final selected = widget.draft.budget == item;
                return InkWell(
                  onTap: () => setState(() => widget.draft.budget = item),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFDDE7FF) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? setupBlue : const Color(0xFFE7EBF2),
                      ),
                    ),
                    child: Text(
                      item,
                      style: TextStyle(
                        color: selected ? setupBlue : setupText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SetupBottomActions(
            primaryText: 'Tiếp tục',
            primaryEnabled:
                widget.draft.interests.isNotEmpty &&
                widget.draft.budget != null,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
    );
  }

  Widget _buildPoiCategories() {
    if (_isLoadingCategories) {
      return const SizedBox(
        height: 42,
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (_categoryError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF2F2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFD14343),
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _categoryError!,
                style: const TextStyle(color: Color(0xFFD14343), fontSize: 12),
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
        style: TextStyle(color: setupMuted, fontSize: 12.5),
      );
    }

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: _poiCategories
          .map(
            (category) => _ChoiceChip(
              label: category.name,
              selected: widget.draft.interests.containsKey(category.categoryId),
              onTap: () => _toggleInterest(category),
            ),
          )
          .toList(),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? setupBlue : const Color(0xFFEEF3FC),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : setupText,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
