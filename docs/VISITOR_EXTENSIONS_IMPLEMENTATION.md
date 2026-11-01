# Visitor extensions — 2026-10-30

## Delivered

- Notifications: all/unread filter, five preference types (EVENT, PROMOTION, ACCOUNT, INCIDENT, REVIEW), phone settings link, live public promotion/event resolution by exact target/building ID, load more with retry while retaining earlier items. REVIEW and INCIDENT_REPORT routing preserved.
- Assistant: explicit consent sheet for REQUEST_LOCATION; bounded live location acquisition, denied/unavailable area-entry fallback, fresh per-turn location payload and LOCATION capability. Coordinates are not inserted into history or persisted. New turns do not reuse coordinates.
- Visitor Profile: password change entry and validated form, duplicate-submit guard, backend error retention; successful password mutation ends session and leads to login. Cleanup retry never resubmits the password mutation.
- Pagination: notifications (20), My Reviews (20), global offers (backend last-page metadata), stable ID deduplication, retry same page, inline loading/error states.
- Promotion impressions: actual POST /buildings/{id}/views once per detail route; no call on rebuild, demo or unlinked content; failures do not block viewing.
- Original Home and bottom navigation file SHA256 values unchanged from pre-batch snapshots.

## Verification

128 related tests passed, including new integration/widget tests for notification routing, pagination/retry, password submission/session termination, location consent/privacy and once-per-route tracking.

Release APK: build/app/outputs/flutter-apk/app-release.apk; Android arm64, API origin localhost:8080 via adb reverse. Installed successfully with adb install -r on Redmi Note 8 (16729b3d), app launch confirmed.

## External blockers

- Firebase SDK/configuration is absent; background/terminated-app FCM push registration and delivery are not enabled. Inbox works against BE independently. No mock push delivery is claimed.
- Backend localhost:8080 is not listening. Docker Desktop startup fails at docker-secrets-engine/engine.sock with Windows error 1920. Graceful stop/start and rename/unlink of this IPC socket did not resolve it. No database, volumes or Docker factory reset performed. Existing ADB reverse 8080 tunnel is configured; BE must be running for live API testing.
- Existing unrelated static analysis findings remain in onboarding_storage.dart and splash_page.dart.

Snapshots: build/visitor-extensions-before/. Test log: build/visitor-extensions-verified.log. Build log: build/visitor-extensions-release.log.
