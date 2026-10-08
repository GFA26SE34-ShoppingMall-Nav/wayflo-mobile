import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/preferences_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class VisitPurposePage extends StatefulWidget {
  const VisitPurposePage({
    super.key,
    required this.draft,
    required this.options,
  });

  final VisitorProfileDraft draft;
  final PersonalizationOptions options;

  @override
  State<VisitPurposePage> createState() => _VisitPurposePageState();
}

class _VisitPurposePageState extends State<VisitPurposePage> {
  IconData _purposeIcon(OptionItem item) {
    final code = item.code.trim().toUpperCase();

    // Keep the catalog visually scannable. These icons intentionally use
    // different silhouettes so they remain distinguishable at 20-24dp.
    final iconByCode = switch (code) {
      'QUICK_LUNCH' => Icons.lunch_dining_rounded,
      'WEEKEND_OUTING' => Icons.family_restroom_rounded,
      'WORK_STUDY' => Icons.local_cafe_rounded,
      'SHOPPING' => Icons.checkroom_rounded,
      'ENTERTAINMENT' => Icons.local_movies_rounded,
      'GROCERY' => Icons.local_grocery_store_rounded,
      'MEET_FRIENDS' => Icons.people_alt_rounded,
      'BUSINESS_MEETING' => Icons.business_center_rounded,
      'FAMILY_ACTIVITIES' => Icons.child_friendly_rounded,
      'HEALTH_WELLNESS' => Icons.favorite_rounded,
      'USE_SERVICES' => Icons.home_repair_service_rounded,
      'ATTEND_EVENT' => Icons.confirmation_number_rounded,
      'PICKUP_RETURN' => Icons.swap_horiz_rounded,
      'CELEBRATION_DINING' => Icons.cake_rounded,
      'QUICK_ERRANDS' => Icons.checklist_rounded,
      'EXPLORE_MALL' => Icons.explore_rounded,
      _ => null,
    };
    if (iconByCode != null) return iconByCode;

    final iconFromApi = personalizationOptionIcon(
      item.iconKey,
      fallback: Icons.flag_outlined,
    );

    // Prefer a valid icon key supplied by the API. Older API data does not
    // provide iconKey, so use the stable purpose code/title as a fallback.
    if (iconFromApi != Icons.flag_outlined) return iconFromApi;

    final title = item.title.trim().toLowerCase();

    if (code.contains('LUNCH') ||
        code.contains('DINING') ||
        code.contains('FOOD') ||
        title.contains('ăn trưa') ||
        title.contains('ăn uống')) {
      return Icons.lunch_dining_rounded;
    }
    if (code.contains('FAMILY') || title.contains('gia đình')) {
      return Icons.family_restroom_rounded;
    }
    if (code.contains('COFFEE') ||
        code.contains('WORK') ||
        title.contains('cà phê') ||
        title.contains('học bài')) {
      return Icons.local_cafe_rounded;
    }
    if (code.contains('FASHION') ||
        code.contains('APPAREL') ||
        title.contains('thời trang')) {
      return Icons.checkroom_rounded;
    }
    if (code.contains('MOVIE') ||
        code.contains('ENTERTAINMENT') ||
        title.contains('xem phim') ||
        title.contains('giải trí')) {
      return Icons.local_movies_rounded;
    }
    if (code.contains('GROCERY') ||
        code.contains('SUPERMARKET') ||
        title.contains('siêu thị')) {
      return Icons.local_grocery_store_rounded;
    }
    if (code.contains('FRIEND') || title.contains('bạn bè')) {
      return Icons.groups_rounded;
    }
    if (code.contains('SHOPPING') || title.contains('mua sắm')) {
      return Icons.shopping_bag_rounded;
    }

    return Icons.explore_outlined;
  }

  void _toggle(OptionItem item) {
    setState(() {
      if (widget.draft.visitPurposeCodes.contains(item.code)) {
        widget.draft.visitPurposeCodes.remove(item.code);
        widget.draft.visitPurposeTitles.remove(item.title);
      } else {
        widget.draft.visitPurposeCodes.add(item.code);
        widget.draft.visitPurposeTitles.add(item.title);
      }
    });
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PreferencesPage(draft: widget.draft, options: widget.options),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      title: 'Thiết lập trải nghiệm',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SetupStepHeader(step: 2, total: 3, trailing: ''),
          const SizedBox(height: 17),
          const Text(
            'Bạn thường đến trung tâm thương mại để làm gì?',
            style: TextStyle(
              color: setupText,
              fontSize: 25,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bạn có thể chọn nhiều mục đích để gợi ý phù hợp hơn.',
            style: TextStyle(color: setupMuted, fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: ListView.separated(
              itemCount: widget.options.visitPurposes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final item = widget.options.visitPurposes[index];
                return SetupOptionTile(
                  icon: _purposeIcon(item),
                  title: item.title,
                  selected: widget.draft.visitPurposeCodes.contains(item.code),
                  onTap: () => _toggle(item),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SetupBottomActions(
            primaryText: 'Tiếp tục',
            primaryEnabled: widget.draft.visitPurposeCodes.isNotEmpty,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
    );
  }
}
