import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

/// Pick the POI you are standing at; pops with a [StartPoint] or null.
class PoiPickerPage extends StatefulWidget {
  const PoiPickerPage({
    super.key,
    required this.pois,
    required this.floors,
    this.excludePoiId,
    this.loadLogo,
    this.title = 'Chọn điểm đi',
  });

  final List<MapSpace> pois;
  final List<MapFloor> floors;

  final String? excludePoiId;
  final Future<String?> Function(String poiId)? loadLogo;
  final String title;

  @override
  State<PoiPickerPage> createState() => _PoiPickerPageState();
}

class _PoiPickerPageState extends State<PoiPickerPage> {
  final _search = TextEditingController();
  final _logos = <String, Future<String?>>{};
  String _query = '';
  String? _floorId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _floorTitle(String floorId) =>
      widget.floors.where((f) => f.floorId == floorId).firstOrNull?.title ?? '';

  Widget _logo(String poiId) => FutureBuilder<String?>(
    future: widget.loadLogo == null
        ? null
        : _logos.putIfAbsent(poiId, () => widget.loadLogo!(poiId)),
    builder: (context, snapshot) => AppImageThumbnail(
      url: snapshot.data,
      width: WayFloTokens.space40,
      height: WayFloTokens.space40,
      decodeWidth: 120,
      isLogo: true,
    ),
  );

  List<MapSpace> get _shown {
    final needle = _query.trim().toLowerCase();
    return [
      for (final space in widget.pois)
        if (space.poiId != null &&
            space.poiId != widget.excludePoiId &&
            (_floorId == null || space.floorId == _floorId) &&
            (needle.isEmpty || space.title.toLowerCase().contains(needle)))
          space,
    ];
  }

  void _pick(MapSpace space) {
    Navigator.pop(
      context,
      StartPoint(
        endpoint: PoiEndpoint(space.poiId!),
        title: space.title,
        subtitle: _floorTitle(space.floorId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown
      ..sort((a, b) {
        final ai = widget.floors.indexWhere((f) => f.floorId == a.floorId);
        final bi = widget.floors.indexWhere((f) => f.floorId == b.floorId);
        return ai.compareTo(bi);
      });
    return DashVisitorTheme(
      modern: true,
      child: BuildingSkyBackground(
        child: Scaffold(
          backgroundColor: WayFloTokens.transparent,
          appBar: AppBar(
            leading: Navigator.canPop(context) ? const AppBackButton() : null,
            backgroundColor: WayFloTokens.transparent,
            surfaceTintColor: WayFloTokens.transparent,
            foregroundColor: NavColors.ink,
            elevation: 0,
            title: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TrimmedInput(
                  child: TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Tìm cửa hàng, tiện ích',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: NavColors.blue,
                      ),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa',
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      fillColor: WayFloTokens.bgPrimary,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: WfDashRadius.all,
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _FloorChip(
                      label: 'Tất cả',
                      selected: _floorId == null,
                      onTap: () => setState(() => _floorId = null),
                    ),
                    for (final floor in widget.floors)
                      _FloorChip(
                        label: indoorFloorLabel(floor.title),
                        selected: _floorId == floor.floorId,
                        onTap: () => setState(() => _floorId = floor.floorId),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, color: NavColors.line),
              Expanded(
                child: shown.isEmpty
                    ? Center(
                        child: Text(
                          _query.isEmpty
                              ? 'Chưa có địa điểm nào.'
                              : 'Không tìm thấy địa điểm phù hợp.',
                          style: WayFloTypography.body.copyWith(
                            color: NavColors.muted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: shown.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final space = shown[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (index == 0 ||
                                  shown[index - 1].floorId != space.floorId)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    2,
                                    16,
                                    2,
                                    10,
                                  ),
                                  child: Text(
                                    indoorFloorLabel(
                                      _floorTitle(space.floorId),
                                    ),
                                    style: WayFloTypography.title1,
                                  ),
                                ),
                              ListTile(
                                tileColor: WayFloTokens.bgPrimary,
                                minTileHeight: 76,
                                shape: RoundedRectangleBorder(
                                  borderRadius: WfDashRadius.all,
                                  side: const BorderSide(
                                    color: WfDashColors.cardBorder,
                                  ),
                                ),
                                leading: _logo(space.poiId!),
                                title: Text(
                                  space.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WayFloTypography.button.copyWith(
                                    color: NavColors.ink,
                                  ),
                                ),
                                subtitle: Text(
                                  _floorTitle(space.floorId),
                                  style: WayFloTypography.caption.copyWith(
                                    color: NavColors.muted,
                                  ),
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: NavColors.muted,
                                ),
                                onTap: () => _pick(space),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloorChip extends StatelessWidget {
  const _FloorChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: NavColors.blue,
        labelStyle: WayFloTypography.caption.copyWith(
          color: selected ? WayFloTokens.bgPrimary : NavColors.ink,
        ),
        showCheckmark: false,
        backgroundColor: NavColors.surface,
        side: const BorderSide(color: NavColors.line),
      ),
    );
  }
}
