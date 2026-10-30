# Wayflo — Phase 1 corrections and Phase 2 proposal

Date: 2026-10-27. Status: **PROPOSAL ONLY — NOT APPROVED FOR IMPLEMENTATION**.

This is a Codex review addendum to Antigravity's Phase 1 answer supplied in chat, not a replacement for a full source inventory. `docs/ANTIGRAVITY_PHASE1_REPORT.md` did not exist at review time. Only this document is created; no Dart code, UI tokens, routes or API contracts are changed.

## 1. Required corrections to Phase 1

| Report statement | Corrected finding | Evidence |
|---|---|---|
| Staff has six navigation tabs | Five bottom-navigation items. `_tab == 5` selects a separate internal map state, not a sixth bottom-navigation item. | `lib/features/staff/presentation/staff_home_page.dart` |
| StaffPoiDetailPage changes POI open/closed status | Current page reads POI detail and locates the placed POI on the 3D map. Do not claim status editing exists. | `lib/features/staff/presentation/staff_poi_detail_page.dart` |
| Staff resolve submits notes and photos | Current resolve operation sends a note. Existing report photos are displayed, not newly uploaded as resolution evidence. | `lib/features/staff/presentation/staff_incident_pages.dart`, `lib/features/incidents/data/incident_source.dart` |
| StaffActivationPage uses an ordinary Scaffold and breaks the background | It uses StaffScaffold with `mall-heart-portrait.png`. A visual defect must be reproduced through that wrapper before being asserted. | `lib/features/staff/presentation/staff_activation_page.dart` |
| Successful incident submission automatically pops | Submission displays the success view; the user chooses the return action. Preserve that flow. | `lib/features/visitor/presentation/poi_incident_report_page.dart` |
| CANCELLED is an optimistic update | It is set after cancellation API success, then the detail is refreshed. The local confirmed status survives refresh failure. Preserve onChanged updates on system back. | `lib/features/incidents/presentation/visitor_incident_pages.dart` |
| Text scale >=1.5 causes overflow | Unreproduced hypothesis. Record screen, viewport, text scale, exact exception and reproduction before calling it a confirmed bug. | Requires targeted layout tests or device evidence |
| Background discontinuities are confirmed | Unreproduced cases remain risks. Transparent status bar by itself neither proves nor disproves a continuous background. | Requires screenshot/device evidence and wrapper inspection |
| Four auth screens plus OTP are one 2–4-screen batch | Count OTP pages explicitly and split the batch. | Proposed batching rule |

Missing onDrag dismissal is observable in some forms, but does not by itself prove their action button is inaccessible. Test scrolling, insets and safe areas before changing it.

## 2. Design direction and scope

Keep the existing light Wayflo identity: blue actions, dark navy text, light surfaces and existing artwork. No new theme family, dependency, font or dark mode. Consolidate ownership and document semantic roles first; do not bulk-replace every existing style.

`entry_mockup_theme.dart` explicitly preserves an approved entry design independent of dashboard radii. `map_experience_theme.dart` is deliberately map-scoped. These differences are not automatically defects.

## 3. Token/component proposal

Paths below are relative to this mobile repository. Each row is a candidate scope, not blanket permission to edit the files.

