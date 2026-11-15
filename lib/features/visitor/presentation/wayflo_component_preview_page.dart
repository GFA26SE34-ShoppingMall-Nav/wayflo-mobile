import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

class WayFloComponentPreviewPage extends StatefulWidget {
  const WayFloComponentPreviewPage({super.key});

  @override
  State<WayFloComponentPreviewPage> createState() =>
      _WayFloComponentPreviewPageState();
}

class _WayFloComponentPreviewPageState
    extends State<WayFloComponentPreviewPage> {
  bool notifications = true;
  String selectedCategory = 'Tất cả';
  String mapMode = '2D';
  String buildingFilter = 'all';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: WayFloLargeTitle(
              title: 'WayFlo',
              subtitle: 'Component library · Apple HIG',
              trailing: WayFloIconButton(
                icon: Icons.info_outline_rounded,
                label: 'Thông tin',
                onPressed: () => showWayFloSheet<void>(
                  context: context,
                  builder: (_) => const Padding(
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
                    child: Text(
                      'Các component này dùng semantic token và sẽ được áp dụng dần cho role Visitor.',
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.pageInset,
            ),
            sliver: const SliverToBoxAdapter(child: _FoundationPreview()),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.pageInset,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const WayFloSectionHeader(
                    title: 'Bộ lọc và thanh chọn',
                    subtitle: 'Cùng chiều cao 44 pt và bán kính 12 pt',
                  ),
                  const SizedBox(height: WayFloTokens.space12),
                  WayFloFilterDropdown<String>(
                    value: buildingFilter,
                    semanticLabel: 'Lọc theo tòa nhà',
                    leading: Icons.apartment_rounded,
                    items: const {
                      'all': 'Tất cả tòa nhà',
                      'mall': 'WayFlo Demo Mall',
                    },
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => buildingFilter = value);
                      }
                    },
                  ),
                  const SizedBox(height: WayFloTokens.space12),
                  WayFloSegmentedControl<String>(
                    segments: const {'2D': 'Bản đồ 2D', '3D': 'Mô hình 3D'},
                    selected: mapMode,
                    onSelectionChanged: (val) => setState(() => mapMode = val),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.pageInset,
            ),
            sliver: SliverToBoxAdapter(
              child: WayFloSearchField(
                hint: 'Tìm tòa nhà, cửa hàng hoặc sự kiện',
                trailing: WayFloIconButton(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Quét mã QR',
                  onPressed: () {},
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space12),
          ),
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.pageInset,
              ),
              child: Row(
                children: [
                  for (final cat in [
                    'Tất cả',
                    'Ẩm thực',
                    'Thời trang',
                    'Giải trí',
                    'Tiện ích',
                  ]) ...[
                    WayFloFilterChip(
                      label: cat,
                      selected: selectedCategory == cat,
                      onSelected: (val) =>
                          setState(() => selectedCategory = cat),
                    ),
                    const SizedBox(width: WayFloTokens.space8),
                  ],
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space16),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.pageInset,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WayFloSectionHeader(
                    title: 'Địa điểm nổi bật',
                    subtitle: 'Được quan tâm tại WayFlo Demo Mall',
                    actionLabel: 'Xem tất cả',
                    onAction: () {},
                  ),
                  const SizedBox(height: WayFloTokens.space12),
                  WayFloCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Wrap(
                          spacing: WayFloTokens.space8,
                          runSpacing: WayFloTokens.space8,
                          children: [
                            WayFloStatusBadge(
                              label: 'Đang mở',
                              tone: WayFloStatusTone.success,
                              icon: Icons.circle,
                            ),
                            WayFloStatusBadge(
                              label: 'Nổi bật',
                              tone: WayFloStatusTone.info,
                            ),
                          ],
                        ),
                        const SizedBox(height: WayFloTokens.space16),
                        Text(
                          'Highlands Coffee',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: WayFloTokens.space4),
                        Text(
                          'Tầng 1 · WayFlo Demo Mall',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: WayFloTokens.space16),
                  const Row(
                    children: [
                      Expanded(child: WayFloLoading()),
                      SizedBox(width: WayFloTokens.space12),
                      Expanded(child: WayFloLoading()),
                    ],
                  ),
                  const SizedBox(height: WayFloTokens.space16),
                  Row(
                    children: [
                      WayFloMapControl(
                        icon: Icons.near_me_rounded,
                        label: 'Gần tôi',
                        selected: true,
                        onPressed: () {},
                      ),
                      const SizedBox(width: WayFloTokens.space12),
                      WayFloMapControl(
                        icon: Icons.layers_outlined,
                        label: 'Lớp bản đồ',
                        onPressed: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          SliverToBoxAdapter(
            child: WayFloGroupedSection(
              title: 'Tài khoản',
              footer:
                  'Các hàng liên quan được gom thành một nhóm thay vì mỗi hàng một card.',
              children: [
                WayFloListRow(
                  icon: Icons.person_outline_rounded,
                  title: 'Thông tin cá nhân',
                  subtitle: 'Tên, email và ảnh đại diện',
                  onTap: () {},
                ),
                WayFloListRow(
                  icon: Icons.notifications_none_rounded,
                  title: 'Thông báo',
                  trailing: Switch.adaptive(
                    value: notifications,
                    onChanged: (value) => setState(() => notifications = value),
                  ),
                ),
                WayFloListRow(
                  icon: Icons.logout_rounded,
                  title: 'Đăng xuất',
                  destructive: true,
                  onTap: () => showWayFloConfirmation(
                    context: context,
                    title: 'Đăng xuất khỏi WayFlo?',
                    message:
                        'Bạn sẽ cần đăng nhập lại để sử dụng các tính năng cá nhân.',
                    confirmLabel: 'Đăng xuất',
                    destructive: true,
                  ),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: WayFloTokens.pageInset),
            sliver: SliverToBoxAdapter(
              child: WayFloTextField(
                label: 'Email',
                hintText: 'user@example.com',
                prefixIcon: Icons.mail_outline_rounded,
                helperText: 'Dùng để nhận thông báo và ưu đãi đặc quyền',
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.pageInset,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  WayFloButton(
                    label: 'Khám phá tòa nhà',
                    icon: Icons.map_outlined,
                    onPressed: () {},
                  ),
                  const SizedBox(height: WayFloTokens.space12),
                  WayFloButton(
                    label: 'Lưu vào danh sách',
                    tone: WayFloButtonTone.secondary,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space24),
          ),
          SliverToBoxAdapter(
            child: WayFloStateView(
              tone: WayFloStateTone.empty,
              title: 'Chưa có địa điểm đã lưu',
              message:
                  'Lưu những nơi bạn quan tâm để tìm lại nhanh hơn trong lần ghé tiếp theo.',
              actionLabel: 'Khám phá địa điểm',
              onAction: () {},
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: WayFloTokens.space32),
          ),
        ],
      ),
    ),
  );
}

class _FoundationPreview extends StatelessWidget {
  const _FoundationPreview();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const WayFloSectionHeader(
        title: 'Nền tảng WayFlo',
        subtitle: 'Token màu và typography đã chốt',
      ),
      const SizedBox(height: WayFloTokens.space12),
      const Wrap(
        spacing: WayFloTokens.space8,
        runSpacing: WayFloTokens.space8,
        children: [
          _TokenSwatch('Primary', WayFloTokens.brandBlue),
          _TokenSwatch('Background', WayFloTokens.bgPrimary),
          _TokenSwatch('Subtle', WayFloTokens.bgTint),
          _TokenSwatch('Text', WayFloTokens.textPrimary),
          _TokenSwatch('Secondary', WayFloTokens.textSecondary),
          _TokenSwatch('Border', WayFloTokens.surfaceBorder),
          _TokenSwatch('Success', WayFloTokens.success),
          _TokenSwatch('Warning', WayFloTokens.warning),
          _TokenSwatch('Error', WayFloTokens.destructive),
        ],
      ),
      const SizedBox(height: WayFloTokens.space24),
      const Text(
        'WayFlo dẫn bạn đến đúng nơi',
        style: WayFloTypography.largeTitle,
      ),
      const SizedBox(height: WayFloTokens.space8),
      const Text('Khám phá tòa nhà', style: WayFloTypography.title1),
      const SizedBox(height: WayFloTokens.space8),
      const Text('Highlands Coffee', style: WayFloTypography.headline),
      const SizedBox(height: WayFloTokens.space4),
      const Text(
        'Nội dung, mô tả và nhãn điều khiển dùng body 16/22.',
        style: WayFloTypography.body,
      ),
      const SizedBox(height: WayFloTokens.space4),
      const Text('Tầng 1 · Cách 120 m', style: WayFloTypography.caption),
    ],
  );
}

class _TokenSwatch extends StatelessWidget {
  const _TokenSwatch(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: WayFloTokens.radiusControl,
            border: Border.all(color: WayFloTokens.surfaceBorder),
          ),
        ),
        const SizedBox(height: WayFloTokens.space4),
        Text(label, style: WayFloTypography.caption),
      ],
    ),
  );
}
