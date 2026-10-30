# Mobile API roadmap — 2026-10-27

Static review against backend `e0b0884`, controller/DTO contracts and mobile production call sites. Supplements the earlier staff-visitor audit, not a claim that every API was exercised live. Existing local edits are preserved; no BE/DB writes or seeds.

## Phase 1 implemented: Visitor incident lifecycle

- Profile → **Báo cáo của tôi** → paged history → own-report detail.
- GET `/api/v1/accounts/me/incident-reports?page=&size=`, GET `/{id}`, POST `/{id}/cancel`.
- Shows status, category, building/location, description/photos, creation/closure times and resolution note. Does not expose staff identities.
- Cancel requires confirmation and SUBMITTED. Server remains authoritative for concurrent acceptance; errors preserve data. Successful cancellation survives detail-refresh failure and updates history even with Android/system back.
- Refresh/retry, empty state, load-more and duplicate-ID protection. Invalid page shape is an error, not an empty history.
- INCIDENT_REPORT inbox targets open own detail for Visitor. Staff provides a separate callback, checks assigned building and opens scoped staff detail; it must not use Visitor /me report endpoints.
- Existing report creation remains unchanged. Other notification targets remain incomplete.

## Next: assistant building discovery from the BE update

- POST `/api/v1/assistant/buildings/search` and GET `/api/v1/assistant/places/geocode` are assistant tools. No direct mobile caller is not automatically a missing user feature.
- Chat documents `context.location {latitude, longitude, accuracyM?, at?}` (at most two minutes old), capability LOCATION and clarification action REQUEST_LOCATION.
- Mobile AssistantContext and request serialization do not yet support that location payload. Add explicit user-driven permission, fresh coordinates, denied/unavailable fallback, bounded resend, no location logging/persistence in chat history, and tests.
- Action parser currently recognizes START_ROUTE, OPEN_POI and OPEN_EVENT. Verify actual AI card/action schema before adding building cards; do not invent OPEN_BUILDING based only on a BE search DTO.
- Preserve normal-search fallback for unavailable AI/Goong. A backend pull does not upgrade the AI deployment.

## Staff remaining gaps

1. canStart only permits SCHEDULED; reconcile NO_SHOW late starts and end-time checks with current BE.
2. Handover recipients reuse canStart and omit other BE-permitted states. Separate recipient and start eligibility.
3. StaffHandover ignores incidentReports; show transferred incidents, assignment and movedAt and connect scoped detail.
4. Shift listing sends only staffId; expose supported date/type server filters.

## Visitor / shared remaining gaps

1. FCM device registration/unregistration and Messaging lifecycle are not wired; requires actual Firebase configuration.
2. Inbox only fetches first 20. Add continuation. Incident target is implemented now; shift/handover and other content targets still need role-safe routing.
3. Preference UI exposes EVENT/PROMOTION/ACCOUNT only; add supported MAP/INCIDENT/SHIFT/REVIEW without losing stored values.
4. Review reporting wrapper lacks UI; My Reviews only loads initial page.
5. Content-view analytics endpoint is not connected to all POI/event/promotion openings.
6. Assistant visited-place history is optional, not a chat prerequisite.

## Manual acceptance

1. Visitor submits a POI report, then opens Profile → Báo cáo của tôi and checks content/location/status.
2. Cancel SUBMITTED with confirmation; verify CANCELLED in detail and history, including system back.
3. Staff accepts/resolves a second report. Refresh Visitor detail; cancel is unavailable and resolution note appears when provided.
4. Tap incident notifications as both roles. Staff remains scoped to assigned building; Visitor uses own-report APIs only.
5. Test list/detail/cancel offline, retry and loading further pages.

Widget/API tests use fakes, not live authentication. No claim of real-device push delivery or APK installation in this phase.

Verification: 48 tests passed across visitor_incident_pages_test, visitor_incident_api_test, staff_incidents_test, poi_incident_report_test and profile_design_test (18 new tests, 30 regression tests). Targeted Dart analysis reports no issues; git diff --check passes. Flutter tooling used a W: alias to this mobile workspace to avoid the Windows ampersand-path native-hook issue.
