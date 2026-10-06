import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/personalization_option_icon.dart';

class EditPreferencesPage extends StatefulWidget {
  const EditPreferencesPage({super.key, this.preferences});

  final UserPreferences? preferences;

  @override
  State<EditPreferencesPage> createState() => _EditPreferencesPageState();
}

class _EditPreferencesPageState extends State<EditPreferencesPage> {
  String _language = 'Tiếng Việt';
  String _routeModeCode = 'ELEVATOR';
  String _occupationCode = 'OFFICE_WORKER';

  final Set<String> _preferredCategoryIds = {};
  final Set<String> _visitPurposeCodes = {};
  final Set<String> _diningPreferences = {
    'Món Việt',
    'Lẩu & nướng',
    'Không cay',
  };
  final Set<String> _spacePreferences = {'Yên tĩnh', 'Có chỗ cho trẻ'};

  bool _personalizationEnabled = true;
  bool _isLoading = true;
  bool _isSaving = false;

  List<OptionItem> _occupations = [
    const OptionItem(code: 'OFFICE_WORKER', title: 'Nhân viên văn phòng'),
    const OptionItem(code: 'FAMILY_WITH_KIDS', title: 'Gia đình có con nhỏ'),
    const OptionItem(code: 'STUDENT', title: 'Học sinh / Sinh viên'),
    const OptionItem(code: 'SENIOR', title: 'Người lớn tuổi'),
  ];

  List<OptionItem> _visitPurposes = [
    const OptionItem(code: 'SHOPPING', title: 'Mua sắm'),
    const OptionItem(code: 'DINING', title: 'Ăn uống'),
    const OptionItem(code: 'ENTERTAINMENT', title: 'Giải trí & Phim'),
    const OptionItem(code: 'WORK_COFFEE', title: 'Cà phê làm việc'),
  ];

  List<PoiCategory> _poiCategories = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final optionsRes = await AppDependencies.getPersonalizationOptions();
    final prefRes = widget.preferences != null
        ? Success(widget.preferences!)
        : await AppDependencies.getUserPreferences();

    if (!mounted) return;

    if (optionsRes case Success(:final data)) {
      if (data.visitorTypes.isNotEmpty) _occupations = data.visitorTypes;
      if (data.visitPurposes.isNotEmpty) _visitPurposes = data.visitPurposes;
      if (data.poiCategories.isNotEmpty) _poiCategories = data.poiCategories;
    }

    if (_poiCategories.isEmpty) {
      final catsRes = await AppDependencies.getPoiCategories();
      if (catsRes case Success(:final data)) {
        _poiCategories = data;
      }
    }

    if (prefRes case Success(:final data)) {
      _routeModeCode = data.routeMode.toUpperCase();
      _personalizationEnabled = data.personalizationEnabled;
      _occupationCode = data.occupation.isNotEmpty
          ? data.occupation
          : 'OFFICE_WORKER';
      _preferredCategoryIds.addAll(data.preferredCategories);
      _visitPurposeCodes.addAll(data.visitPurpose);
    }

