# Approved store directory revision

Implemented the separately approved Cửa hàng & tiện ích concept, not a new
redesign of all Visitor/Staff screens.

- White reading surface with pale-blue static brand ribbons, no atrium photo.
- Building context with icon; equal-width floor/category controls.
- Compact continuous rows with 44px identity, aligned separators, store name and
  category/floor metadata. Extra lines remain available at large text scales.
- Reuses exact existing brand assets; missing media uses initials, without
  pretending to have a photo or assigning another shop's logo.
- Known English floor display labels are localized; IDs/custom names untouched.
- Keeps Visitor/Staff permissions, search debounce/stale response guard, filters,
  error/empty states, pagination and detail navigation from develop integration.
- List bottom padding includes the gesture safe inset.

Validation: analyzer clean; full suite **733 passed, 3 skipped**. New tests check
320px enlarged text and 393px normal text, equal filter widths and localization.
Rendered Flutter preview: `build/store-catalog-preview.png` (fixture content).

Built the release APK and installed with `adb install -r` on Redmi Note 8.
Install returned Success; MainActivity launched with Status ok and was resumed.
Device lastUpdateTime: 2026-10-19 13:18:13. No DEBUGGABLE flag.
APK: `C:/Users/huybe/Documents/ChatGPT/Mobile/releases/WayFlo-store-catalog-release-20261019.apk`.
Local HTTP allowed only for the existing backend host in the test artifact;
source release manifest restored to HTTPS default after build. No Git push.

User workflow preference: after each future UI change, build release (not debug),
install on the connected Redmi with data preserved, launch, and verify the update.
If the device is offline or installation fails, report that explicitly.
