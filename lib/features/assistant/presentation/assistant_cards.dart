import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';

/// Height of the row that holds the cards under an assistant answer.
const assistantCardRowHeight = 204.0;
const _cardWidth = 252.0;

/// Large text uses a vertical shelf so card content can grow naturally.
class AssistantCardShelf extends StatelessWidget {
  const AssistantCardShelf({
    super.key,
    required this.cards,
    required this.onTap,
  });
  final List<AssistantCard> cards;
  final ValueChanged<AssistantCard> onTap;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(14) > 18) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AssistantCardTile(card: card, onTap: () => onTap(card)),
            ),
        ],
      );
    }
    return SizedBox(
      height: assistantCardRowHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) =>
            AssistantCardTile(card: cards[i], onTap: () => onTap(cards[i])),
      ),
    );
  }
}

const _eventTypes = {
  'ENTERTAINMENT': 'Giải trí',
  'SALE': 'Khuyến mãi',
  'EXHIBITION': 'Triển lãm',
  'WORKSHOP': 'Workshop',
  'STORE_OPENING': 'Khai trương',
  'COMMUNITY': 'Cộng đồng',
};

String? eventTypeLabel(String? type) => type == null ? null : _eventTypes[type];

/// "10:00 – 19:00 · 16/10", or both dates when the event runs over several days.
String? eventTimeText(DateTime? start, DateTime? end) {
  if (start == null || end == null) return null;
  final from = start.toLocal(), to = end.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  String clock(DateTime t) => '${two(t.hour)}:${two(t.minute)}';
  String day(DateTime t) => '${two(t.day)}/${two(t.month)}';
  if (from.year == to.year && from.month == to.month && from.day == to.day) {
    return '${clock(from)} – ${clock(to)} · ${day(from)}';
  }
  return '${day(from)} ${clock(from)} – ${day(to)} ${clock(to)}';
}

/// One card under an assistant answer: a place, an event or a building.
class AssistantCardTile extends StatelessWidget {
  const AssistantCardTile({super.key, required this.card, required this.onTap});

  final AssistantCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => switch (card) {
    final AssistantPoiCard poi => _poi(poi),
    final AssistantEventCard event => _event(event),
    final AssistantBuildingCard building => _building(building),
    final AssistantRouteCard route => AssistantRouteTile(
      card: route,
      onOpen: onTap,
    ),
    final AssistantAmenityCard amenity => _amenity(amenity),
    final AssistantItineraryCard visit => AssistantItineraryTile(
      card: visit,
      onOpenStop: (_) => onTap(),
    ),
  };

  static const _amenityIcons = {
    'RESTROOM': Icons.wc_rounded,
    'ELEVATOR': Icons.elevator_rounded,
    'ESCALATOR': Icons.escalator_rounded,
    'STAIRS': Icons.stairs_rounded,
  };

  Widget _amenity(AssistantAmenityCard amenity) => _Shell(
    onTap: onTap,
    image: _Cover(
      url: null,
      icon: _amenityIcons[amenity.kind] ?? Icons.place_rounded,
      child: null,
    ),
    title: amenity.title,
    lines: [
      if (amenity.floorName != null)
        amenity.floorName!
      else if (amenity.subtitle.isNotEmpty)
        amenity.subtitle,
      if (amenity.minutes != null)
        [
          '${amenity.minutes} phút đi bộ',
          if (amenity.distanceM != null) '${amenity.distanceM} m',
        ].join(' · '),
    ],
  );

  Widget _poi(AssistantPoiCard poi) {
    final where = [
      if (poi.floorName != null) poi.floorName!,
      if (poi.buildingName != null) poi.buildingName!,
    ].join(' · ');
    final meta = [
      if (poi.category != null) poi.category!,
      if (poi.rating != null) '★ ${poi.rating!.toStringAsFixed(1)}',
    ].join(' · ');
    return _Shell(
      onTap: onTap,
      image: _Cover(
        url: poi.imageUrl,
        icon: Icons.storefront_rounded,
        child: null,
      ),
      title: poi.title,
      lines: [
        if (meta.isNotEmpty) meta,
        if (where.isNotEmpty)
          where
        else if (poi.subtitle.isNotEmpty)
          poi.subtitle,
      ],
      footer: _statusRow(poi.openNow, poi.hoursToday),
    );
  }

