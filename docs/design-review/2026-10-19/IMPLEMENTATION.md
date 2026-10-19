# Visitor & Staff UI refresh

Approved direction: 33-screen MobileMockup review, 19 October 2026.
Actual repo: `C:/Users/huybe/Desktop/BE&AI/wayflo-mobile`.
`Y:/wayflo-mobile` is an alias of this same checkout, used only to avoid the
Windows native-hook failure caused by the `&` in the original path.

## Git sequence

- Created the exact requested branch `feat/UI-Mobile`.
- Committed and pushed the existing redesign first: `cbc1df0`.
- The new Visitor/Staff implementation is a subsequent commit on that branch.

## Review mapping

Mockups guide hierarchy and appearance, not fake API content. Existing routes,
callbacks, permissions, pagination and validation remain connected.

| Review screens | Implementation |
| --- | --- |
| 01, 18, 30 — store catalog/search | Compact rows, actual photos or exact-brand/icon fallback; search, floor/category and Staff status filters; API pagination and stale-response guard retained. |
| 02, 31 — POI detail | Bounded gallery only when media exists, metadata and persistent map action. Accessible Visitor heart; Staff remains read-only. |
| 03 — indoor start picker | Shared scoped theme/background; existing floor filtering and manual-start semantics retained. |
| 04–07 — offers/events | Photo-led feed cards when media exists, calm detail surfaces and sheets; no invented redemption, booking or attendance actions. |
| 08 — saved | Compact rows and skeleton; account-backed save/remove retained. |
| 09 — recommendations | Scoped appearance on dedicated page; real source and attribution retained. |
| 10 — assistant | Explicit disconnected state; disabled composer until a sender exists; connected/retry behavior retained. |
| 11 — incident draft | Scoped appearance; real local draft/photo workflow and unavailable-service notice retained. |
| 12–17 — profile/preferences/settings | Static branded background, white 16px-radius surfaces, compact icon rows, 12px controls and consistent save buttons. Unsupported settings remain capability notices, not fake switches. |
| 19–20 — Staff activation/password | Shared form appearance; invitation validation, mandatory change and re-login retained. |
| 21–26 — overview/shifts/handover | Shared surfaces/status colors; pinned shift-detail and create-handover actions; original response/state guards retained. |
| 27–29 — operations/blocking | Owner-only actions retained; compact quick-block form with explicit scope, reason/duration and safe sticky submit. |
| 32–33 — Staff account/access gate | Shared identity/background; assignment boundary, retry/logout retained. No self-assignment or extra permissions. |

## Components and performance

- `RemainingUiTheme` is opt-in, preserving previously approved entry/map/guidance
  designs. It never paints artwork over a map/viewer canvas.
- `RemainingUiBackdrop` paints static pale-blue brand curves without blur,
  shaders, animated backgrounds or full-screen photos underneath lists.
- `FlowPoiRow`, `FlowFeedCard`, `FlowActionBar`, `FlowListSkeleton` provide compact
  lists, bounded media, safe bottom controls and lightweight loading states.
- Existing map/search label styles were centralized in `MapLabelStyle` without
  changing their values, keeping the approved appearance and typography audit.
- Fixed numeric-string parsing for existing POI rating/review-count API fields;
  the gallery round-trip test covers this case.

## Verification

- `flutter analyze --no-pub lib`: no issues.
- Full `flutter test --no-pub`: **705 passed, 3 skipped**, no failures.
- Layout checks include 320px with enlarged text and 393px at standard scale.
- Rendered Flutter profile, Staff overview and POI previews were inspected.
- Existing API, save/remove, password, handover and draft-report tests retained.
- No APK built or installed in this implementation request.

Fixtures/design images are illustrative. Production sources are unchanged;
this refresh does not seed fake shifts, assignments, offers or online chat.

## Develop integration

Merged `origin/develop` at `a7303c7`, prioritizing develop functionality.
The assistant is now connected using the new develop source, cards, chat history,
follow-up questions and prepared routes; its old disconnected placeholder is removed.
The only UI-specific difference in the resolved assistant page is `modern: true`.
Kept the lockfile from develop, without committing the local SDK's transient
transitive-package downgrades. Tests ran using the installed Flutter SDK's resolved
local package configuration: **730 passed, 3 skipped**; analyzer was clean.
