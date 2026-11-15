# Visitor four-tab redesign

Implement the four approved MobileMockup images as Flutter widgets, not screen-size bitmap replacements.

- Trợ lý: welcoming map illustration, three aligned starter rows, persistent composer and existing conversation/history menu. Starter display labels map to the original prompts and unchanged assistant API; keep replies, retry, place/route cards and history behavior.
- Ưu đãi: quiet search, underlined All/Ongoing/Upcoming tabs, refresh in header, unframed illustrated empty state. Retain live sources, partial/error/retry states, filtering and existing offer-detail navigation. Do not invent offers or counts.
- Đã lưu: underlined building/POI tabs, unframed empty state, small account-sync hint rather than a large banner. Retain account favorites, unavailable notices, retry and detail/reload behavior.
- Tài khoản: unboxed identity header with separate edit action, compact grouped settings, plain red logout action. Existing profile/preferences loading, errors, editing, AI summary and honest informational settings routes remain intact. Other profile subpages keep their assigned backgrounds.
- Code-native CustomPainter folded-map/ticket artwork uses the same small blue illustration family. It is decorative and excluded from semantics.
- Pale background and shared spacing are scoped to these Visitor tabs. Staff navigation and indoor/outdoor maps are unchanged.
- Visitor navigation has a small blue selected-icon backdrop and no old top underline. Callbacks and labels remain unchanged; Staff opts out by default.
- Empty content fills tall phones but can grow and scroll in landscape and large text; no artificial delays or seeded account/offer data.
- Tests exercise 393×852, 320×640 with 2× text, and 740×360. Flutter render images under build/four-tabs-preview are synthetic fixture checks, not physical device screenshots.