  Widget _event(AssistantEventCard event) {
    final type = eventTypeLabel(event.eventType);
    final time = eventTimeText(event.startTime, event.endTime);
    final where = [
      if (event.venueName != null) event.venueName!,
      if (event.buildingName != null) event.buildingName!,
    ].join(' · ');
    final live = event.live;
    return _Shell(
      onTap: onTap,
      image: _Cover(
        url: event.imageUrl,
        icon: Icons.event_rounded,
        child: null,
      ),
      title: event.title,
      lines: [
        if (time != null)
          time
        else if (event.subtitle.isNotEmpty)
          event.subtitle,
        if (where.isNotEmpty) where,
      ],
      footer: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          if (type != null)
            _Pill(type, WfColors.backgroundSelected, AppColors.primary),
          if (live != null)
            _Pill(
              live ? 'Đang diễn ra' : 'Sắp diễn ra',
              WfColors.backgroundSelected,
              AppColors.primary,
            ),
        ],
      ),
    );
  }

  Widget _building(AssistantBuildingCard building) => _Shell(
    onTap: onTap,
    image: _Cover(
      url: building.imageUrl,
      icon: Icons.apartment_rounded,
      child: null,
    ),
    title: building.title,
    lines: [if (building.subtitle.isNotEmpty) building.subtitle],
    footer: _statusRow(
      building.openNow,
      building.hours,
      closedLabel: 'Đã đóng cửa',
    ),
  );

  Widget? _statusRow(
    bool? open,
    String? hours, {
    String closedLabel = 'Đã đóng',
  }) {
    if (open == null && hours == null) return null;
    return Row(
      children: [
        if (open != null) ...[
          _Pill(
            open ? 'Đang mở' : closedLabel,
            open ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
            open ? const Color(0xFF166534) : const Color(0xFF991B1B),
          ),
          const SizedBox(width: 6),
        ],
        if (hours != null)
          Expanded(
            child: Text(
              hours,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({
    required this.onTap,
    required this.image,
    required this.title,
    required this.lines,
    this.footer,
  });

  final VoidCallback onTap;
  final Widget image;
  final String title;
  final List<String> lines;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: WfColors.borderDefault),
    ),
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: _cardWidth,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox.square(dimension: 56, child: image),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        for (final line in lines)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              line,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (footer != null)
                Padding(padding: const EdgeInsets.only(top: 10), child: footer),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Xem',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The picture on top of a card, or a soft placeholder with an icon when there is none.
class _Cover extends StatelessWidget {
  const _Cover({required this.url, required this.icon, required this.child});

  final String? url;
  final IconData icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final placeholder = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [WfColors.backgroundSelected, WfColors.backgroundSubtle],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: 30,
          color: AppColors.primary.withValues(alpha: 0.55),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url == null)
          placeholder
        else
          Image.network(
            url!,
            fit: BoxFit.cover,
            cacheWidth: 520,
            errorBuilder: (_, _, _) => placeholder,
            loadingBuilder: (_, image, progress) =>
                progress == null ? image : placeholder,
          ),
        ?child,
      ],
    );
  }
}

/// "2 giờ 43 phút", "45 phút".
String durationText(int minutes) {
  final hours = minutes ~/ 60, rest = minutes % 60;
  if (hours == 0) return '$rest phút';
  return rest == 0 ? '$hours giờ' : '$hours giờ $rest phút';
}

/// A visit of several stops in order, with the times at each; a stop opens on the map.
class AssistantItineraryTile extends StatelessWidget {
  const AssistantItineraryTile({
    super.key,
    required this.card,
    required this.onOpenStop,
    this.onAction,
  });

  final AssistantItineraryCard card;
  final ValueChanged<AssistantItineraryStop> onOpenStop;

