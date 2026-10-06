import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class ProfileReadyPage extends StatefulWidget {
  const ProfileReadyPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<ProfileReadyPage> createState() => _ProfileReadyPageState();
}

class _ProfileReadyPageState extends State<ProfileReadyPage> {
  bool _isSubmitting = false;

  Future<void> _handleStartExploring() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    final result = await AppDependencies.updatePreferences(
      routeMode: widget.draft.routeMode,
      preferredCategories: widget.draft.preferredCategoryIds.toList(),
      personalizationEnabled: widget.draft.personalizationEnabled,
      occupation: widget.draft.occupationCode ?? 'OFFICE_WORKER',
      visitPurpose: widget.draft.visitPurposeCodes.toList(),
    );

    if (!mounted) return;

    switch (result) {
      case Success():
        await AppDependencies.onboardingStorage
            .setOnboardingCompleted(widget.draft.email);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const HomePage()),
          (route) => false,
        );
      case ResultFailure(:final failure):
        setState(() => _isSubmitting = false);
        AppTopNotification.showError(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  // Hero Check Badge
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      color: Color(0xFFECFDF5),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1F10B981),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Container(
                      margin: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Title & Subtitle
                  const Text(
                    'Hồ sơ của bạn đã sẵn sàng',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: setupText,
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'WayFlo đã sẵn sàng đề xuất không gian và đường đi tối ưu dành riêng cho bạn.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: setupMuted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Summary Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0C000000),
                          blurRadius: 16,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Section 1: Nhóm người dùng
                        _buildSectionHeader(
                          icon: Icons.person_outline_rounded,
                          title: 'Nhóm người dùng',
                        ),
                        const SizedBox(height: 8),
                        _buildBadge(
                          widget.draft.occupationTitle ?? 'Chưa chọn',
                          isPrimary: true,
                        ),

                        const SizedBox(height: 14),
                        const Divider(height: 1, color: Color(0xFFEDF0F5)),
                        const SizedBox(height: 14),

                        // Section 2: Mục đích ghé thăm
                        _buildSectionHeader(
                          icon: Icons.flag_outlined,
                          title: 'Mục đích ghé thăm',
                        ),
                        const SizedBox(height: 8),
                        if (widget.draft.visitPurposeTitles.isEmpty)
                          const Text(
                            'Chưa chọn',
                            style: TextStyle(color: setupMuted, fontSize: 12.5),
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.draft.visitPurposeTitles
                                .map((title) => _buildBadge(title))
                                .toList(),
                          ),

                        const SizedBox(height: 14),
                        const Divider(height: 1, color: Color(0xFFEDF0F5)),
                        const SizedBox(height: 14),

                        // Section 3: Danh mục quan tâm
                        _buildSectionHeader(
                          icon: Icons.storefront_outlined,
                          title: 'Danh mục quan tâm',
                        ),
                        const SizedBox(height: 8),
                        if (widget.draft.preferredCategoryNames.isEmpty)
                          const Text(
                            'Chưa chọn',
                            style: TextStyle(color: setupMuted, fontSize: 12.5),
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.draft.preferredCategoryNames.values
                                .map((name) => _buildBadge(name))
                                .toList(),
                          ),

                        const SizedBox(height: 18),

                        // AI Info box
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F7FC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E9F5)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                color: setupBlue,
                                size: 17,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Thuật toán WayFlo AI sẽ tự động học và tinh chỉnh theo từng địa điểm bạn ghé thăm.',
                                  style: TextStyle(
                                    color: setupMuted,
                                    fontSize: 11.5,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // Bottom Action Buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text(
                      'Sửa lại',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: setupMuted,
                      side: const BorderSide(color: Color(0xFFDDE3EA)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleStartExploring,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Khám phá ngay',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: setupBlue),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            color: setupText,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(String label, {bool isPrimary = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: isPrimary ? setupBlue : const Color(0xFFEFF4FC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isPrimary ? Colors.white : const Color(0xFF2B3A4E),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