| Current token / component | Proposal (exact values where relevant) | Candidate affected files | Risk / approval condition |
|---|---|---|---|
| WfDashColors + AppColors aliases | Keep primary `#1664FF`, text `#14213D`, secondary text `#64748B`, background `#F5F8FC`, surface `#FFFFFF`, border `#D3E0F1`. Keep existing aliases; no visual change in initial consolidation. | `lib/app/theme/wayflo_dash_tokens.dart`, `lib/app/theme/app_colors.dart` | Broad impact if values change. No global palette replacement; state/overlay contrast still needs measurement. |
| Semantic status colors | Retain success `#05A545`, danger `#EF334A` and existing warning/disabled tokens initially. Labels/icons must accompany color. | `lib/app/theme/wayflo_dash_tokens.dart`, `lib/core/widgets/app_top_notification.dart` | Do not assume every foreground/background pairing is accessible merely because it is a token. Review actual usages. |
| Geist styles in WfDashTextStyle, EntryText, MapText | Preserve roles: standard page title 24, entry hero title 28, body reading/input 16, compact data body 14, compact caption 12 or entry/map caption 14 according to context. Preserve current weights/line heights in the first batch. | `lib/app/theme/wayflo_dash_text_style.dart`, `lib/app/theme/entry_mockup_theme.dart`, `lib/app/theme/map_experience_theme.dart` | No global body14→16 or hero28→24 replacement. Any screen migration needs text-scale tests. |
| WfDashSpace | Retain gutter/card padding 16, card gap 12, control gap 8. Document a 4/8/12/16/24/32 spacing vocabulary using existing values where available. | `lib/app/theme/wayflo_dash_tokens.dart` | Adding aliases is low risk; changing padding at all call sites is not approved. |
| WfDashRadius.base=8 vs entry/map geometry | Keep compact dashboard radius 8; entry/control radius 14; entry/map cards 16; map sheet top radius 24. Existing Sky Glass special card20/sheet28 remain until their usages are inventoried. | `lib/app/theme/wayflo_dash_tokens.dart`, `lib/app/theme/entry_mockup_theme.dart`, `lib/app/theme/map_experience_theme.dart`, `lib/app/theme/wayflo_design_tokens.dart` | Do not change base=8 globally, replace all BorderRadius values, or delete a style family based only on different numbers. Generated-token provenance must be checked before edits. |
| AppPrimaryButton / DashEntryButton | Keep both as context adapters. Share behavior expectations: disabled while submitting, visible progress, semantic label; minimum action target 48, entry minimum height 52. Heights must be minimums, not text-clipping fixed heights. | `lib/core/widgets/app_primary_button.dart`, `lib/core/widgets/dash_entry.dart` | API callbacks and submission locks are frozen. Do not replace every button in one pass. |
| DashAuthField / dashEntryInput | Preserve validation, obscure-text toggle and focus. Use input font16; entry control radius14; minimum52 where already appropriate, allow multiline errors/content growth. | `lib/core/widgets/dash_auth.dart`, `lib/core/widgets/dash_entry.dart`, `lib/app/theme/entry_mockup_theme.dart` | Fixed height52 around the whole field can clip errors and enlarged text. No validators/controller/listener changes. |
| DashVisitorCard / DashProfileCard / SkyGlassPanel | Keep separate semantic surfaces for content, grouped profile actions and translucent presentation. Standardize padding/role documentation before any geometry migration. | `lib/core/widgets/dash_visitor_ui.dart`, `lib/core/widgets/dash_profile.dart`, `lib/core/widgets/sky_glass.dart` | Blur over maps may affect frame time. No added full-screen BackdropFilter or blanket shadows. |
| ContinuousPageScaffold / DashEntryPage / StaffScaffold | Preserve existing page artwork through header/status area while foreground content respects safe insets. Reuse wrappers; do not add a new root Scaffold family. | `lib/core/widgets/continuous_page_background.dart`, `lib/core/widgets/dash_entry.dart`, `lib/features/staff/presentation/staff_widgets.dart` | Nested Scaffold, SafeArea or changed extendBody behavior can cover map controls or double-inset content. Requires before/after captures. |
| MapFlowAppBar / Back controls | Preserve dynamic toolbar sizing and contextual back labels. Review minimum48 hit areas; retain current pop contracts and busy-state protection. | `lib/core/widgets/map_flow_ui.dart`, relevant existing Back widget file after inventory | Back behavior is not styling. Do not bypass PopScope, replace callbacks, or alter route results. |
| AppBottomNavigation | Preserve five Visitor/Staff navigation items, active index and map-specific treatment. Adapt label wrapping/text scaling without changing selection callbacks. | `lib/core/widgets/app_bottom_navigation.dart` | Do not create a sixth Staff tab or rebuild cached map widgets on every switch. |
| VisitorStateCard / AppTopNotification | Reuse loading/empty/error/success vocabulary. Preserve retry handlers, existing data on failed reload, confirmed mutation state and role-safe errors. | `lib/core/widgets/dash_visitor_ui.dart`, `lib/core/widgets/app_top_notification.dart` | Do not treat loading as empty or hide API errors with mock-success UI. |
| AppSheetHandle / existing dialogs / NavPanel | Keep map sheet24 and existing specialized geometry. Document close/confirm/destructive patterns; change at most one component category per approved batch. | `lib/core/widgets/app_sheet_handle.dart`, `lib/features/navigation/presentation/widgets/nav_theme.dart` | Sheet drag/dismiss gestures and modal route lifecycle may affect map interaction. |
| Keyboard dismissal | Preserve the global tap-outside behavior. Evaluate onDrag per form in later screen batches, keeping focus/submit semantics. | `lib/core/widgets/dismiss_keyboard_on_tap_outside.dart`; Staff form pages only after separate approval | Do not modify global behavior to fix an unreproduced local issue. |

## 4. Approval gates

### Phase 2A — documentation and usage mapping (recommended first)

- No Dart edits. For each proposed token/adapter, list actual active callers and scope overrides; record generated-source ownership.
- Build a contrast-pair checklist and state variants; do not claim compliance without measurements.
- Identify potential import cycles before extracting helpers. For example, the current map theme imports a core widget module; moving more theme dependencies across that boundary requires care.
- Supply screenshots/mockups for representative entry, dashboard/profile and map surfaces, labelled as proposals, not implemented results.

### Phase 2B — minimal code consolidation (not yet approved)

- Submit an explicit list of files and symbols to change, old→new values, screenshots and regression tests before editing.
- Initial candidates: existing token aliases and text-style ownership only, with unchanged rendered values. Do not simultaneously edit pages, navigation, auth/session, DTOs or API sources.
- No new theme family; no deletion of legacy/generated tokens until active usages are proven migrated.

### Later screen batches

Count real pages, not broad features. Auth can be split into Login/Register/RegisterOTP and ForgotPassword/OTPVerification/ResetPassword. Map work comes after lower-risk batches and requires real-device performance verification.

## 5. Required verification for approved code changes

- Record the current dirty working-tree baseline and obtain a safe checkpoint decision before implementation. Never reset/clean the shared repo or revert existing Codex work.
- Format only edited Dart files, run targeted analysis/tests, and separate baseline failures from new regressions.
- Layout checks: 320x640 and 390x844, text scales 1.0/1.5/2.0, keyboard open, long localized labels, safe insets and loading/error states. Preserve text scaling; do not clamp it away to pass tests.
- Screenshots must show header/status continuity. Verify screen-reader labels/focus order and touch targets.
- Auth/session/password-change, incident cancellation/list refresh, scoped notifications, route pop results and native-map lifecycle remain frozen behavior.
- Widget tests cannot establish native-map FPS or device push delivery. Profile on the actual test phone when available.

## 6. Handoff instruction to Antigravity

Read this review addendum alongside ANTIGRAVITY_HANDOFF.md. Correct the earlier report, then return the Phase 2A proposal/usage mapping. Do not edit Dart code, introduce new themes, apply global tokens, commit/push or proceed to a screen batch without explicit approval. Only edit the specifically authorized report/proposal documents.
