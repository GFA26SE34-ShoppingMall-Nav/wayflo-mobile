import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/poi_detail_sheet.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/owner_three_map_view.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/utility_catalog.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/utility_group.dart';

/// The existing map, with published utility pins and an accessible list fallback.
class UtilityMapPage extends StatefulWidget {
  const UtilityMapPage({
    super.key,
    required this.controller,
    required this.building,
    required this.group,
    this.mapBuilder,
    this.nativeMapKey,
    this.onClose,
    this.onDirections,
  });
  final Building3DController controller;
  final BuildingModel building;
  final UtilityGroup group;
  final Key? nativeMapKey;
  final VoidCallback? onClose;
  final ValueChanged<SearchItem>? onDirections;
  final Widget Function(
    BuildContext,
    Building3DController,
    ValueChanged<String?>,
  )?
  mapBuilder;
  @override
  State<UtilityMapPage> createState() => _UtilityMapPageState();
}

class _UtilityMapPageState extends State<UtilityMapPage> {
  final _sheetController = DraggableScrollableController();
  double _sheetRest = .5;
  String? _floor;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _settleSheet() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_sheetController.isAttached) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _sheetController.jumpTo(_sheetRest);
    } else {
      unawaited(
        _sheetController.animateTo(
          _sheetRest,
          duration: WayFloTokens.motionStandard,
          curve: Curves.easeOutCubic,
        ),
      );
    }
  });
  SearchItem? _selected;
  List<SearchItem> get _items => widget.group.items
      .where((i) => _floor == null || i.floorId == _floor)
      .toList();
  String _key(SearchItem i) => '${i.type.wire}:${i.id}';
  @override
  void initState() {
    super.initState();
    _floor = widget.group.floorIds.length == 1
        ? widget.group.floorIds.single
        : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.controller.selectFloor(_floor));
    });
  }

  void _pick(SearchItem item) {
    setState(() {
      _selected = item;
      _floor = item.floorId;
    });
    _settleSheet();
    if (item.spaceId != null &&
        widget.controller.spaceById(item.spaceId) != null) {
      unawaited(widget.controller.selectSpace(item.spaceId));
    } else {
      unawaited(widget.controller.selectFloor(item.floorId));
    }
  }

  void _tapSpace(String? id) {
    final item = _items.where((i) => i.spaceId == id && id != null).firstOrNull;
    if (item != null) _pick(item);
  }

  @override
  Widget build(BuildContext context) =>
      _buildMap(context, MediaQuery.paddingOf(context).bottom);

  Widget _buildMap(
    BuildContext context,
    double bottomInset,
  ) => DashVisitorTheme(
    child: Scaffold(
      backgroundColor: WayFloTokens.mapCanvas,
      appBar: AppBar(
        leading: AppBackButton(onPressed: widget.onClose),
        title: Text(widget.group.name),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Chọn tầng tiện ích',
            initialValue: _floor ?? '',
            onSelected: (id) {
              setState(() {
                _floor = id.isEmpty ? null : id;
                _selected = null;
              });
              _settleSheet();
              unawaited(widget.controller.selectFloor(_floor));
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: '', child: Text('Tất cả tầng')),
              for (final f in widget.controller.floors)
                if (widget.group.floorIds.contains(f.floorId))
                  PopupMenuItem(value: f.floorId, child: Text(f.title)),
            ],
            child: Padding(
              padding: const EdgeInsets.all(WayFloTokens.space12),
              child: Row(
                children: [
                  Text(
                    widget.controller.floors
                            .where((f) => f.floorId == _floor)
                            .firstOrNull
                            ?.title ??
                        'Tất cả tầng',
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              bottom: bottomInset,
              child: ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) =>
                    widget.mapBuilder?.call(
                      context,
                      widget.controller,
                      _tapSpace,
                    ) ??
                    OwnerThreeMapView(
                      key: widget.nativeMapKey,
                      renderingEnabled: TickerMode.of(context),
                      controller: widget.controller,
                      building: widget.building,
                      onSpaceTap: _tapSpace,
                      utilityPins: [
                        for (final item in _items)
                          ?widget.controller.utilityPin(item),
                      ],
                      selectedUtilityId: _selected == null
                          ? null
                          : _key(_selected!),
                      onUtilityTap: (id) {
                        final item = _items
                            .where((i) => _key(i) == id)
                            .firstOrNull;
                        if (item != null) _pick(item);
                      },
                    ),
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final scale =
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(WayFloTypography.bodySize) /
                      WayFloTypography.bodySize;
                  final usableHeight = bounds.maxHeight - bottomInset;
                  final contentHeight =
                      (WayFloTokens.controlHeight *
                              (_selected == null ? 6 : 4) +
                          WayFloTokens.space24 * 3) *
                      scale;
                  // Preserve the content extent and let the sheet's artwork
                  // cover the home indicator below it.
                  final rest = usableHeight <= 0
                      ? .5
                      : (contentHeight.clamp(
                                  usableHeight * .35,
                                  usableHeight * .9,
                                ) +
                                bottomInset) /
                            bounds.maxHeight;
                  _sheetRest = rest;
                  return PoiDetailSheet(
                    controller: _sheetController,
                    name: _selected?.name ?? widget.group.name,
                    floorTitle: _selected?.floorName ?? '',
                    now: DateTime.now(),
                    restingSize: rest,
                    onClose:
                        widget.onClose ?? () => Navigator.maybePop(context),
                    onDirections: _directions,
                    contentBuilder: (context, scroll) => Material(
                      color: WayFloTokens.bgTint,
                      borderRadius: WayFloTokens.radiusSheet,
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const Positioned.fill(
                            child: IndoorMapSheetBackground(),
                          ),
                          LayoutBuilder(
                            builder: (context, sheetBounds) => Column(
                              children: [
                                Expanded(
                                  child: ListView(
                                    controller: scroll,
                                    padding: const EdgeInsets.fromLTRB(
                                      WayFloTokens.space16,
                                      WayFloTokens.space12,
                                      WayFloTokens.space16,
                                      WayFloTokens.space12,
                                    ),
                                    children: [
                                      const Center(child: AppSheetHandle()),
                                      const SizedBox(
                                        height: WayFloTokens.space20,
                                      ),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: WayFloTokens.mapControlSize,
                                            height: WayFloTokens.mapControlSize,
                                            decoration: const BoxDecoration(
                                              color: WayFloTokens.bgPrimary,
                                              borderRadius:
                                                  WayFloTokens.radiusControl,
                                            ),
                                            child: Icon(
                                              utilityIcon(widget.group.kind),
                                              color: WayFloTokens.brandBlue,
                                            ),
                                          ),
                                          const SizedBox(
                                            width: WayFloTokens.space12,
                                          ),
                                          Expanded(
                                            child: Text(
                                              _selected?.name ??
                                                  widget.group.name,
                                              style: WayFloTypography.title1,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(
                                        height: WayFloTokens.space12,
                                      ),
                                      if (_selected case final selected?) ...[
                                        PlaceDetailInformationRow(
                                          icon: Icons.location_on_outlined,
                                          text:
                                              [
                                                    widget.building.name,
                                                    selected.floorName,
                                                  ]
                                                  .whereType<String>()
                                                  .where((s) => s.isNotEmpty)
                                                  .join(' · '),
                                        ),
                                        if (_note(selected).isNotEmpty) ...[
                                          const SizedBox(
                                            height: WayFloTokens.space12,
                                          ),
                                          PlaceDetailInformationRow(
                                            icon: Icons.info_outline_rounded,
                                            text: _note(selected),
                                          ),
                                        ],
                                        if (selected.isLift &&
                                            !selected.routable) ...[
                                          const SizedBox(
                                            height: WayFloTokens.space12,
                                          ),
                                          const PlaceDetailInformationRow(
                                            icon: Icons.info_outline_rounded,
                                            text:
                                                'Thang nội bộ: lộ trình không đi thang này lên xuống tầng.',
                                          ),
                                        ],
                                        if (_items.length > 1)
                                          ExpansionTile(
                                            tilePadding: EdgeInsets.zero,
                                            title: Text(
                                              'Đổi vị trí · ${_items.length} vị trí',
                                              style: WayFloTypography.body,
                                            ),
                                            children: [
                                              for (final item in _items)
                                                _positionRow(item),
                                            ],
                                          ),
                                      ] else ...[
                                        Text(
                                          '${_items.length} vị trí · Chọn trên bản đồ hoặc trong danh sách',
                                          style: WayFloTypography.subheadline
                                              .copyWith(
                                                color:
                                                    WayFloTokens.textSecondary,
                                              ),
                                        ),
                                        const SizedBox(
                                          height: WayFloTokens.space8,
                                        ),
                                        for (final item in _items)
                                          _positionRow(item),
                                      ],
                                    ],
                                  ),
                                ),
                                if (sheetBounds.maxHeight >=
                                    WayFloTokens.controlHeight * 3 +
                                        bottomInset)
                                  SafeArea(
                                    top: false,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        WayFloTokens.space16,
                                        WayFloTokens.space8,
                                        WayFloTokens.space16,
                                        WayFloTokens.space12,
                                      ),
                                      child: WayFloButton(
                                        key: const ValueKey(
                                          'utility-directions',
                                        ),
                                        label: 'Chỉ đường',
                                        icon: Icons.near_me_outlined,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              WayFloTokens.radiusControl,
                                        ),
                                        onPressed: _selected == null
                                            ? null
                                            : _directions,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  String _note(SearchItem item) =>
      item.note ??
      (item.type == SearchResultType.kiosk
          ? widget.controller.kiosks[item.id]?.note ?? item.description
          : '');

  void _directions() {
    final item = _selected;
    if (item == null) return;
    if (widget.onDirections != null) {
      widget.onDirections!(item);
    } else {
      Navigator.pop(context, item);
    }
  }

  Widget _positionRow(SearchItem item) => ListTile(
    key: ValueKey('utility-position:${_key(item)}'),
    contentPadding: EdgeInsets.zero,
    selected: _selected == item,
    leading: Icon(
      utilityIcon(widget.group.kind),
      color: WayFloTokens.brandBlue,
    ),
    title: Text(item.name, style: WayFloTypography.body),
    subtitle: Text(
      [
        item.floorName,
        _note(item),
        if (item.isLift && !item.routable) 'Thang nội bộ',
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
    ),
    trailing: _selected == item
        ? const Icon(Icons.check_circle, color: WayFloTokens.brandBlue)
        : null,
    onTap: () => _pick(item),
  );
}
