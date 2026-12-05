# Current backend decision - 2026-12-04

Owner confirmed Project A as primary for mobile/web. B is only potential staging; do not modify until read-only inspection establishes safety. Fresh saved-management credential requests return 401 for both. Owner will restore local CLI/dashboard access. See AGRIWATCH_BACKEND_CONSOLIDATION.md for reviewed sequence, identity/profile preservation and rollback; supabase/rollout/backend_inventory_read_only.sql is additive read-only tooling, not a migration.

Immediate Reports failure was missing compiled Supabase URL/key, not a demonstrated RLS/schema defect. Correct it through configured builds; retain existing Firebase bridge, ownership filters and CMP contract. No hosted migrations, profile/auth cutover, credentials, test account creation, report submission/status writes or role grants were changed in this stage. A real authenticated report read on the updated phone is required before claiming repair verified.

Existing Firebase-token farm SQL is not automatically native-Supabase UUID compatible. Canonical identity support needs an additive verified mapping and reviewed policies, not weakening issuer/role checks. Future categories, institutional state machine, private photos, notifications and canonical identity entities are proposals in AGRIWATCH_REPORTING_WORKFLOW.md and AGRIWATCH_SYSTEM_ARCHITECTURE.md, not operational government integrations.

---

# Backend requirements and approved farm storage

## Current authorized continuation — 2026-12-04

This section supersedes historical authorization restrictions below for **fields and irrigation only**. User approval includes additive schema, RLS, farmer ownership, CRUD, schedules and history. Existing authentication, reports, profiles and advisory contracts remain authoritative.

Migration sequence: `20261203_farmer_workspace.sql`, `20261204_farmer_workspace_hardening.sql`, then `20261205_farmer_workspace_retry.sql`. The final migration adds a per-owner last-request receipt, keeps the internal write function inaccessible to clients, rejects Firebase anonymous sessions even with a stale farmer profile, and constrains calendar dates to finite dates. Exact retries of the last committed request return its revision without a second write; different stale snapshots still fail. All statements run transactionally. No reset, truncation or live user-data deletion is part of rollout.

Authentication is the existing Supabase third-party Firebase bridge: Firebase issues the token, hosted Supabase verifies it, SQL checks issuer/audience/reserved authenticated role and derives the **text** owner from `sub`. Farmer permission comes from the existing stored `mobile_firebase_profiles.role`; institutional claims do not become farmer authority. No Supabase Auth signup, UUID conversion, service-role key in Flutter, or client-supplied owner is added. Profile role updates remain denied to clients. Farmer/citizen selection at initial profile creation is existing application behavior, not institutional privilege.

RLS allows only the owner to read. Direct writes are revoked; the save RPC checks ownership, locks the workspace revision and applies the whole accepted snapshot atomically. Composite field foreign keys prohibit cross-owner relationships. Removing a field cascades its routines/events. Removing a schedule in Flutter preserves planned events and history. Removing a trusted Supabase profile cascades all farm records and the retry receipt. Firebase Auth deletion alone does not trigger this separate database cascade; account deletion still requires trusted cross-service orchestration. Ordinary clients cannot delete profiles or transfer ownership.

Flutter now preserves the exact unconfirmed request for retry before queued newer edits, guards callbacks from previous account epochs, uses 128-bit secure random record IDs instead of widget debug keys, and confirms reload before discarding unsaved deletions (including an empty workspace). Completed history can be entered in the past, edited without changing status, and deleted with confirmation. Schedule edits preserve history; future events cannot be marked completed without correcting the date.

**Deployment remains conditional:** the read-only management probe again returned HTTP 401. No hosted migration was applied in this continuation. Saved build configuration uses Firestore profiles (`USE_SUPABASE_PROFILES=false`); do not flip that switch or copy identities without verified profile readiness. The requested staging project/renewed management sign-in is outstanding. Test the migrations in the approved staging project, verify existing profile ownership/roles and signed Firebase tokens, then enable `ENABLE_FARM_PERSISTENCE=true` with the already-supported Supabase profile path. Local database restart tests establish durable SQL behavior, not deployed mobile persistence.

