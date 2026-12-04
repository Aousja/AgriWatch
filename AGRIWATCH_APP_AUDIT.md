# AgriWatch application audit

Audit baseline: 425176f plus the pre-existing uncommitted React-to-Flutter migration. Do not interpret that migration as changes made by this review. Reference: ../agriwatch-reference/AgriWatch Authentication Redesign. Date: 2026-12-03.

## Architecture and evidence

Flutter feature folders contain screens, models, services and repositories. Firebase authenticates users; AuthGate resolves profiles and application roles. Firestore profile/access-request paths remain defaults; Supabase alternatives are build-time gated. ComplaintService uses SupabaseComplaintRepository. ChatApi uses the existing authenticated advisory endpoint. LocalStorageService holds language/login preferences, not farm records. AppShell retains tabs with IndexedStack and coalesces profile refreshes.

Reference App.tsx handles auth/onboarding; FarmerDashboard.tsx and dashboard-data.ts define dashboard panels; explore, reports, notifications and account directories define nested experiences. Reference sample forecasts, localStorage and simulated authentication are not production contracts. MIGRATION_PLAN.md contains the detailed reference inventory.

## Feature comparison and priorities

| Module | Current implementation / reference gap | Priority / dependency |
|---|---|---|
| Design system | Central colors, Manrope/Outfit/Urdu fonts, buttons/cards present; legacy email/access screens override palette | P1 client |
| Auth | Real Firebase OTP/Google/email and AuthGate retained; OTP presentation/state changed; password recovery reference has no existing service wrapper | P1 regression verification; recovery separate feature |
| Citizen | Shell incorrectly substitutes Explore for Home; advisory inaccessible | P0 client restoration |
| Farmer | Dashboard, reports/advisory/fields/irrigation links exist; monitoring unavailable honestly | P1 client and future data |
| Navigation | Home label inconsistent for citizen; reference Explore tab absent; Alerts must remain accessible | P0 client |
| Explore | Bundled province/district boundaries and search; overview/history/outlook/weather unavailable; no tehsil/settlement catalog supplied | P1 integration contract; no invented locations |
| Fields | Validated add/select, memory only; no edit/delete, location association or durable repository | P1 client CRUD; persistence approval |
| Irrigation | Manual routines/events/history, memory only; recommendations unavailable | P1 persistence approval; validated recommendation service later |
| Advisory | Existing Firebase-token ChatApi and attachments retained; role access regressed | P0 route restoration; live endpoint verification pending |
| Reports | Supabase list/submit/detail/status/timeline retained; attachment upload explicitly unsupported by active repository | P1 tests/design; uploads need backend approval |
| Alerts | Honest disconnected state; no actual notification provider despite configuration flag | P2 backend push/provider approval |
| Profile | Read/edit/setup and linked accounts implemented; settings Help/About dead ends | P1 client informational pages |
| Security | Existing claims, identity links and ownership rules must remain authoritative; no new client role grants | Preserve; live RLS verification separate |
| Localization | English/Urdu supported; legacy hardcoded strings and narrow rows need testing | P1 client |
| Performance | Large screens and bundled paths; no device profiling performed | P2 measure before architectural changes |

## Verification baseline and implementation order

Baseline analyze: no issues (214 seconds). Baseline tests: 47 passed, 1 skipped, 8 failed. Failures include stale Home layout/copy expectations and report workflow assertions; investigate individually, not blanket removal.

1. Restore citizen Home/advisory and retain Alerts; provide Explore access.
2. Harmonize legacy screens and responsive reusable controls; replace Help/About dead ends with truthful information.
3. Complete temporary field CRUD without implying persistence; preserve irrigation semantics.
4. Document provisional monitoring contracts and storage approval requirements.
5. Update behavior-based regression tests, run analysis/full suite and document evidence and limitations.

## Approval boundaries

No suitable existing farm-record repository was found in Flutter services, functions or supplied Supabase migrations. SharedPreferences for settings is not an account-synchronized field repository. Proposed owner-scoped fields/routines/events storage requires approval before schema, policies or endpoints are implemented. Notifications, attachment upload and monitoring APIs likewise require agreed contracts. Dataset counts provided by the project (160 districts, 577 tehsils, 145506 settlements) describe the separate pipeline, not verified contents or modeling coverage of the bundled map.

This is a source-level audit, not a claim of full visual parity or live end-to-end verification.

Verified asset inventory: pakistan-geography.json version 1 has 7 province/territory boundaries and 126 district boundaries, boundaryYear 2019, source geoBoundaries gbOpen PAK ADM1/ADM2. This differs from the separate 160-district pipeline and is a P1 integration blocker until a reviewed crosswalk/catalog update is supplied. Final current-source analyzer: clean; full unit/widget suite: 60 passed, 1 skipped.

## Current-source review — 2026-12-03

Earlier findings above are historical and some were stale. Current AppShell already has Home/Explore/Reports/Profile, citizen Home/advisory are present, and reports already use five stages including truthful photo unavailability. A gated FarmWorkspaceRepository and migration draft also exist; older claims that no repository exists are superseded. The old status reports cannot establish live deployment or permission to deploy.

Use AGRIWATCH_REFERENCE_PARITY.md for the current screen matrix and AGRIWATCH_IMPLEMENTATION_STATUS.md for current scope. Baseline in this review: 62 tests passed, one integration test skipped; analyzer reported three brace-style issues. Local browser automation has no connected sessions, the Windows helper native pipe is missing, and flutter devices reports Windows/Chrome/Edge but no Android device. Live credentials/private user data were not inspected or exposed.
