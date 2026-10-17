import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'edit_preferences_page.dart';

/// Displays only explicit preferences from the server, never inferred AI claims.
class PersonalizationSummaryPage extends StatefulWidget {
  const PersonalizationSummaryPage({super.key});
  @override
  State<PersonalizationSummaryPage> createState() =>
      _PersonalizationSummaryPageState();
}

class _PersonalizationSummaryPageState
    extends State<PersonalizationSummaryPage> {
  bool _loading = true;
  String? _error;
  UserPreferences? _preferences;
  PersonalizationOptions? _options;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final prefsFuture = AppDependencies.getUserPreferences();
    final optionsFuture = AppDependencies.getPersonalizationOptions();
    final prefs = await prefsFuture;
    final options = await optionsFuture;
    if (!mounted) return;
    setState(() {
      _loading = false;
      switch (prefs) {
        case Success(:final data):
          _preferences = data;
        case ResultFailure(:final failure):
          _error = failure.message;
      }
      switch (options) {
        case Success(:final data):
          _options = data;
        case ResultFailure(:final failure):
          _error ??= failure.message;
      }
    });
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditPreferencesPage(preferences: _preferences),
      ),
    );
    if (mounted) await _load();
  }

  String _optionName(String code, List<OptionItem> options) {
    for (final option in options) {
      if (option.code == code) return option.title;
    }
    return code;
  }

  @override
  Widget build(BuildContext context) => DashProfilePage(
    title: 'AI hiểu gì về bạn',
    background: 'glass-loop-portrait.png',
    child: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                if (_error != null)
                  DashProfileState(
                    title: 'Chưa tải được dữ liệu',
                    message: _error!,
                    onRetry: _load,
                  )
                else ...[
                  DashProfileCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.auto_awesome_outlined,
                          color: WfDashColors.primary,
                          size: 28,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Trải nghiệm bắt đầu từ bạn',
                          style: WfDashType.pageTitle,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Đây là những thông tin bạn đã chọn và lưu trên WayFlo, không phải kết luận do AI suy luận.',
                          style: WfDashType.body,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _preferences?.personalizationEnabled == true
                              ? 'Gợi ý cá nhân hóa đang bật'
                              : 'Gợi ý cá nhân hóa đang tắt',
                          style: WfDashType.body.copyWith(
                            fontWeight: FontWeight.w500,
                            color: WfDashColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_preferences?.isConfigured != true) ...[
                    const SizedBox(height: 12),
                    const DashProfileState(
                      title: 'Chưa thiết lập sở thích',
                      message:
                          'Bạn chưa lưu lựa chọn cá nhân hóa. Hãy chọn sở thích và cách di chuyển phù hợp với mình.',
                    ),
                  ] else ...[
                    const DashProfileSection('Thông tin bạn đã chia sẻ'),
                    DashProfileCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SummaryValue(
                            label: 'Nhóm khách',
                            values: [
                              if (_preferences!.occupation.isNotEmpty)
                                _optionName(
                                  _preferences!.occupation,
                                  _options!.visitorTypes,
                                ),
                            ],
                          ),
                          const Divider(height: 32),
                          _SummaryValue(
                            label: 'Mục đích ghé thăm',
                            values: [
                              for (final code in _preferences!.visitPurpose)
                                _optionName(code, _options!.visitPurposes),
                            ],
                          ),
                          const Divider(height: 32),
                          _SummaryValue(
                            label: 'Danh mục quan tâm',
                            values: [
                              for (final id
                                  in _preferences!.preferredCategories)
                                _options!.poiCategories
                                        .where((cat) => cat.categoryId == id)
                                        .firstOrNull
                                        ?.name ??
                                    id,
                            ],
                          ),
                          const Divider(height: 32),
                          _SummaryValue(
                            label: 'Phong cách di chuyển',
                            values: [
                              RouteMode.fromPreference(
                                _preferences!.routeMode,
                              ).label,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  DashEntryButton(
                    _preferences?.isConfigured == true
                        ? 'Chỉnh sửa sở thích'
                        : 'Thiết lập sở thích',
                    outlined: true,
                    onPressed: _edit,
                    icon: const Icon(Icons.tune_outlined, size: 18),
                  ),
                  const SizedBox(height: 24),
                  const DashProfileState(
                    title: 'Về dữ liệu AI',
                    message:
                        'Máy chủ chưa cung cấp kết quả phân tích AI hoặc độ tin cậy. WayFlo không tự tạo các nhận định này.',
                  ),
                ],
              ],
            ),
          ),
  );
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.values});
  final String label;
  final List<String> values;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: WfDashType.caption),
      const SizedBox(height: 8),
      if (values.isEmpty)
        const Text('Chưa chọn', style: WfDashType.body)
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in values)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: const BoxDecoration(
                  color: WfDashColors.tint100,
                  borderRadius: WfDashRadius.all,
                ),
                child: Text(value, style: WfDashType.body),
              ),
          ],
        ),
    ],
  );
}
