import 'package:wayflo_mobile/features/visitor/presentation/assistant_glass_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import '../data/visit_plan_models.dart';
import '../data/visit_plan_source.dart';
import 'visit_plan_page.dart';

class VisitPlanSummary extends StatelessWidget {
  const VisitPlanSummary({
    super.key,
    required this.card,
    required this.onOpen,
    this.compact = false,
  });
  final AssistantItineraryCard card;
  final VoidCallback onOpen;
  final bool compact;
  @override
  Widget build(BuildContext context) => compact
      ? Card(
          color: WayFloTokens.bgPrimary,
          child: ListTile(
            leading: const Icon(Icons.update, color: WayFloTokens.actionBlue),
            title: const Text('Lộ trình trong tin nhắn trước'),
            subtitle: const Text(
              'Mở lộ trình hiện tại, không phải bản trong tin nhắn cũ',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpen,
          ),
        )
      : LiquidGlassSurface(
          borderRadius: WayFloTokens.radiusCard,
          boxShadow: WayFloTokens.shadowControl,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.route_outlined,
                      color: WayFloTokens.actionBlue,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(card.title, style: WayFloTypography.title3),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  [
                    card.subtitle,
                    '${card.stops.length} điểm dừng',
                    if (card.walkMinutes != null)
                      '~${card.walkMinutes} phút đi bộ',
                  ].where((s) => s.isNotEmpty).join(' · '),
                  style: WayFloTypography.caption,
                ),
                const SizedBox(height: 14),
                for (final (index, stop) in card.stops.take(3).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Text('${index + 1}', style: WayFloTypography.caption),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            stop.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WayFloTypography.body,
                          ),
                        ),
                        if (stop.floorName != null)
                          Text(
                            stop.floorName!,
                            style: WayFloTypography.caption,
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onOpen,
                  icon: Icon(
                    card.proposalId == null
                        ? Icons.arrow_forward
                        : Icons.compare_arrows,
                  ),
                  label: Text(
                    card.proposalId == null
                        ? 'Xem & chỉnh lộ trình'
                        : 'Xem đề xuất thay đổi',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Lộ trình hiện tại được đồng bộ khi bạn chỉnh sửa.',
                  style: WayFloTypography.caption,
                ),
              ],
            ),
          ),
        );
}

/// A short, optional brief. It becomes natural language for the existing agent,
/// never a second implementation of planning rules on the client.
class VisitBrief {
  const VisitBrief(this.message, this.routeMode);
  final String message, routeMode;
}

Future<VisitBrief?> showVisitBrief(BuildContext context) =>
    showAssistantGlassSheet<VisitBrief>(
      context: context,
      builder: (_) => const _VisitBrief(),
    );

class _VisitBrief extends StatefulWidget {
  const _VisitBrief();
  @override
  State<_VisitBrief> createState() => _VisitBriefState();
}

class _VisitBriefState extends State<_VisitBrief> {
  final selected = <String>{};
  int minutes = 120;
  RouteMode mode = RouteMode.fastest;

  static String _modeSentence(RouteMode mode) => switch (mode) {
    RouteMode.fastest => 'Đi đường nhanh nhất, thang nào cũng được. ',
    RouteMode.escalator => 'Mình chỉ muốn đi thang cuốn giữa các tầng. ',
    RouteMode.elevator => 'Cần đường đi không có bậc, chỉ đi thang máy. ',
  };

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Một buổi đi, theo cách của bạn',
            style: WayFloTypography.title2,
          ),
          const SizedBox(height: 8),
          const Text(
            'Chọn vài mong muốn. Bạn có thể đổi từng điểm sau.',
            style: WayFloTypography.subheadline,
          ),
          const SizedBox(height: 24),
          const Text('Bạn muốn làm gì?', style: WayFloTypography.headline),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final activity in [
                'Uống cà phê',
                'Mua sắm',
                'Ăn uống',
                'Vui chơi',
              ])
                WayFloFilterChip(
                  label: activity,
                  selected: selected.contains(activity),
                  onSelected: (value) => setState(() {
                    if (value) {
                      selected.add(activity);
                    } else {
                      selected.remove(activity);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Bạn có khoảng bao lâu?',
            style: WayFloTypography.headline,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final value in [60, 90, 120, 180])
                WayFloFilterChip(
                  label: '$value phút',
                  selected: value == minutes,
                  onSelected: (_) => setState(() => minutes = value),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Bạn muốn đi giữa các tầng thế nào?',
            style: WayFloTypography.headline,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final value in RouteMode.values)
                WayFloFilterChip(
                  label: value.label,
                  selected: value == mode,
                  onSelected: (_) => setState(() => mode = value),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(mode.hint, style: WayFloTypography.caption),
          const SizedBox(height: 20),
          WayFloButton(
            label: 'Lên lộ trình',
            onPressed: () => Navigator.pop(
              context,
              VisitBrief(
                'Lên lộ trình trong tòa nhà cho mình khoảng $minutes phút. '
                '${selected.isEmpty ? 'Mình chưa có mong muốn cụ thể, bạn gợi ý giúp. ' : 'Mình muốn ${selected.join(', ').toLowerCase()}. '}'
                '${_modeSentence(mode)}'
                'Chừa khoảng 10 phút dự phòng.',
                mode.code,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Không cần cấp quyền vị trí để xem bản nháp.',
            style: WayFloTypography.caption,
          ),
        ],
      ),
    ),
  );
}

class SavedVisitPlansPage extends StatefulWidget {
  const SavedVisitPlansPage({super.key, this.source});
  final VisitPlanSource? source;
  @override
  State<SavedVisitPlansPage> createState() => _SavedVisitPlansPageState();
}

class _SavedVisitPlansPageState extends State<SavedVisitPlansPage> {
  late final VisitPlanSource source =
      widget.source ?? ApiVisitPlanSource(AppDependencies.dioClient.dio);
  late Future<List<VisitPlan>> future = source.list();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const WayFloAppBar(title: 'Buổi đi đã lưu'),
    body: FutureBuilder<List<VisitPlan>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error is AppException
                        ? (snapshot.error as AppException).message
                        : 'Chưa tải được buổi đi.',
                  ),
                  TextButton(
                    onPressed: () => setState(() => future = source.list()),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          );
        }
        final plans = snapshot.data ?? [];
        if (plans.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Chưa có lộ trình nào. Vào Trợ lý và chọn “Lên lộ trình” để bắt đầu.',
              ),
            ),
          );
        }
        return WayFloRefreshIndicator(
          onRefresh: () async {
            setState(() => future = source.list());
            await future;
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: plans.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final plan = plans[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.route_outlined),
                  title: Text('${plan.stops.length} điểm · ${plan.mode.label}'),
                  subtitle: Text(
                    '${[?plan.day(), plan.start].join(' ')} · ${switch (plan.status) {
                      'ACTIVE' => 'Đang đi',
                      'PAUSED' => 'Tạm dừng',
                      'FINISHED' => 'Đã kết thúc',
                      _ => 'Bản nháp đã lưu',
                    }}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            VisitPlanPage(planId: plan.id, source: source),
                      ),
                    );
                    if (mounted) setState(() => future = source.list());
                  },
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
