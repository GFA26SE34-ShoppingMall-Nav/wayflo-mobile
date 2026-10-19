import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/blocks/presentation/controllers/staff_block_controller.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

enum _Kind { room, lift }

/// "Chặn nhanh": pick a room or a lift, why, and for how long. Pops with a message once it is closed.
class QuickBlockSheet extends StatefulWidget {
  const QuickBlockSheet({super.key, required this.controller});

  final StaffBlockController controller;

  @override
  State<QuickBlockSheet> createState() => _QuickBlockSheetState();
}

class _QuickBlockSheetState extends State<QuickBlockSheet> {
  _Kind _kind = _Kind.room;
  MapFloor? _floor;
  List<MapSpace> _spaces = const [];
  bool _loadingSpaces = false;
  String? _spacesError;
  String _search = '';
  MapSpace? _space;
  bool _wholeRoom = false;
  ConnectorInfo? _connector;
  ConnectorStopInfo? _stop;
  BlockReason _reason = BlockReason.maintenance;
  BlockDuration _duration = BlockDuration.oneHour;
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  StaffBlockController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (_c.floors.isNotEmpty) _pickFloor(_c.floors.first);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickFloor(MapFloor floor) async {
    setState(() {
      _floor = floor;
      _space = null;
      _spaces = const [];
      _loadingSpaces = true;
      _spacesError = null;
    });
    try {
      final spaces = await _c.spacesOf(floor);
      if (!mounted || _floor != floor) return;
      setState(() {
        _spaces = spaces;
        _loadingSpaces = false;
      });
    } on Object {
      if (!mounted || _floor != floor) return;
      setState(() {
        _loadingSpaces = false;
        _spacesError = 'Không tải được danh sách phòng của tầng này.';
      });
    }
  }

  bool get _ready => _kind == _Kind.room ? _space != null : _connector != null;