    setState(() => _isLoading = false);
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    final result = await AppDependencies.updatePreferences(
      routeMode: _routeModeCode,
      preferredCategories: _preferredCategoryIds.toList(),
      personalizationEnabled: _personalizationEnabled,
      occupation: _occupationCode,
      visitPurpose: _visitPurposeCodes.toList(),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result case Success()) {
      AppTopNotification.showInfo(
        context,
        'Đã lưu sở thích cá nhân thành công.',
      );
      Navigator.of(context).pop();
    } else if (result case ResultFailure(:final failure)) {
      AppTopNotification.showError(context, failure.message);
    }
  }

  void _toggleCategory(String catId) {
    setState(() {
      if (_preferredCategoryIds.contains(catId)) {
        _preferredCategoryIds.remove(catId);
      } else {
        _preferredCategoryIds.add(catId);
      }
    });
  }

  void _toggleVisitPurpose(String code) {
    setState(() {
      if (_visitPurposeCodes.contains(code)) {
        _visitPurposeCodes.remove(code);
      } else {
        _visitPurposeCodes.add(code);
      }
    });
  }

  void _toggleSetItem(Set<String> set, String item) {
    setState(() {
      if (set.contains(item)) {
        set.remove(item);
      } else {
        set.add(item);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Sở Thích Cá Nhân',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF075BDE),
              child: const Icon(
                Icons.person_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Banner Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A0F172A),
                          blurRadius: 14,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: Color(0xFF818CF8),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Trợ lý và phần gợi ý dựa vào đây',
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Cá nhân hoá không gian',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Section 1: Ngôn ngữ
                  _buildSectionCard(
                    title: 'Ngôn ngữ',
                    icon: Icons.translate_rounded,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        _buildSelectChip(
                          'Tiếng Việt',
                          _language == 'Tiếng Việt',
                          () {
                            setState(() => _language = 'Tiếng Việt');
                          },
                        ),
                        _buildSelectChip('English', _language == 'English', () {
                          setState(() => _language = 'English');
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Section 2: Cách đi mặc định
                  _buildSectionCard(
                    title: 'Cách đi mặc định',
                    icon: Icons.directions_walk_rounded,
                    trailing: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sync_rounded,
                          size: 14,
                          color: Color(0xFF075BDE),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Đồng bộ AI',
                          style: TextStyle(
                            color: Color(0xFF075BDE),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildSelectChip(
                          'Đi bộ thường',
                          _routeModeCode == 'FASTEST' ||
                              _routeModeCode == 'WALKING',
                          () => setState(() => _routeModeCode = 'FASTEST'),
                        ),
                        _buildSelectChip(
                          'Ưu tiên thang máy',
                          _routeModeCode == 'ELEVATOR',
                          () => setState(() => _routeModeCode = 'ELEVATOR'),
                          icon: Icons.elevator_rounded,
                        ),
                        _buildSelectChip(
                          'Lối cho xe lăn / xe đẩy',
                          _routeModeCode == 'ACCESSIBLE',
                          () => setState(() => _routeModeCode = 'ACCESSIBLE'),
                          icon: Icons.accessible_rounded,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Section 3: Danh mục quan tâm (Lấy từ API POI Categories)
                  _buildSectionCard(
                    title: 'Danh mục quan tâm',
                    icon: Icons.category_outlined,
                    child: _poiCategories.isEmpty
                        ? const Text(
                            'Đang tải danh mục...',
                            style: TextStyle(color: Color(0xFF94A3B8)),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _poiCategories.map((cat) {
                              final selected = _preferredCategoryIds.contains(
                                cat.categoryId,
                              );
                              return _buildSelectChip(
                                cat.name,
                                selected,
                                () => _toggleCategory(cat.categoryId),
                                icon: personalizationOptionIcon(
                                  cat.iconUrl,
                                  fallback: Icons.storefront_outlined,
                                ),
                              );
                            }).toList(),
                          ),
                  ),

                  const SizedBox(height: 14),

                  // Section 4: Bạn là ai? & Mục đích ghé TTM
                  _buildSectionCard(
                    title: 'Hồ sơ gợi ý (AI dùng xếp hạng kết quả)',
                    icon: Icons.location_on_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bạn thuộc nhóm:',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _occupations.map((occ) {
                            final selected = _occupationCode == occ.code;
                            return _buildSelectChip(
                              occ.title,
                              selected,
                              () => setState(() => _occupationCode = occ.code),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Mục đích thường ghé:',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _visitPurposes.map((vp) {
                            final selected = _visitPurposeCodes.contains(
                              vp.code,
                            );
                            return _buildSelectChip(
                              vp.title,
                              selected,
                              () => _toggleVisitPurpose(vp.code),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Section 5: Ăn uống
                  _buildSectionCard(
                    title: 'Ăn uống',
                    icon: Icons.restaurant_outlined,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          [
                            'Món Việt',
                            'Lẩu & nướng',
                            'Món Nhật',
                            'Ăn chay',
                            'Không cay',
                            'Dị ứng hải sản',
                          ].map((item) {
                            final selected = _diningPreferences.contains(item);
                            return _buildSelectChip(
                              item,
                              selected,
                              () => _toggleSetItem(_diningPreferences, item),
                            );
                          }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Section 6: Không gian ưa thích
                  _buildSectionCard(
                    title: 'Không gian ưa thích',
                    icon: Icons.storefront_outlined,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          [
                            'Yên tĩnh',
                            'Có chỗ cho trẻ',
                            'Có ổ cắm',
                            'Ngồi ngoài trời',
                            'Gần thang máy',
                          ].map((item) {
                            final selected = _spacePreferences.contains(item);
                            return _buildSelectChip(
                              item,
                              selected,
                              () => _toggleSetItem(_spacePreferences, item),
                            );
                          }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Section 7: Bật cá nhân hoá Toggle
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x080F172A),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF4FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.shield_outlined,
                            color: Color(0xFF075BDE),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Bật cá nhân hoá',
                                style: TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Nơi đã tìm, đã ghé và lộ trình đã đi được phân tích bảo mật trên thiết bị',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _personalizationEnabled,
                          activeThumbColor: const Color(0xFF075BDE),
                          onChanged: (val) =>
                              setState(() => _personalizationEnabled = val),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Save Preferences Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF075BDE),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 20,
                            ),
                      label: Text(
                        _isSaving ? 'Đang lưu...' : 'Lưu sở thích',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF075BDE)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildSelectChip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF075BDE) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : const Color(0xFF475569),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF334155),
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