`supabase/rollout/farmer_workspace_preflight.sql` is a read-only readiness query for the selected staging project. Check migration history before applying the sequence: do not re-run already-applied table creation, and do not drop tables to resolve conflicts. Verify farmer/citizen/disposable-account tokens through the hosted bridge after applying. Restart the configured client and re-read its own records; verify a second account cannot read or mutate those records. Check the existing trusted profiles before enabling the build flags. A missing Firestore-to-Supabase profile readiness path remains a rollout dependency, not permission to introduce parallel authentication or silently change every user's profile backend.

### Concrete changes outside farm scope requiring separate approval

| Feature | Existing service and exact missing work |
|---|---|
| Report photos | Active `ComplaintService` selects `SupabaseComplaintRepository`, which rejects `evidencePath`. Legacy Firestore upload code is not an active Supabase attachment contract. Need an owner-scoped attachment table/object bucket, report foreign key, upload limits/MIME checks, signed access, staged-upload cleanup, deletion/retention rules and repository submission support. Preserve categories/CMP references/status lifecycle. |
| Notifications/preferences | No inbox/read-state/preference repository is connected. Need authenticated inbox/events, per-user read state, channel preferences, push subscription ownership and trusted delivery. Local toggle storage alone cannot promise delivery. |
| Account deletion | Need reauthentication, trusted idempotent orchestration across Firebase Auth, Firestore and Supabase, treatment of reports/attachments, retry/recovery and retention policy. Farm cascade is prepared; no self-service deletion success is claimed. |
| Phone change | Need existing Firebase provider reauthentication/link collision resolution and propagation to profile/contact data. Display profile editing must not change login identity. |
| Support/privacy/updates | Need approved support destination, product policy text and release metadata/update source. Do not invent contacts or policy obligations. |

These are normal backend features, not AI dependencies. No separate infrastructure in this table was deployed under farm approval. Report submission/retrieval, profile editing, password recovery, linking and logout retain their existing real service paths.

## Existing services preserved

Firebase authentication, Firestore profile defaults, optional Supabase profiles/access requests, Supabase drought reports, Firebase-token advisory ChatApi and identity linking remain in place. No report/photo/notification service is replaced by a demo. Existing reports support category, crop, description and profile district; do not silently add title, GPS, incident date or photo columns.

## Approved new persistence

User explicitly approved owner-scoped Supabase fields/routines/events and ownership/account-deletion rules during this task. Implementation: supabase/migrations/20261203_farmer_workspace.sql and lib/features/fields/repositories/farm_workspace_repository.dart.

Tables: farmer_workspaces(owner_uid, revision), farm_fields(owner_uid,id,name,crop,area_acres), irrigation_routines(owner_uid,field_id,last_date,interval_days,method,preferred_time), irrigation_events(owner_uid,id,field_id,event_date,event_time,method,status). Composite foreign keys prevent cross-owner field associations. Deleting an existing mobile_firebase_profiles row cascades to all farm data; deleting Firebase Auth alone does NOT delete a separate Supabase profile. Account deletion orchestration still needs a trusted existing/deployed workflow.

RLS restricts reads to JWT subject plus existing stored farmer role. Direct client writes are revoked. Atomic save RPC derives owner from JWT, checks farmer profile, locks revision, rejects stale revisions and validates relational constraints. The whole snapshot is saved only when the user presses Save to account. Read RPC uses invoker security. No service-role key in Flutter.

Deployment gate: ENABLE_FARM_PERSISTENCE=true requires configured Supabase AND USE_SUPABASE_PROFILES=true. Default builds continue explicitly temporary behavior. Existing Firestore-only profiles are NOT automatically copied or migrated. A reviewed profile migration/backfill is required before enabling for those users; do not enable the profile flag blindly.

Not deployed or database-tested in this session: no psql/docker executable was found. Before enabling, run migration in staging and verify anonymous/citizen/foreign-owner rejection, profile-role revocation, owner reassignment rejection, cascade deletion, invalid dates/areas/status, atomic rollback and concurrent saves. Deploy only after those checks. Runtime errors preserve local entries and never report success.

