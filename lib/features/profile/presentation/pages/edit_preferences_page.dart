import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';

class EditPreferencesPage extends StatefulWidget {
  const EditPreferencesPage({super.key, this.preferences});

  final UserPreferences? preferences;

  @override
  State<EditPreferencesPage> createState() => _EditPreferencesPageState();
}

class _EditPreferencesPageState extends State<EditPreferencesPage> {
  List<OptionItem> _visitorTypes = const [];
  List<OptionItem> _visitPurposes = const [];
  List<PoiCategory> _poiCategories = const [];

  String? _occupationCode;
  final Set<String> _visitPurposeCodes = {};
  final Set<String> _preferredCategoryIds = {};

  String _routeModeCode = 'ELEVATOR';
  bool _personalizationEnabled = true;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final initial = widget.preferences;
    if (initial != null) _applyPreferences(initial);
    _loadData();
  }

  String _extractCategoryId(String raw) {
    if (raw.contains('categoryId:')) {
      final match = RegExp(r'categoryId:\s*([^,}]+)').firstMatch(raw);
      if (match != null && match.group(1) != null) {
        return match.group(1)!.trim();
      }
    }
    if (raw.contains('"categoryId":')) {
      final match = RegExp(r'"categoryId":\s*"([^"]+)"').firstMatch(raw);
      if (match != null && match.group(1) != null) {
        return match.group(1)!.trim();
      }
    }
    return raw.trim();
  }

  void _applyPreferences(UserPreferences preferences) {
    _routeModeCode = preferences.routeMode.toUpperCase();
    _personalizationEnabled = preferences.personalizationEnabled;
    _occupationCode = preferences.occupation.trim().isEmpty
        ? null
        : preferences.occupation.trim();

    _visitPurposeCodes
      ..clear()
      ..addAll(preferences.visitPurpose.map((code) => code.trim()));

    _preferredCategoryIds
      ..clear()
      ..addAll(
        preferences.preferredCategories.map((c) => _extractCategoryId(c)),
      );
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final optionsFuture = AppDependencies.getPersonalizationOptions();
    final preferencesFuture = AppDependencies.getUserPreferences();
    final optionsResult = await optionsFuture;
    final preferencesResult = await preferencesFuture;

    if (!mounted) return;

    String? error;
    PersonalizationOptions? options;
    UserPreferences? preferences;

    switch (optionsResult) {
      case Success(:final data):
        options = data;
      case ResultFailure(:final failure):
        error = failure.message;
    }

    switch (preferencesResult) {
      case Success(:final data):
        preferences = data;
      case ResultFailure(:final failure):
        error ??= failure.message;
    }

    if (error == null &&
        (options == null ||
            options.visitorTypes.isEmpty ||
            options.visitPurposes.isEmpty)) {
      error = 'Hệ thống chưa cấu hình đầy đủ loại khách và mục đích ghé thăm.';
    }

    setState(() {
      _isLoading = false;
      _errorMessage = error;
      if (error == null && options != null) {
        _visitorTypes = options.visitorTypes;
        _visitPurposes = options.visitPurposes;
        _poiCategories = options.poiCategories;
        if (preferences != null) {
          _applyPreferences(preferences);
        }
      }
    });
  }

  Future<void> _handleSave() async {
    final occupation = _occupationCode;
    if (occupation == null || occupation.isEmpty) {
      AppTopNotification.showError(
        context,
        'Vui lòng chọn nhóm phù hợp với bạn.',
      );
      return;
    }

    setState(() => _isSaving = true);
    final result = await AppDependencies.updatePreferences(
      routeMode: _routeModeCode,
      preferredCategories: _preferredCategoryIds.toList(growable: false),
      personalizationEnabled: _personalizationEnabled,
      occupation: occupation,
      visitPurpose: _visitPurposeCodes.toList(growable: false),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    switch (result) {
      case Success():
        AppTopNotification.showInfo(context, 'Đã cập nhật sở thích cá nhân.');
        Navigator.of(context).pop(true);
      case ResultFailure(:final failure):
        AppTopNotification.showError(context, failure.message);
    }
  }

  void _togglePurpose(String code) {
    setState(() {
      if (!_visitPurposeCodes.remove(code)) {
        _visitPurposeCodes.add(code);
      }
    });
  }

  void _toggleCategory(String catId) {
    setState(() {
      if (!_preferredCategoryIds.remove(catId)) {
        _preferredCategoryIds.add(catId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Sở thích cá nhân',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: switch ((_isLoading, _errorMessage)) {
        (true, _) => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        (false, final String message) => _LoadError(
          message: message,
          onRetry: _loadData,
        ),
        _ => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadData,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 130),
            children: [
              const _IntroCard(),
              const SizedBox(height: 16),

              // 1. Bạn là ai? (Không icon)
              _OptionsChipCard(
                title: 'Bạn là ai?',
                subtitle: 'Chọn một nhóm phù hợp nhất với bạn',
                badge: 'Chọn 1',
                children: _visitorTypes
                    .map(
                      (item) => _PreferenceChip(
                        label: item.title,
                        selected: _occupationCode == item.code,
                        onTap: () =>
                            setState(() => _occupationCode = item.code),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),

              // 2. Mục đích ghé trung tâm (Không icon)
              _OptionsChipCard(
                title: 'Mục đích ghé trung tâm',
                subtitle: 'Bạn có thể chọn nhiều mục đích',
                badge: '${_visitPurposeCodes.length} đã chọn',
                children: _visitPurposes
                    .map(
                      (item) => _PreferenceChip(
                        label: item.title,
                        selected: _visitPurposeCodes.contains(item.code),
                        onTap: () => _togglePurpose(item.code),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),

              // 3. Danh mục quan tâm (Không icon)
              if (_poiCategories.isNotEmpty) ...[
                _OptionsChipCard(
                  title: 'Danh mục quan tâm',
                  subtitle: 'Gợi ý các địa điểm yêu thích trên bản đồ',
                  badge: '${_preferredCategoryIds.length} đã chọn',
                  children: _poiCategories
                      .map(
                        (cat) => _PreferenceChip(
                          label: cat.name,
                          selected: _preferredCategoryIds.contains(
                            cat.categoryId,
                          ),
                          onTap: () => _toggleCategory(cat.categoryId),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ],
          ),
        ),
      },
      bottomNavigationBar: _isLoading || _errorMessage != null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE8EDF5))),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x120F172A),
                      blurRadius: 18,
                      offset: Offset(0, -5),
                    ),
                  ],
                ),
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving || _occupationCode == null
                        ? null
                        : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFB8CDF6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Lưu thay đổi',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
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
}

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF155EEF), AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29155EEF),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0x2BFFFFFF),
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: Padding(
              padding: EdgeInsets.all(10),
              child: Icon(Icons.auto_awesome_rounded, color: Colors.white),
            ),
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cá nhân hóa trải nghiệm',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Các lựa chọn màu xanh là sở thích hiện tại của bạn.',
                  style: TextStyle(
                    color: Color(0xFFEAF2FF),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionsChipCard extends StatelessWidget {
  const _OptionsChipCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.children,
  });

  final String title;
  final String subtitle;
  final String badge;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EBF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}

class _PreferenceChip extends StatelessWidget {
  const _PreferenceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F8),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 5),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF475569),
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
