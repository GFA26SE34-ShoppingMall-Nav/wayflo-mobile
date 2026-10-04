import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/profile_ready_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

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
        builder: (_) => ProfileReadyPage(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      title: 'Thiết lập sở thích',
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SetupStepHeader(step: 3, total: 3, trailing: '3/3'),
          const SizedBox(height: 18),
          const Text(
            'Bạn quan tâm tới danh mục nào?',
            style: TextStyle(
              color: setupText,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Chọn các danh mục thương mại bạn thường ghé thăm để WayFlo gợi ý chính xác nhất.',
            style: TextStyle(color: setupMuted, fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: SingleChildScrollView(
              child: _buildPoiCategories(),
            ),
          ),
          const SizedBox(height: 14),
          SetupBottomActions(
            primaryText: 'Hoàn tất',
            primaryEnabled: widget.draft.preferredCategoryIds.isNotEmpty,
            onPrimary: _next,
            onSkip: _next,
          ),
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
          color: const Color(0xFFFFF2F2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFD14343),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _categoryError!,
                style: const TextStyle(color: Color(0xFFD14343), fontSize: 13),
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
        style: TextStyle(color: setupMuted, fontSize: 13),
      );
    }

    return Wrap(
      spacing: 9,
      runSpacing: 10,
      children: _poiCategories
          .map(
            (category) => _ChoiceChip(
              label: category.name,
              selected: widget.draft.preferredCategoryIds.contains(category.categoryId),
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
