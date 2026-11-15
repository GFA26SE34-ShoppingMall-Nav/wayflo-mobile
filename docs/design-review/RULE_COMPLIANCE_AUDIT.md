# Dashboard rule audit — 2026-10-17

## Scope and acceptance

The approved source is the user's Downloads/wayflo_dash_tokens.dart. Existing repository additions for Buttons, Input, Status, Navigation, Overlays and Motion remain in use. This audit does not alter the user's Downloads file or change the base token values.

56 migrated presentation sources are enumerated in test/dashboard_rule_audit_test.dart: entry/authentication, profile, Visitor discovery/building/maps/navigation, Staff, initial Visitor setup and their feature-level shared widgets. Core dashboard and shared UI helpers are checked by widget/style tests and code review.

## Corrections

- Replaced 280 screen-local TextStyle declarations with const dashboard text roles. Size, weight, line height and font family now have one implementation. Metric roles retain tabular figures.
- Replaced the old palette aliases and near-duplicate UI colors with dashboard colors. ReferenceStyle aliases now resolve to dashboard values.
- Card content uses 16 px padding, including compact setup choices; card height can grow instead of forcing content into 72 px.
- Shared buttons and controls retain 8 px corners and at least 44 px touch targets; primary/secondary action padding and text use the button tokens.
- Status badges use the specified semantic background, foreground, border, padding and typography instead of custom alpha tints.
- Entry/profile base text themes now use the dashboard body, input, caption, heading and label roles.
- Setup Back no longer imports the legacy entry theme. Shared notification colors/corners and reduced-motion animation use dashboard tokens.
- Per-page background choices are preserved through nested theme wrappers. Existing Staff tab test verifies four distinct assets and catches inheritance regressions.

## Explicit distinctions

- Circular avatars, status/validation dots and progress remain circular as permitted.
- The WayFlo wordmark is a brand mark, not body text; avatar initials scale within avatars.
- Map building footprints/pin paths are map geometry, not UI cards. Their actual shapes were preserved.
- Search debounce and authentication timing are business/interaction scheduling, not decorative animation; they were not changed.
- Input padding follows Input tokens; chip/segmented/status padding follows their own tokens, rather than applying card padding to every control.
- Unused legacy theme classes are not presented as migrated screens; no claim is made that every legacy token file has been deleted.

## Evidence

- test/dashboard_rule_audit_test.dart: source guards for 56 files (no local font size/TextStyle, no old typography/palette imports, no pill borders), const-role parity, card padding/radius/touch target, semantic badge and action variants.
- Existing layout tests cover narrow screens, landscape, enlarged text and keyboard. Rendered previews use bundled Geist and real registered artwork.
- Existing behavioral tests retain selection, retry, authentication, shifts/handover permissions and cached map-route assertions.
- Dart analyze on lib and the new audit test: no issues found.
- Final full suite: 556 passed, 2 skipped. UI preview run was reviewed with the registered backgrounds; no overflow failures remain in the tested layouts.
- APK debug build: successful. No live API testing in this audit. No API/data/model/controller implementation changes were introduced.

UI approval remains a user review step. Automated rule checks are evidence of the specified properties, not a guarantee that every possible device/content combination has been visually inspected.