## Other requirements, not approved by the farm-storage decision

- Photo evidence upload/storage rules and limits; report title/incident date/manual locality/GPS fields and validation.
- Notification inbox, read state, preference persistence, private-report routing, push provider and subscription lifecycle.
- Monitoring APIs, coverage and canonical geography crosswalk; model hosting/versioning and environmental observation adapters.
- Institutional operations beyond current access requests and trusted claims.
- Trusted cross-service account deletion orchestration, if not already deployed.

These require separate contracts and approval; UI must remain honest when absent. No nonexistent endpoint is contacted for monitoring.

## Current review addendum — 2026-12-03

The current request authorizes client work, not schema/security/deployment changes. The farm migration and repository described above were already present at this review's start. The earlier approval statement is historical context, not a new authorization or proof of deployment. No migration, security policy or backend function was changed or deployed in this review.

Client wiring added: Firebase password-reset email through the existing Firebase SDK; no new authentication system or backend resource. Provider configuration and real delivery remain unverified. Client report and advisory contracts remain unchanged.

Still requiring explicit approval and a concrete staging test plan: deploying/enabling the existing farm migration; profile migration/backfill; extending report categories/metadata/GPS/photos; notification inbox/read-state/preferences/push infrastructure; institutional briefing workflows; account-deletion orchestration; environmental and AI APIs. See the parity matrix for exact affected screens. Continue using truthful unavailable states until these capabilities are approved and verified.

## Approved persistence continuation — current status

This section supersedes the earlier approval restriction: the user explicitly approved field/routine/event/history infrastructure. Report, notification, institutional and unrelated auth infrastructure remain outside that approval.

Implemented additive migration `supabase/migrations/20261204_farmer_workspace_hardening.sql`, following the existing `20261203_farmer_workspace.sql`. It tightens issuer/audience/subject/stored-farmer checks (and excludes trusted institutional roles), rejects unauthorized reads instead of returning empty data, retains stable rows with upserts, validates field relationships and times, adds history indexes and workspace update time, and permits unknown acreage as NULL. Direct client writes remain revoked; all mutation uses the owner-derived, revision-checked atomic RPC. Explicit field removal cascades owned routines/events. Deleting the trusted mobile profile cascades farm data; deleting Firebase Auth alone still requires cross-service deletion orchestration.

Local PostgreSQL WASM verification: `node test/backend/farm_persistence.cjs` applies both migrations after the existing profile migration to an isolated database. It verifies ownership/RLS, citizen/anonymous/wrong-issuer/institutional rejection, revoked farmer access, stale revision rejection, invalid-write rollback, related-history updates and profile deletion cascade. It closes/reopens disk-backed database files and reads the saved records again. This does not test Firebase JWT signature verification or hosted Supabase deployment.

Deployment **not applied**: the existing management access token returned HTTP 401 during a read-only metadata request. The supplied publishable key is a client key, not management authorization. No migration was submitted to production, and no user records were read or changed. Refresh the local management credential and identify a staging project, validate against its current schema, then apply migrations in order and run signed-token tests with two disposable farmers and a citizen before production rollout.

The saved build configuration currently has USE_SUPABASE_PROFILES=false. Do not silently switch Firestore profiles or copy user data. Enabling requires verified existing mobile profile records and the existing Firebase third-party-auth configuration, plus USE_SUPABASE_PROFILES=true and ENABLE_FARM_PERSISTENCE=true. These flags are deployment gates, not evidence of deployment. Flutter now refuses new temporary farm editing when storage is unconfigured; configured builds automatically load and save accepted edits, report failures, retain unsaved entries and expose explicit retry/reload. No service-role key was added to Flutter.

Trust reference: https://supabase.com/docs/guides/auth/third-party/firebase-auth . Ownership uses Firebase text subjects, not auth.uid() UUIDs. The existing stored profile role is the same farmer/citizen authority used by the application; users cannot update that role through the profile update grant.
