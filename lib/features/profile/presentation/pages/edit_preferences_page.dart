import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/preference_icons.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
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

  String _routeModeCode = 'FASTEST';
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
    _routeModeCode = RouteMode.fromPreference(preferences.routeMode).code;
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
    if (_isSaving || _isLoading || _errorMessage != null) return;
    final occupation = _occupationCode;
    if (occupation == null ||
        !_visitorTypes.any((item) => item.code == occupation)) {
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
        AppTopNotification.showSuccess(
          context,
          'Đã cập nhật sở thích cá nhân.',
        );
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
  Widget build(BuildContext context) => DashProfilePage(
    title: 'Sở thích & phong cách',
    bottom: _isLoading || _errorMessage != null
        ? null
        : DecoratedBox(
            decoration: BoxDecoration(
              color: WayFloTokens.bgPrimary.withValues(alpha: .94),
              border: const Border(
                top: BorderSide(color: WayFloTokens.separatorOpaque),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: DashEntryButton(
                  'Lưu thay đổi',
                  loading: _isSaving,
                  onPressed:
                      _isSaving ||
                          !_visitorTypes.any(
                            (item) => item.code == _occupationCode,
                          )
                      ? null
                      : _handleSave,
                ),
              ),
            ),
          ),
    child: _isLoading
        ? const Center(child: WayFloLoading(label: 'Đang tải sở thích…'))
        : _errorMessage != null
        ? ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashProfileState(
                title: 'Chưa tải được sở thích',
                message: _errorMessage!,
                onRetry: _loadData,
              ),
            ],
          )
        : WayFloRefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (widget.preferences?.isConfigured == false ||
                    _occupationCode == null) ...[
                  const Text(
                    'Thiết lập lần đầu',
                    style: WayFloTypography.headline,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Chọn những điều phù hợp với bạn, rồi lưu để bắt đầu.',
                    style: WayFloTypography.body,
                  ),
                  const SizedBox(height: 16),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: WayFloTokens.space12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        color: WayFloTokens.brandBlue,
                        size: 24,
                      ),
                      const SizedBox(width: WayFloTokens.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cá nhân hóa trải nghiệm',
                              style: WayFloTypography.headline,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _personalizationEnabled
                                  ? 'Dùng sở thích để gợi ý địa điểm phù hợp.'
                                  : 'Đã tắt gợi ý cá nhân hóa. Sở thích vẫn được lưu.',
                              style: WayFloTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Switch.adaptive(
                        value: _personalizationEnabled,
                        activeTrackColor: WayFloTokens.brandBlue,
                        activeThumbColor: WayFloTokens.bgPrimary,
                        onChanged: _isSaving
                            ? null
                            : (value) => setState(
                                () => _personalizationEnabled = value,
                              ),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  height: WayFloTokens.space24,
                  color: WayFloTokens.separatorOpaque,
                ),
                _PreferenceSection(
                  title: 'Bạn là ai?',
                  subtitle: 'Chọn một nhóm phù hợp nhất',
                  badge: 'Chọn 1',
                  children: [
                    for (final item in _visitorTypes)
                      _PreferenceChoice(
                        label: item.title,
                        icon: visitorTypeIcon(item),
                        selected: _occupationCode == item.code,
                        single: true,
                        onTap: _isSaving
                            ? null
                            : () => setState(() => _occupationCode = item.code),
                      ),
                  ],
                ),
                const Divider(
                  height: WayFloTokens.space24,
                  color: WayFloTokens.separatorOpaque,
                ),
                _PreferenceSection(
                  title: 'Mục đích ghé thăm',
                  subtitle: 'Có thể chọn nhiều mục đích',
                  badge: '${_visitPurposeCodes.length} đã chọn',
                  children: [
                    for (final item in _visitPurposes)
                      _PreferenceChoice(
                        label: item.title,
                        icon: visitPurposeIcon(item),
                        selected: _visitPurposeCodes.contains(item.code),
                        onTap: _isSaving
                            ? null
                            : () => _togglePurpose(item.code),
                      ),
                  ],
                ),
                const Divider(
                  height: WayFloTokens.space24,
                  color: WayFloTokens.separatorOpaque,
                ),
                _PreferenceSection(
                  title: 'Sở thích',
                  grid: true,
                  subtitle: 'Những địa điểm bạn muốn khám phá',
                  badge: '${_preferredCategoryIds.length} đã chọn',
                  children: _poiCategories.isEmpty
                      ? [
                          const Text(
                            'Chưa có danh mục từ máy chủ.',
                            style: WayFloTypography.caption,
                          ),
                        ]
                      : [
                          for (final category in _poiCategories)
                            _PreferenceChoice(
                              label: category.name,
                              icon: preferenceCategoryIcon(category),
                              selected: _preferredCategoryIds.contains(
                                category.categoryId,
                              ),
                              onTap: _isSaving
                                  ? null
                                  : () => _toggleCategory(category.categoryId),
                            ),
                        ],
                ),
                const Divider(
                  height: WayFloTokens.space24,
                  color: WayFloTokens.separatorOpaque,
                ),
                _PreferenceSection(
                  title: 'Phong cách di chuyển',
                  subtitle: 'Cách bạn muốn tìm đường trong tòa nhà',
                  badge: 'Chọn 1',
                  children: [
                    for (final mode in RouteMode.values)
                      SizedBox(
                        width: double.infinity,
                        child: _PreferenceChoice(
                          label: mode.label,
                          subtitle: mode.hint,
                          icon: switch (mode) {
                            RouteMode.fastest => Icons.schedule_outlined,
                            RouteMode.accessible => Icons.elevator_outlined,
                            RouteMode.fewestTransfers => Icons.layers_outlined,
                          },
                          single: true,
                          selected: _routeModeCode == mode.code,
                          onTap: _isSaving
                              ? null
                              : () =>
                                    setState(() => _routeModeCode = mode.code),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
  );
}

class _PreferenceSection extends StatelessWidget {
  const _PreferenceSection({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.children,
    this.grid = false,
  });
  final String title, subtitle, badge;
  final List<Widget> children;
  final bool grid;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(title, style: WayFloTypography.headline)),
          const SizedBox(width: WayFloTokens.space8),
          Text(
            badge,
            style: WayFloTypography.caption.copyWith(
              color: WayFloTokens.textSecondary,
            ),
          ),
        ],
      ),
      const SizedBox(height: WayFloTokens.space4),
      Text(
        subtitle,
        style: WayFloTypography.caption.copyWith(
          color: WayFloTokens.textSecondary,
        ),
      ),
      const SizedBox(height: WayFloTokens.space12),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns =
              grid &&
                  constraints.maxWidth >= 340 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 20
              ? 2
              : 1;
          if (columns == 1) return Column(children: children);
          return Wrap(
            spacing: WayFloTokens.space12,
            runSpacing: WayFloTokens.space4,
            children: [
              for (final child in children)
                SizedBox(
                  width: (constraints.maxWidth - WayFloTokens.space12) / 2,
                  child: child,
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _PreferenceChoice extends StatelessWidget {
  const _PreferenceChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.single = false,
  });
  final String label;
  final String? subtitle;
  final IconData icon;
  final bool selected, single;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: single,
    enabled: onTap != null,
    child: Material(
      color: selected ? WayFloTokens.selectedFill : WayFloTokens.transparent,
      borderRadius: WayFloTokens.radiusControl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: selected
              ? null
              : const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: WayFloTokens.separatorOpaque),
                  ),
                ),
          padding: const EdgeInsets.symmetric(
            horizontal: WayFloTokens.space8,
            vertical: WayFloTokens.space12,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  icon,
                  size: WayFloTokens.space24,
                  color: WayFloTokens.brandBlue,
                ),
              ),
              const SizedBox(width: WayFloTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: WayFloTypography.body),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: WayFloTokens.space8),
              ExcludeSemantics(
                child: Icon(
                  single
                      ? (selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked)
                      : (selected
                            ? Icons.check_box
                            : Icons.check_box_outline_blank),
                  size: WayFloTokens.space20,
                  color: selected
                      ? WayFloTokens.brandBlue
                      : WayFloTokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