  Future<void> _submit() async {
    if (!_ready || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final note = _note.text;
    final error = _kind == _Kind.room
        ? await _c.closeRoom(
            _space!,
            reason: _reason,
            duration: _duration,
            wholeRoom: _wholeRoom,
            note: note,
          )
        : await _c.closeConnector(
            _connector!,
            stop: _stop,
            reason: _reason,
            duration: _duration,
            note: note,
          );
    if (!mounted) return;
    if (error == null) {
      final what = _kind == _Kind.room
          ? _space!.title
          : (_stop == null
                ? _connector!.label
                : '${_connector!.label} · ${_stop!.floorTitle}');
      Navigator.of(context).pop('Đã chặn $what.');
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.trim().toLowerCase();
    final visible = [
      for (final space in _spaces)
        if (query.isEmpty || space.title.toLowerCase().contains(query)) space,
    ];
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scroll) => DashVisitorTheme(
          modern: true,
          child: Column(
            children: [
              Expanded(
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Chặn nhanh',
                              style: WfDashTextStyle.pageTitle(
                                color: NavColors.ink,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Đóng',
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const Text(
                        'Lộ trình của khách sẽ tránh khu vực bị chặn.',
                        style: WfDashTextStyle.body(color: NavColors.muted),
                      ),
                      const SizedBox(height: 20),
                      SegmentedButton<_Kind>(
                        segments: const [
                          ButtonSegment(
                            value: _Kind.room,
                            label: Text('Phòng / gian hàng'),
                          ),
                          ButtonSegment(
                            value: _Kind.lift,
                            label: Text('Thang'),
                          ),
                        ],
                        selected: {_kind},
                        onSelectionChanged: (value) => setState(() {
                          _kind = value.first;
                          _error = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      if (_kind == _Kind.room)
                        ..._roomPicker(visible)
                      else
                        ..._liftPicker(),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<BlockReason>(
                        initialValue: _reason,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Lý do'),
                        items: [
                          for (final reason in BlockReason.values)
                            DropdownMenuItem(
                              value: reason,
                              child: Text(reason.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _reason = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<BlockDuration>(
                        initialValue: _duration,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Chặn trong',
                        ),
                        items: [
                          for (final duration in BlockDuration.values)
                            DropdownMenuItem(
                              value: duration,
                              child: Text(duration.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _duration = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _note,
                        maxLength: 200,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Ghi chú cho khách (không bắt buộc)',
                        ),
                      ),
                      if (_error != null)
                        Text(
                          _error!,
                          style: const WfDashTextStyle.body(
                            color: NavColors.red,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              FlowActionBar(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _ready && !_busy ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: NavColors.red,
                    ),
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.block),
                    label: Text(_busy ? 'Đang chặn…' : 'Chặn ngay'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _roomPicker(List<MapSpace> visible) {
    return [
      if (_c.floors.isEmpty)
        const Text(
          'Tòa nhà chưa có bản đồ được duyệt.',
          style: WfDashTextStyle.body(color: NavColors.muted),
        ),
      Wrap(
        spacing: 8,
        children: [
          for (final floor in _c.floors)
            ChoiceChip(
              label: Text(floor.title),
              selected: floor == _floor,
              onSelected: (_) => _pickFloor(floor),
            ),
        ],
      ),
      const SizedBox(height: 8),
      TextField(
        onChanged: (value) => setState(() => _search = value),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search_rounded),
          hintText: 'Tìm gian hàng hoặc phòng',
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      const SizedBox(height: 8),
      if (_loadingSpaces)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (_spacesError != null)
        Text(
          _spacesError!,
          style: const WfDashTextStyle.body(color: NavColors.red),
        )
      else
        Container(
          constraints: const BoxConstraints(maxHeight: 260),
          decoration: BoxDecoration(
            border: Border.all(color: NavColors.line),
            borderRadius: BorderRadius.circular(8),
          ),
          child: visible.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Không có phòng nào khớp.',
                    style: WfDashTextStyle.body(color: NavColors.muted),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final space = visible[index];
                    final selected = space == _space;
                    return ListTile(
                      dense: true,
                      selected: selected,
                      title: Text(space.title),
                      subtitle: space.hasPoi && (space.name ?? '').isNotEmpty
                          ? Text(space.name!)
                          : null,
                      trailing: selected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: NavColors.blue,
                            )
                          : null,
                      onTap: () => setState(() {
                        _space = space;
                        _wholeRoom = false;
                      }),
                    );
                  },
                ),
        ),
      if (_space?.hasPoi == true)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _wholeRoom,
          onChanged: (value) => setState(() => _wholeRoom = value),
          title: const Text('Chặn cả phòng'),
          subtitle: Text(
            _wholeRoom
                ? 'Không dẫn tới và không đi xuyên qua phòng.'
                : 'Chỉ không dẫn khách tới đây; đường đi xuyên qua vẫn mở.',
          ),
        ),
    ];
  }

  List<Widget> _liftPicker() {
    return [
      if (_c.connectors.isEmpty)
        const Text(
          'Tòa nhà chưa có thang nào trên bản đồ.',
          style: WfDashTextStyle.body(color: NavColors.muted),
        ),
      RadioGroup<ConnectorInfo>(
        groupValue: _connector,
        onChanged: (value) => setState(() {
          _connector = value;
          _stop = null;
        }),
        child: Column(
          children: [
            for (final connector in _c.connectors)
              RadioListTile<ConnectorInfo>(
                contentPadding: EdgeInsets.zero,
                value: connector,
                title: Text(connector.label),
                subtitle: Text(
                  connector.stops.map((stop) => stop.floorTitle).join(' · '),
                ),
              ),
          ],
        ),
      ),
      if (_connector != null && _connector!.stops.length > 1) ...[
        const _Label('Chặn'),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Cả thang'),
              selected: _stop == null,
              onSelected: (_) => setState(() => _stop = null),
            ),
            for (final stop in _connector!.stops)
              ChoiceChip(
                label: Text('Chỉ ${stop.floorTitle}'),
                selected: _stop == stop,
                onSelected: (_) => setState(() => _stop = stop),
              ),
          ],
        ),
      ],
    ];
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const WfDashTextStyle.button(color: NavColors.ink),
    ),
  );
}