  /// A quick change tapped; null hides them (an older card of the chat).
  final ValueChanged<AssistantCardAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final facts = [
      if (card.totalMinutes != null) 'Tổng ${durationText(card.totalMinutes!)}',
      if (card.walkMinutes != null) 'Đi bộ ${durationText(card.walkMinutes!)}',
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WfColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.route_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  card.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final fact in facts)
                  _Pill(fact, AppColors.surfaceSoft, AppColors.primary),
              ],
            ),
          ],
          const SizedBox(height: 6),
          for (final (i, stop) in card.stops.indexed)
            InkWell(
              onTap: () => onOpenStop(stop),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${stop.stage ?? i + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  [
                                    stop.title,
                                    if (stop.floorName != null) stop.floorName!,
                                  ].join(' · '),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (_badges[stop.badge] case final String badge)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: _Pill(
                                    badge,
                                    AppColors.surfaceSoft,
                                    AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            [
                              if (stop.arriveAt != null && stop.leaveAt != null)
                                '${stop.arriveAt}–${stop.leaveAt}',
                              if (stop.purpose != null) stop.purpose!,
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (stop.overlapsStage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                'Cùng lúc với điểm ${stop.overlapsStage}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          if (onAction != null && card.actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final action in card.actions)
                  OutlinedButton(
                    onPressed: () => onAction!(action),
                    child: Text(action.label),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

const _badges = {'NEW': 'Mới', 'CHANGED': 'Đã đổi'};

const _rideNames = {
  'elevator': 'Thang máy',
  'escalator': 'Thang cuốn',
  'stairs': 'Thang bộ',
};

/// Steps shown in the chat; the map shows every one.
const _shownSteps = 4;

/// The walk the assistant worked out: how long, which rides, the first steps, and the button that opens it on the map.
class AssistantRouteTile extends StatelessWidget {
  const AssistantRouteTile({
    super.key,
    required this.card,
    required this.onOpen,
  });

  final AssistantRouteCard card;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final rides = <String>{
      for (final ride in card.rides)
        if (_rideNames[ride] case final String name) name,
    }.join(', ');
    final facts = [
      if (card.minutes != null) '${card.minutes} phút',
      if (card.distanceM != null) '${card.distanceM} m',
      if (card.rides.isEmpty) 'Cùng tầng' else rides,
      if (card.toFloorName != null) card.toFloorName!,
    ];
    final steps = card.steps.take(_shownSteps).toList();
    final more = card.steps.length - steps.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WfColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.directions_walk_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đường tới ${card.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (card.fromLabel != null)
                      Text(
                        'Từ ${card.fromLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final fact in facts)
                _Pill(fact, AppColors.surfaceSoft, AppColors.primary),
            ],
          ),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final (i, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${i + 1}.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        step,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (more > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 20),
                child: Text(
                  'và $more bước nữa trên bản đồ',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
          for (final warning in card.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Đi vòng qua chỗ đang chặn: $warning',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (card.endsBeside)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Bản vẽ chưa có lối vào nơi này: đường đi dẫn tới ngay cạnh.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.map_rounded, size: 18),
              label: const Text('Xem đường đi trên bản đồ'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.background, this.foreground);

  final String label;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: foreground,
      ),
    ),
  );
}

/// Details of an event the visitor tapped: the card's facts at once, the description once the building service answers.
Future<void> showAssistantEventSheet(
  BuildContext context,
  AssistantEventCard event, {
  VoidCallback? onOpenMap,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _EventSheet(event: event, onOpenMap: onOpenMap),
);

class _EventSheet extends StatefulWidget {
  const _EventSheet({required this.event, this.onOpenMap});

  final AssistantEventCard event;
  final VoidCallback? onOpenMap;

  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  late final Future<Map<String, dynamic>?> _detail = _load();

  Future<Map<String, dynamic>?> _load() async {
    final buildingId = widget.event.buildingId;
    if (buildingId == null) return null;
    try {
      final response = await AppDependencies.dioClient.dio
          .get<Map<String, dynamic>>(
            // The visitor's view of the event: an approved one that is on or coming.
            '/api/v1/buildings/$buildingId/events/live/${widget.event.eventId}',
          );
      final data = response.data?['data'];
      return data is Map<String, dynamic> ? data : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final type = eventTypeLabel(event.eventType);
    final time = eventTimeText(event.startTime, event.endTime);
    final where = [
      if (event.venueName != null) event.venueName!,
      if (event.buildingName != null) event.buildingName!,
    ].join(' · ');
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: FutureBuilder<Map<String, dynamic>?>(
            future: _detail,
            builder: (context, snapshot) {
              final data = snapshot.data;
              final banner = _https(data?['bannerUrl']) ?? event.imageUrl;
              final description = data?['description']?.toString().trim();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (banner != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.network(
                            banner,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (type != null)
                        _Pill(
                          type,
                          WfColors.backgroundSelected,
                          AppColors.primary,
                        ),
                      if (event.live == true)
                        const _Pill(
                          'Đang diễn ra',
                          AppColors.success,
                          Colors.white,
                        )
                      else if (event.live == false)
                        const _Pill(
                          'Sắp diễn ra',
                          AppColors.primary,
                          Colors.white,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (time != null) _fact(Icons.schedule_rounded, time),
                  if (where.isNotEmpty) _fact(Icons.place_outlined, where),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ] else if (snapshot.connectionState != ConnectionState.done)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (event.poiId != null && widget.onOpenMap != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenMap!();
                        },
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Xem trên bản đồ'),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _fact(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );

  static String? _https(Object? value) {
    final text = value?.toString().trim();
    return text != null && text.startsWith('https://') ? text : null;
  }
}
