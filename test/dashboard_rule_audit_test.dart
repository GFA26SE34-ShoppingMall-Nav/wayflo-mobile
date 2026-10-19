import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_option_tile.dart';

const dashboardSources = <String>[
  'lib/features/building/presentation/map3d/owner_three_map_view.dart',
  'lib/features/home/presentation/widgets/home_map_attribution.dart',
  'lib/features/authentication/presentation/widgets/auth_page_layout.dart',
  'lib/features/visitor/presentation/visitor_widgets.dart',
  'lib/features/visitor/presentation/visitor_preview_settings_page.dart',
  'lib/features/visitor/presentation/visitor_poi_detail_page.dart',
  'lib/features/visitor/presentation/visitor_events_page.dart',
  'lib/features/visitor/presentation/visitor_discovery_pages.dart',
  'lib/features/visitor/presentation/visitor_assistant_page.dart',
  'lib/features/visitor/presentation/saved_places_page.dart',
  'lib/features/visitor/presentation/poi_search_page.dart',
  'lib/features/visitor/presentation/poi_incident_report_page.dart',
  'lib/features/visitor/presentation/offer_detail_page.dart',
  'lib/features/navigation/presentation/widgets/route_panels.dart',
  'lib/features/navigation/presentation/widgets/poi_detail_sheet.dart',
  'lib/features/navigation/presentation/widgets/nav_theme.dart',
  'lib/features/profile/presentation/pages/profile_page.dart',
  'lib/features/profile/presentation/pages/personalization_summary_page.dart',
  'lib/features/profile/presentation/pages/edit_profile_page.dart',
  'lib/features/profile/presentation/pages/edit_preferences_page.dart',
  'lib/features/staff/presentation/staff_widgets.dart',
  'lib/features/staff/presentation/staff_shift_pages.dart',
  'lib/features/staff/presentation/staff_poi_detail_page.dart',
  'lib/features/staff/presentation/staff_password_change_page.dart',
  'lib/features/staff/presentation/staff_operations_page.dart',
  'lib/features/staff/presentation/staff_home_page.dart',
  'lib/features/staff/presentation/staff_activation_page.dart',
  'lib/features/staff/presentation/reference_staff_widgets.dart',
  'lib/features/building/presentation/widgets/poi_gallery.dart',
  'lib/features/building/presentation/widgets/building_details_sheet.dart',
  'lib/features/onboarding/presentation/pages/onboarding_page.dart',
  'lib/features/home/presentation/pages/home_page.dart',
  'lib/features/authentication/presentation/pages/reset_password_page.dart',
  'lib/features/authentication/presentation/pages/register_page.dart',
  'lib/features/authentication/presentation/pages/register_otp_page.dart',
  'lib/features/authentication/presentation/pages/otp_verification_page.dart',
  'lib/features/authentication/presentation/pages/login_page.dart',
  'lib/features/authentication/presentation/pages/forgot_password_page.dart',
  'lib/features/recommendation/presentation/recommendation_block.dart',
  'lib/features/navigation/presentation/pages/route_setup_page.dart',
  'lib/features/navigation/presentation/pages/poi_picker_page.dart',
  'lib/features/building/presentation/pages/building_search_page.dart',
  'lib/features/building/presentation/pages/building_poi_list_page.dart',
  'lib/features/building/presentation/pages/building_3d_page.dart',
  'lib/features/blocks/presentation/widgets/quick_block_sheet.dart',
  'lib/features/search/presentation/recent_searches_list.dart',
  'lib/features/personalization/presentation/widgets/setup_theme.dart',
  'lib/features/personalization/presentation/widgets/setup_step_header.dart',
  'lib/features/personalization/presentation/widgets/setup_scaffold.dart',
  'lib/features/personalization/presentation/widgets/setup_option_tile.dart',
  'lib/features/personalization/presentation/widgets/setup_bottom_actions.dart',
  'lib/features/personalization/presentation/widgets/dash_setup_ui.dart',
  'lib/features/personalization/presentation/pages/visit_purpose_page.dart',
  'lib/features/personalization/presentation/pages/user_type_page.dart',
  'lib/features/personalization/presentation/pages/profile_ready_page.dart',
  'lib/features/personalization/presentation/pages/preferences_page.dart',
  'lib/features/personalization/presentation/pages/location_permission_page.dart',
  'lib/features/personalization/presentation/pages/experience_setup_intro_page.dart',
  'lib/features/splash/presentation/pages/splash_page.dart',
];

