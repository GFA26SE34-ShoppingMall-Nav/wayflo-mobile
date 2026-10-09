import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

class BuildingSearchPage extends StatefulWidget {
  const BuildingSearchPage({
    required this.initialBuildings,
    required this.isLoading,
    required this.hasLoadError,
    required this.distanceForBuilding,
    super.key,
  });

  final List<BuildingModel> initialBuildings;
  final bool isLoading;
  final bool hasLoadError;
  final double? Function(BuildingModel building) distanceForBuilding;

  @override
  State<BuildingSearchPage> createState() => _BuildingSearchPageState();
}

class _BuildingSearchPageState extends State<BuildingSearchPage> {
  static const _primary = Color(0xFF155BDF);
  final _queryController = TextEditingController();
  final _focusNode = FocusNode();
  late List<BuildingModel> _buildings;
  late bool _isLoading;
  late bool _hasLoadError;
  String _loadErrorMessage = 'Chưa tải được danh sách tòa nhà.';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _buildings = List.of(widget.initialBuildings);
    _isLoading = widget.isLoading && _buildings.isEmpty;
    _hasLoadError = widget.hasLoadError && _buildings.isEmpty;
    if (_isLoading && !_hasLoadError) unawaited(_loadBuildings());
  }

  @override
  void dispose() {
    _queryController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadBuildings() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasLoadError = false;
      });
    }
    try {
      final buildings = await AppDependencies.buildingRemoteDataSource
          .getBuildings();
      if (!mounted) return;
      setState(() {
        _buildings = buildings;
        _isLoading = false;
        _hasLoadError = false;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
        _loadErrorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
        _loadErrorMessage = 'Không thể tải tòa nhà. Vui lòng thử lại.';
      });
    }
  }

  List<BuildingModel> get _results {
    final query = _normalize(_query);
    if (query.isEmpty) return const [];

    final seen = <String>{};
    return _buildings
        .where((building) {
          final name = _normalize(building.name);
          final address = _normalize(building.address);
          final matches = name.contains(query) || address.contains(query);
          return matches && seen.add('$name|$address');
        })
        .toList(growable: false);
  }

  String _normalize(String value) {
    var normalized = value.trim().toLowerCase();
    const replacements = {
      'a': 'áàảãạăắằẳẵặâấầẩẫậ',
      'e': 'éèẻẽẹêếềểễệ',
      'i': 'íìỉĩị',
      'o': 'óòỏõọôốồổỗộơớờởỡợ',
      'u': 'úùủũụưứừửữự',
      'y': 'ýỳỷỹỵ',
      'd': 'đ',
    };
    for (final entry in replacements.entries) {
      normalized = normalized.replaceAll(RegExp('[${entry.value}]'), entry.key);
    }
    return normalized;
  }

  String _formatDistance(double meters) {
    final kilometers = meters / 1000;
    return '${kilometers.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  void _select(BuildingModel building) {
    _focusNode.unfocus();
    Navigator.of(context).pop(building);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 16, 14),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF17243A),
                      fixedSize: const Size(42, 42),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 21),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Tìm địa điểm',
                    style: TextStyle(
                      color: Color(0xFF142540),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE6EAF0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF65748B),
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        autofocus: true,
                        controller: _queryController,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: const InputDecoration(
                          hintText: 'Tìm tòa nhà hoặc địa chỉ',
                          hintStyle: TextStyle(
                            color: Color(0xFF8A95A6),
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                        style: const TextStyle(
                          color: Color(0xFF142540),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          _queryController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFF7D899B),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EDFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.apartment_rounded,
                          size: 13,
                          color: _primary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Tìm theo tên tòa nhà',
                          style: TextStyle(
                            color: _primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_query.trim().isNotEmpty && !_isLoading && !_hasLoadError)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Text(
                  '${results.length} tòa nhà khớp “${_query.trim()}”',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF25334A),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Expanded(child: _buildResultsBody(results)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                'Gõ tên hoặc địa chỉ để tìm tòa nhà phù hợp.',
                style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsBody(List<BuildingModel> results) {
    if (_isLoading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: _primary),
        ),
      );
    }
    if (_hasLoadError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 32,
                color: Color(0xFF9AA5B8),
              ),
              const SizedBox(height: 8),
              Text(
                _loadErrorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF69778D), fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _loadBuildings,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    if (_query.trim().isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Nhập tên tòa nhà hoặc địa chỉ để bắt đầu tìm kiếm.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8994A5), fontSize: 13),
          ),
        ),
      );
    }
    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Không tìm thấy tòa nhà phù hợp.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8994A5), fontSize: 13),
          ),
        ),
      );
    }

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 1),
      itemBuilder: (context, index) {
        final building = results[index];
        final distance = building.hasCoordinates
            ? widget.distanceForBuilding(building)
            : null;
        final subtitle = [
          building.address,
          if (distance != null) _formatDistance(distance),
        ].where((part) => part.isNotEmpty).join(' · ');

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: index == 0 ? const Radius.circular(14) : Radius.zero,
            bottom: index == results.length - 1
                ? const Radius.circular(14)
                : Radius.zero,
          ),
          child: InkWell(
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? const Radius.circular(14) : Radius.zero,
              bottom: index == results.length - 1
                  ? const Radius.circular(14)
                  : Radius.zero,
            ),
            onTap: () => _select(building),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF4FF),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: _primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          building.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF16243B),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF6F7D91),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7EEFF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      child: Text(
                        '3D',
                        style: TextStyle(
                          color: _primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
