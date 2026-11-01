# Staff / Visitor API integration audit — 2026-10-21

Scope: local backend controller/service contracts versus mobile data sources and their production call sites. This is a static integration audit, not a claim that every endpoint has been exercised live. Owner/Manager/Admin-only CRUD is intentionally excluded. API wrappers without UI call sites are not considered fully integrated.

Update 2026-10-27: Visitor incident history/detail/cancel and INCIDENT_REPORT notification routing are now implemented. The table below is the earlier snapshot; see `MOBILE_API_ROADMAP_2026_10_27.md` for current gaps including assistant-building discovery in BE e0b0884. Other notification targets and FCM remain incomplete.

## Implemented change

- Auto-completed shift badge now reads `Hệ thống đóng`.
- Ordinary completion remains `Đã hoàn thành`.
- The backend's existing `[Tự kết thúc lúc ...]` marker is preserved for compatibility; no database/status changes.

## Existing BE APIs not fully used by mobile

| Audience | Contract | Mobile gap | Priority |
|---|---|---|---|
| Both | POST/GET/DELETE `/api/v1/accounts/me/devices` | NotificationSource has wrappers but no production caller for device registration/unregistration; no Firebase Messaging integration found. Push delivery to the phone is not wired. | High |
| Both | Notification payload `targetType`, `targetId`, `buildingId` | Inbox click only routes REVIEW. INCIDENT_REPORT, shift/handover, event/POI and other targets need explicit, role-safe routing according to actual server target values. | High |
| Both | GET/PUT `/api/v1/accounts/me/notification-preferences` | UI exposes EVENT/PROMOTION/ACCOUNT only, not MAP/INCIDENT/SHIFT/REVIEW. Existing stored preferences are retained but these types cannot be edited there. | Medium |
| Both | GET `/api/v1/accounts/me/notifications?page=&size=` | UI fetches first 20 only; no next-page UI. Read-one/read-all/unread-count are connected. | Medium |
| Staff | GET `/api/v1/shifts/{id}/handovers/incoming` and `/outgoing`, response `incidentReports` | StaffHandover DTO ignores incidentReports, including current assignment and movedAt; detail shows notes but not transferred incidents. | High |
| Staff | POST `/api/v1/shifts/{id}/start` | BE permits SCHEDULED or NO_SHOW before end time; mobile canStart only allows SCHEDULED. Late-start flow is missing. | High |
| Staff | POST `/api/v1/shifts/{id}/handovers` | Recipient UI filters canStart, excluding NO_SHOW and IN_PROGRESS even though backend requireCanStillRun permits them. Align with business intent before changing. | High |
| Staff | GET `/api/v1/buildings/{id}/shifts?staffId=&shiftName=&fromTime=&toTime=` | Mobile only sends staffId; type/date filtering happens after loading all shifts. | Medium |
| Visitor | GET `/api/v1/accounts/me/incident-reports`, GET `/{id}`, POST `/{id}/cancel` | Wrappers exist, but no production Visitor UI callers found for report history/detail/cancel. Creating a report is connected. | High |
| Visitor | POST `/api/v1/reviews/{id}/reports` | Wrapper exists; no review-report action caller found in UI. | Medium |
| Visitor | POST `/api/v1/buildings/{id}/views` | No mobile endpoint/call site found. Content opens (POI/promotion/event) are not being recorded through this analytics API. | Medium |
| Visitor | GET `/api/v1/assistant/me/visited-places` | Wrapper exists; no UI caller found. Optional feature, not required to make chat work. | Low |
| Visitor | POST `/api/v1/assistant/buildings/{id}/nearest` and `/costs` | Wrappers exist; no direct UI caller found. May intentionally be accessed through backend assistant tools; absence of direct calls is not by itself a chat bug. | Low |
| Visitor | GET `/api/v1/accounts/me/reviews?page=&size=` | My reviews screen loads first 50 only; no pagination continuation. | Medium |

## Existing APIs used; do not count as missing

- Staff: account/building, own shifts/detail/start/complete, handover create/read/respond, incident list/detail/accept/resolve, temporary block list/create/extend/cancel, map/POI reads, profile/avatar.
- Visitor: auth/recovery/onboarding preferences, building/POI discovery, search selection/recent search deletion, favorites, recommendations and click logging, map/routes/navigation logs, live promotions/events, POI reviews/write/edit/delete, aggregated building POI review feed, assistant chat/history, incident creation.
- Notifications inbox/preferences/read state already call the backend; they are not merely a placeholder screen.
- Public live event detail is called in assistant_cards.dart; do not count it as absent just because the main event list source only exposes live().

## BE contract limitations / decisions (not missing mobile endpoint calls)

- ShiftResponse does not expose entity startedAt/autoClosedAt. Add structured closure metadata to avoid deriving auto-close from notes.
- Shift list and live events currently return lists without a page contract. Server-side shift date filtering is already available; pagination requires a BE change.
- Updated 2026-10-24: first-login password change clears the old session and automatically authenticates with the new password, validates the Staff identity and cleared mandatory-change flag, saves fresh tokens and replaces the stack with Staff Home. Re-authentication failures retry session establishment only; the mandatory-change token is never reused.
- Building review UI intentionally uses aggregated POI reviews. Direct building review create/list/summary APIs are not used for that UX and should not automatically be treated as missing features.
- Manager-only assignment/rejection, shift planning and handover dispute resolution are outside Staff scope.

## Suggested order

1. Align late-start and handover-recipient eligibility with BE and add tests.
2. Show handover incidentReports; add Visitor incident history/detail/cancel.
3. Add role-aware notification targets, remaining preferences, inbox pagination, then FCM lifecycle.
4. Review reporting, content-view tracking and My Reviews pagination.
5. Structured shift metadata and BE pagination as separate backend work.

## Evidence entry points

- `lib/features/staff/data/staff_source.dart`
- `lib/features/staff/presentation/staff_shift_pages.dart`
- `lib/features/notifications/data/notification_source.dart`
- `lib/features/visitor/presentation/visitor_preview_settings_page.dart`
- `lib/features/incidents/data/incident_source.dart`
- `lib/features/reviews/data/review_source.dart`
- `lib/features/reviews/presentation/visitor_review_pages.dart`
- `lib/features/assistant/data/assistant_source.dart`
- BE: WorkShiftServiceImpl, BuildingShiftController, ShiftHandoverResponse, ShiftResponse, NotificationController, ContentViewController.