void main() {
  test('Const text roles match approved size, line height and weight', () {
    final roles = <TextStyle, TextStyle>{
      WfDashTextStyle.body(): WfDashType.body,
      WfDashTextStyle.button(): WfDashType.button,
      WfDashTextStyle.caption(): WfDashType.caption,
      WfDashTextStyle.input(): WfDashType.input,
      WfDashTextStyle.cardTitle(): WfDashType.cardTitle,
      WfDashTextStyle.pageTitle(): WfDashType.pageTitle,
      WfDashTextStyle.metric(): WfDashType.metric,
      WfDashTextStyle.metricSmall(): WfDashType.metricSmall,
    };
    for (final entry in roles.entries) {
      expect(entry.key.fontFamily, 'Geist');
      expect(entry.key.fontSize, entry.value.fontSize);
      expect(entry.key.height, entry.value.height);
      expect(entry.key.fontWeight, entry.value.fontWeight);
      expect(entry.key.fontFeatures, entry.value.fontFeatures);
    }
  });
  for (final path in dashboardSources) {
    test('Dashboard source follows typography and palette rules: $path', () {
      final source = File(path).readAsStringSync();
      expect(
        RegExp(r'\bTextStyle\(').allMatches(source),
        isEmpty,
        reason: 'Use a dashboard text role, not screen-specific typography.',
      );
      expect(
        RegExp(r'\b(?:AppColors|WfColors|WfType)\.').allMatches(source),
        isEmpty,
        reason:
            'Do not import the old palette/typography into migrated screens.',
      );
      expect(
        RegExp(r'fontSize\s*:').allMatches(source),
        isEmpty,
        reason: 'Sizes belong to typography roles.',
      );
      expect(source, isNot(contains('StadiumBorder(')));
    });
  }
  testWidgets('Compact selection preserves 16px padding and mobile geometry', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SetupOptionTile(
            icon: Icons.person_outline,
            title: 'Nhóm người dùng',
            selected: false,
            compact: true,
            onTap: () {},
          ),
        ),
      ),
    );
    final card = t.widget<Container>(
      find
          .descendant(
            of: find.byType(SetupOptionTile),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(card.padding, const EdgeInsets.all(WfDashSpace.cardPadding));
    expect(
      (card.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(16),
    );
    expect(
      t.getSize(find.byType(SetupOptionTile)).height,
      greaterThanOrEqualTo(WfDashSize.touchTarget),
    );
  });
  testWidgets('Status badges use dashboard semantic palette and dimensions', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppStatusBadge('Đang trực', color: WfDashColors.success),
        ),
      ),
    );
    final surface = t.widget<Container>(
      find
          .descendant(
            of: find.byType(AppStatusBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.borderRadius, WfDashRadius.all);
    expect(decoration.color, WfDashColors.successBackground);
    expect(
      surface.padding,
      const EdgeInsets.symmetric(
        horizontal: WfDashStatus.paddingX,
        vertical: WfDashStatus.paddingY,
      ),
    );
    expect(
      t.widget<Text>(find.text('Đang trực')).style!.color,
      WfDashSemantic.successText,
    );
  });
  test('All action variants keep 8px corners and >=44px touch size', () {
    for (final style in [
      DashVisitorVisuals.actionStyle(),
      DashVisitorVisuals.actionStyle(secondary: true),
      DashVisitorVisuals.actionStyle(danger: true),
    ]) {
      for (final states in [
        <WidgetState>{},
        {WidgetState.disabled},
        {WidgetState.pressed},
      ]) {
        final shape = style.shape!.resolve(states)! as RoundedRectangleBorder;
        expect(shape.borderRadius, WfDashRadius.all);
        expect(
          style.minimumSize!.resolve(states)!.height,
          greaterThanOrEqualTo(44),
        );
        expect(
          style.textStyle!.resolve(states)!.fontSize,
          WfDashType.button.fontSize,
        );
      }
    }
  });
}
