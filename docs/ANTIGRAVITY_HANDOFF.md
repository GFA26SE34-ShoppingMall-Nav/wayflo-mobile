# Wayflo UI handoff — Antigravity

## Coordination update — 2026-10-27

Human-authorized technical handoffs now use `docs/coordination/TO_ANTIGRAVITY.md` (Codex writes) and `docs/coordination/TO_CODEX.md` (Antigravity writes). Read the active matching round before acting. The Phase 1 read-only instructions below remain historical context; the round explicitly bounds current permission. This does not establish automatic messaging/wakeups or grant permission to broaden scope. WF-UI-001 permits only Antigravity's response document; no further code edits.

## Current assignment: PHASE 1, READ ONLY

Survey this Flutter repository. Do not edit, create, move, format or delete any file yet. Do not run pub upgrade, auto-fixes, generators, git restore/reset/clean, commits, pushes, or backend/database mutation commands. Return your findings in the Antigravity conversation for human/Codex review. Do not proceed automatically to the next phase.

Do not read or transmit secrets, .env files, credentials, device tokens, private signing files or production user data. Source models, public configuration examples and API contract documentation are sufficient.

## Important baseline

- This working tree contains intentional, uncommitted work. Record git status --short and inspect relevant diffs before assessing existing UI. Do not treat untracked files as disposable.
- No direct Codex–Antigravity messaging connection is established. This document and explicitly reviewed Git diffs are the handoff mechanism, not a background agent bridge.
- API/logic implementation is not complete. Read docs/MOBILE_API_ROADMAP_2026_10_27.md and docs/staff-visitor-api-audit.md; distinguish current updates from older audit entries.
- Recently added: Visitor incident history/detail/cancel via Profile → Báo cáo của tôi; incident notifications use role-specific routing. Tests cover these flows. Preserve them.
- Existing work includes mandatory Staff password change/session restoration, native map rendering protection, QuickBlockPage, and restored onboarding artwork. Do not revert these as styling cleanup.
- lib/app/router/temp.dart is a placeholder, not the actual routing hub. Survey Navigator.push/pop and real entry points.
- Shared UI already exists under lib/app/theme and lib/core/widgets. Assess reuse before proposing a parallel design system.

## Phase 1 deliverables

1. Screen inventory by role (Visitor/Staff), with source path, entry point and navigation destinations.
2. Navigation contracts: identifiers, arguments, pop results, role/building scope checks, pending operations and back behavior.
3. Reusable UI inventory: theme/tokens, buttons, fields, cards, headers, sheets, dialogs, loading/empty/error/success components.
4. Inconsistencies with concrete file references: backgrounds across status/header, typography, spacing, radius, contrast, touch targets, accessibility text scaling and keyboard dismissal.
5. Separate presentation-only code from API calls, DTOs/models, repositories, controllers/state, permissions and business rules. A presentation file may contain business logic; directory name alone does not grant permission to change it.
6. Proposed phased redesign, 2–4 screens per batch, including risks and required regression tests. List missing API features separately; do not simulate them with mock data.

## Later phases — require explicit approval per phase/batch

### Phase 2: design system

Propose brand colors, typography, spacing, radii, buttons/inputs/cards/dialogs/sheets, headers/navigation and state components. Prefer consolidating existing tokens and shared widgets. Do not add dark mode unless explicitly approved. Codex reviews the diff before screen redesign.

### Phase 3: small screen batches

Suggested order: (1) splash/onboarding/auth; (2) home/main navigation; (3) maps/search/directions; (4) route setup/guidance/completion; (5) Visitor and Staff operational screens; (6) profile/inbox/settings; (7) remaining dialogs/sheets/states. Every batch requires a named screen list and approval. Do not start a whole-app rewrite.

### Phase 4: preserve behavior and verify

- Never change endpoint URLs, request/response contracts, models, token storage, permission checks, route arguments or pop results without separate explicit approval.
- No replacement of real data with mock data. Preserve retry/pagination, cancellation confirmation, loading and error handling.
- Preserve map gesture handling, camera/rotation behavior, rendering lifecycle, anti-aliasing configuration and location-permission semantics; no performance claims without measurements.
- Preserve backgrounds extending through headers/status areas, safe insets, visible Back buttons and keyboard-dismiss behavior.
- Format only edited Dart files. Run targeted tests and flutter analyze; report pre-existing failures separately. Do not reformat unrelated files.
- Return changed-file list, before/after screenshots when available, verification commands/results and any affected logic. Avoid stating tests passed unless actually run.

### Phase 5: Codex review

Human returns the changed-file list and completion report to Codex. Codex inspects git diff against the recorded baseline, checks API/navigation and regression tests, then profiles representative map/search/Staff flows on the Redmi Note 8 when connected. Release APK build and installation occur only when requested; device performance cannot be established by widget tests alone.

## Coordination

- While Antigravity is surveying, Codex may continue scoped API work, but record baseline changes before any redesign edits.
- During each UI editing batch, use one writer for overlapping files; do not let both tools edit shared theme, main, profile, staff home or notification files simultaneously.
- No automatic commit, push, cherry-pick or worktree creation. Establish a safe checkpoint with the user before the first editing batch. Separate worktrees do not automatically include these uncommitted changes.
