# Staff and initial Visitor setup — dashboard UI refresh

UI-only scope: Staff pages, initial Visitor setup, shared bottom navigation and quick block sheet. Shared POI/route panels already use the dashboard palette and 8 px geometry from the Visitor refresh. No backend contracts, permissions, controllers, session handling, shift transitions, handover validation or location requests were changed. No live API testing in this batch, per user request.

## Rules

- Geist typography, dashboard text/semantic colors, 16 px content gutters and card padding.
- 8 px cards, fields, buttons, chips, icon tiles and overlays; circles only for avatars, status dots and progress controls.
- Primary blue-gradient actions, light secondary actions, semantic destructive actions. Touch targets at least 44 px; navigation 64 px at normal scale and adapts for larger text.
- Real map canvas and cached route state remain intact. Artwork sits behind the page, never replaces the map.
- Options, errors, disabled controls and loading states remain connected to existing logic; no fake production data added.

## Background selection

| Screen | Asset under assets/backgrounds/entry |
| --- | --- |
| Staff overview / loading gate | atrium-light-landscape.png |
| Staff shift list / shift details | soft-waves-portrait.png |
| Staff handover list / incoming | ice-glass-landscape.png |
| Staff outgoing handover | atrium-corner-portrait.png |
| Staff create handover | glass-loop-landscape.png |
| Staff account | glass-loop-portrait.png |
| Staff incidents and blocks | app-soft-blue-portrait.png |
| Staff edge details | mall-navigation-portrait.png |
| Staff POI details | atrium-corner-portrait.png |
| Staff mandatory password change | ice-minimal-portrait.png |
| Staff activation | mall-heart-portrait.png |
| Visitor setup welcome | mall-crystal-portrait.png |
| Visitor group | ice-minimal-portrait.png |
| Visit purpose | atrium-corner-portrait.png |
| Preferences | bag-ice-portrait.png |
| Location permission | mall-navigation-portrait.png |
| Setup completed | glass-loop-portrait.png |

Setup artwork uses 70% opacity for legibility; compact code-native marks avoid layering a second rectangular illustration over the full-page background. Options keep backend IDs and the same selection/skip behavior. Bottom actions remain visible while content scrolls.

## Verification

- Existing Staff behavioral tests cover authorization, mandatory password change, shifts, handover and map navigation.
- New dash_staff_setup_test.dart checks six distinct setup backgrounds, gutters, button radius/touch size, Staff artwork per tab and compact/2x-text layouts with the bundled Geist font.
- Shared navigation, POI and route panels retain their prior Visitor tests.
- Preview flag: STAFF_SETUP_PREVIEWS=true. Images: build/staff-setup-preview/.
- A map-state regression exposed by the tab-switch test was fixed by keeping the backdrop subtree stable across tabs.
- Visual expectation updates only: setup backgrounds are now expected; shift status colors use dashboard semantic tokens.
