import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import '../data/legal_content.dart';

/// Public, offline-readable documents. Reading never changes registration consent.
class LegalDocumentPage extends StatefulWidget {
  const LegalDocumentPage({super.key, this.privacy = false});
  final bool privacy;

  @override
  State<LegalDocumentPage> createState() => _LegalDocumentPageState();
}

class _LegalDocumentPageState extends State<LegalDocumentPage> {
  final _scroll = ScrollController();
  final _anchors = {
    for (final section in legalSections) section.id: GlobalKey(),
  };

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jump(String id) {
    final target = _anchors[id]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WayFloTokens.motionStandard,
      curve: WayFloTokens.motionCurve,
    );
  }

  Future<void> _contact() async {
    try {
      if (await launchUrl(Uri(scheme: 'mailto', path: 'staff@wayflo.vn'))) {
        return;
      }
    } catch (_) {
      // An email client is optional; copying remains available on every device.
    }
    await Clipboard.setData(const ClipboardData(text: 'staff@wayflo.vn'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã sao chép staff@wayflo.vn')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = widget.privacy
        ? legalSections
              .where((s) => s.id == 'quyen-rieng-tu' || s.id == 'lien-he')
              .toList()
        : legalSections;
    return ContinuousPageBackground(
      force: true,
      child: Scaffold(
        backgroundColor: WayFloTokens.transparent,
        appBar: const WayFloAppBar(backgroundColor: WayFloTokens.transparent),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ĐỒNG HÀNH CÙNG WAYFLO',
                        style: WayFloTypography.caption.copyWith(
                          color: WayFloTokens.brandBlue,
                          fontWeight: WayFloTypography.semibold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.privacy
                            ? 'Chính sách quyền riêng tư'
                            : 'Điều khoản dịch vụ',
                        style: WayFloTypography.title1,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.privacy
                            ? 'Nội dung dữ liệu và quyền riêng tư trong Điều khoản dịch vụ WayFlo.'
                            : 'Những nguyên tắc giúp chúng ta cùng xây dựng một trải nghiệm kết nối, an toàn và minh bạch.',
                        style: WayFloTypography.body.copyWith(
                          color: WayFloTokens.textSecondary,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 20,
                            color: WayFloTokens.brandBlue,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Dành cho người dùng và tổ chức sử dụng WayFlo',
                              style: WayFloTypography.subheadline,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      LiquidGlassSurface(
                        borderRadius: WayFloTokens.radiusCard,
                        shadow: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: ExpansionTile(
                            title: const Text(
                              'Trong trang này',
                              style: WayFloTypography.headline,
                            ),
                            initiallyExpanded: false,
                            shape: const Border(),
                            collapsedShape: const Border(),
                            children: [
                              for (final section in sections)
                                ListTile(
                                  title: Text(
                                    section.title,
                                    style: WayFloTypography.subheadline,
                                  ),
                                  leading: Text(
                                    (legalSections.indexOf(section) + 1)
                                        .toString()
                                        .padLeft(2, '0'),
                                    style: WayFloTypography.caption.copyWith(
                                      color: WayFloTokens.brandBlue,
                                    ),
                                  ),
                                  onTap: () => _jump(section.id),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: WayFloTokens.bgPrimary,
                          borderRadius: WayFloTokens.radiusCard,
                          border: Border.all(color: WayFloTokens.borderSubtle),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Vui lòng đọc kỹ các nội dung dưới đây trước khi sử dụng. Bạn có thể chọn từng mục trong mục lục để tìm nhanh thông tin cần thiết.',
                                style: WayFloTypography.subheadline,
                              ),
                              for (final section in sections)
                                Padding(
                                  key: _anchors[section.id],
                                  padding: const EdgeInsets.only(top: 28),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (legalSections.indexOf(section) + 1)
                                                .toString()
                                                .padLeft(2, '0'),
                                            style: WayFloTypography.subheadline
                                                .copyWith(
                                                  color: WayFloTokens.brandBlue,
                                                ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Semantics(
                                              header: true,
                                              child: Text(
                                                section.title,
                                                style:
                                                    WayFloTypography.headline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      for (final paragraph
                                          in section.paragraphs)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 14,
                                          ),
                                          child: Text(
                                            paragraph,
                                            style: WayFloTypography.body
                                                .copyWith(
                                                  color: WayFloTokens
                                                      .textSecondary,
                                                  height: 1.75,
                                                ),
                                          ),
                                        ),
                                      if (section.id == 'lien-he')
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: TextButton.icon(
                                            onPressed: _contact,
                                            icon: const Icon(
                                              Icons.mail_outline_rounded,
                                            ),
                                            label: const Text(
                                              'staff@wayflo.vn',
                                            ),
                                          ),
                                        ),
                                      const Divider(
                                        height: 1,
                                        color: WayFloTokens.borderSubtle,
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 24),
                              const Text(
                                'Cảm ơn bạn đã lựa chọn WayFlo.\nCùng kết nối không gian, nâng tầm trải nghiệm.',
                                style: WayFloTypography.subheadline,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.privacy)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const LegalDocumentPage(),
                              ),
                            ),
                            child: const Text('Đọc toàn bộ Điều khoản dịch vụ'),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => _scroll.animateTo(
                          0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : WayFloTokens.motionStandard,
                          curve: WayFloTokens.motionCurve,
                        ),
                        icon: const Icon(Icons.arrow_upward_rounded),
                        label: const Text('Về đầu trang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
