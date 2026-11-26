import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';

/// Height of the row that holds the cards under an assistant answer.
const assistantCardRowHeight = 216.0;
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: WayFloTokens.space12),
            AssistantCardTile(card: cards[i], onTap: () => onTap(cards[i])),
          ],
        ],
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

  Widget _amenity(AssistantAmenityCard amenity) => _Shell(
    onTap: onTap,
    image: _Cover(url: null, icon: amenityIcon(amenity.kind), child: null),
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
            _Pill(type, WayFloTokens.selectedFill, AppColors.primary),
          if (live != null)
            _Pill(
              live ? 'Đang diễn ra' : 'Sắp diễn ra',
              WayFloTokens.selectedFill,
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
            open ? WayFloTokens.successFill : WayFloTokens.dangerFill,
            open ? WayFloTokens.successText : WayFloTokens.dangerText,
          ),
          const SizedBox(width: 6),
        ],
        if (hours != null)
          Expanded(
            child: Text(
              hours,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WayFloTypography.caption.copyWith(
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
  Widget build(BuildContext context) => LiquidGlassSurface(
    borderRadius: WayFloTokens.radiusCard,
    boxShadow: WayFloTokens.shadowControl,
    child: Material(
      color: WayFloTokens.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: WayFloTokens.radiusCard),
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
                      borderRadius: WayFloTokens.radiusControl,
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
                            style: WayFloTypography.headline,
                          ),
                          for (final line in lines)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    for (final part
                                        in line.split('★').asMap().entries) ...[
                                      if (part.key > 0)
                                        const TextSpan(
                                          text: '★',
                                          style: TextStyle(
                                            color: WayFloTokens.ratingStar,
                                          ),
                                        ),
                                      TextSpan(text: part.value),
                                    ],
                                  ],
                                ),
                                // Metadata stays scannable in a horizontal card.
                                // The detail screen contains the complete value.
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: WayFloTypography.footnote,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (footer != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: footer,
                  ),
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
                          fontWeight: WayFloTypography.semibold,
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
          colors: [WayFloTokens.selectedFill, WayFloTokens.bgTint],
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
          WayFloNetworkImage(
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
    return LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusCard,
      boxShadow: WayFloTokens.shadowControl,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    style: WayFloTypography.headline.copyWith(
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
                borderRadius: WayFloTokens.radiusControl,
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
                          style: WayFloTypography.caption.copyWith(
                            color: WayFloTokens.bgPrimary,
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
                                      if (stop.floorName != null)
                                        stop.floorName!,
                                    ].join(' · '),
                                    style: WayFloTypography.caption.copyWith(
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
                                if (stop.arriveAt != null &&
                                    stop.leaveAt != null)
                                  '${stop.arriveAt}–${stop.leaveAt}',
                                if (stop.purpose != null) stop.purpose!,
                              ].join(' · '),
                              style: WayFloTypography.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (stop.overlapsStage != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  'Cùng lúc với điểm ${stop.overlapsStage}',
                                  style: WayFloTypography.caption.copyWith(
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
    return LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusCard,
      boxShadow: WayFloTokens.shadowControl,
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        style: WayFloTypography.headline.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (card.fromLabel != null)
                        Text(
                          'Từ ${card.fromLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: WayFloTypography.caption.copyWith(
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
                          style: WayFloTypography.caption.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          step,
                          style: WayFloTypography.caption.copyWith(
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
                    style: WayFloTypography.caption.copyWith(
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
                      color: WayFloTokens.warningText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Đi vòng qua chỗ đang chặn: $warning',
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.warningText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (card.endsBeside)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Bản vẽ chưa có lối vào nơi này: đường đi dẫn tới ngay cạnh.',
                  style: WayFloTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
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
      style: WayFloTypography.caption.copyWith(color: foreground),
    ),
  );
}
