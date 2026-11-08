# WayFlo mobile typography

`WayFloTypography` in `lib/app/theme/wayflo_dash_tokens.dart` is the source for UI text roles. Feature screens select a role directly; they must not set `fontSize` themselves.

| Content | Role | Base size / line | Weight |
| --- | --- | --- | --- |
| Main page title | `title1` | 28 / 34 | Bold |
| Section or list heading | `headline` | 17 / 22 | Semibold |
| Main text, form input | `body` | 16 / 22 | Regular |
| Action label | `button` | 16 / 22 | Semibold |
| Secondary detail | `subheadline` | 15 / 20 | Regular |
| Caption, date, small metadata | `caption` | 13 / 18 | Medium |
| Large display/metric | `largeTitle` | 34 / 41 | Bold |

`title2` and `title3` remain available for sheets, dialogs, and intermediate headings. They are not substitutes for the main page title. Color and intentional emphasis can use `copyWith`; size and line height belong in the shared role.

The Material text theme maps to these roles. Legacy `WfDashType`, `WfDashTypography`, `WfDashTextStyle`, and map style constructors remain compatible for external/test callers, but match the canonical scale. Feature code no longer uses these legacy names.

The font family is the platform system font (`WayFloTokens.fontFamily == null`), so iOS and Android render their respective system fonts. Logo artwork and avatar initials can scale with their graphic bounds in shared widgets; they are not body text. Navigation metrics choose `title1` or `largeTitle` according to available space.

Respect the device text scaler. Allow wrapping, vertical actions, scrolling, or content-based heights; do not shrink text or cap text scaling to make a layout fit.

`test/typography_contract_test.dart` checks the compatibility roles, the global theme, and the absence of feature-level size overrides. Widget layout tests cover compact screens and large text. Test-rendered images using the default test font do not verify native font appearance on a device.
