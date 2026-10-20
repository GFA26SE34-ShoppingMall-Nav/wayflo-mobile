# Approved incident form redesign

- One continuous white form, quiet pale-blue brand backdrop, compact POI context and localized known floor names.
- Four mutually exclusive, accessible radio-style rows instead of scattered chips in nested cards.
- Required description retains 1000-character limit and validation; counter is inside the field frame.
- One photo action opens a scrollable camera/library sheet; limits remain 3 photos, 5 MB each. Previews, removal, cancellation and errors remain supported.
- Fixed bottom action; clear service-unavailable notice, disabled production submit button, no invented endpoint or fake success.
- On short screens, large text or visible keyboard, the notice/footer explanation move into the scrollable content so the fixed action cannot dominate the viewport.
- Draft discard protection and injected sender retry/success tests remain intact. No persistence claim: content lasts only while the route stays open.

Reference: MobileMockup form concept generated 2026-10-19, `exec-e38c3e29-b913-41db-8f82-cdbe74e572ad.png`.
