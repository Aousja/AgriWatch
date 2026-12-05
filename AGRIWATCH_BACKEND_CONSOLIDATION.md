# Backend consolidation decision and rollout plan

2026-12-05 update. Authenticated read-only inspection restored Project A catalog access. This supersedes earlier HTTP 401 findings. The three mobile farm migrations are absent by catalog evidence and depend on trusted Firebase mobile profiles. The ten existing native farmer-field rows retain UUID ownership. Project B lacks the identified shared baseline. No hosted objects or records changed. [Catalog findings and approval sequence](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

Updated 2026-12-04. Status: PARTIALLY IMPLEMENTED (investigation and design); hosted identity/profile migration NOT IMPLEMENTED.

The owner confirmed Project A as primary. The configured APK has since been updated in place. The current Authority implementation and staged identity plan are recorded in [Authority rollout](supabase/proposals/AUTHORITY_ROLLOUT.md). The failing APK findings below describe the earlier incident.

## Owner decision during this stage

The owner confirmed Project A as the primary shared backend. Project B is only a potential staging environment, subject to inspection proving no conflicting users/data/dependencies. Do not modify, migrate, reset or delete B. The owner will restore local management access; then inspect both projects read-only and present the concrete deployment plan before consequential hosted changes. This confirmation supersedes the provisional recommendation below, but does not authorize migrations or test-account/report creation.

## Evidence-based comparison

| Evidence | Project A: gtbfmrefgwodphjurvdq | Project B: bvogzrgltxuswbegwayt |
|---|---|---|
| Mobile local configuration | `.local/flutter-defines.json` points here | No active mobile configuration found |
| Installed failing APK | Neither URL compiled; missing client configuration | Neither URL compiled |
| Personal web configuration/builds | `.firebase-latest-main`, `.firebase-personal-preview`, `.identity-link-audit`, and mobile staging example point here | No active reference in inspected web configuration/builds |
| Existing mobile/report SQL | Firebase text UID and web UUID compatibility prepared for A | No inspected source establishing dependencies |
| Fresh management metadata probe | HTTP 401 | HTTP 401 |
| Hosted users, policies, migrations, buckets, functions | Not freshly inventoried; cannot certify from source | Unknown; must not label legacy or disposable |

Recommendation: retain A for the immediate mobile repair because it is the existing configured service. Provisionally prefer A for consolidation because the inspected applications already depend on it. This is NOT approval to migrate B, change identities, switch profile flags or apply SQL. Final target selection requires an authenticated inventory of both projects and owner confirmation of their responsibilities.

## Immediate Reports repair

The connected Redmi's Flutter log reports `list SELECT not sent`, `urlConfigured=false`, `publishableKeyConfigured=false`. Its pulled APK SHA-256 matches the local debug APK. The build contains neither known Supabase URL. This failure precedes token verification, RLS and response parsing; it is not evidence of an RLS defect. `scripts/build_configured.ps1` now requires HTTPS backend/client configuration and rejects secret/service-role credentials. Build using the existing local config, then verify the current authenticated user's report list on the device.

## Read-only prerequisites

1. Owner authenticates a Supabase dashboard/CLI locally or refreshes the saved management credential through a secure local mechanism. Never paste secrets into chat or Git.
2. Execute `supabase/rollout/backend_inventory_read_only.sql` separately on A and B. Export schema metadata, not private report bodies or raw credentials. Confirm auth providers, third-party Firebase trust, storage policies and Edge Functions through authenticated management/dashboard views.
3. Record project purpose/environment, schema versions, account/profile counts, ownership types and dependent deployments. Inspect existing CMP compatibility and migration history before applying any migration.
4. Confirm a staging target. Neither shared project is presumed disposable; a Vercel preview is not database isolation.

## Phased identity and profile consolidation

1. Preserve existing Firebase sessions and bridge for the immediate repair. Preserve native Supabase web sessions. Do not create new accounts for existing users merely to satisfy a client SDK.
2. Establish a trusted canonical account mapping using verified issuer+subject pairs. Reuse compatible existing link infrastructure after review: `.identity-link-audit/server/identityRuntime.js` verifies native web tokens with `auth.getUser`, Firebase tokens with `verifyIdToken(token, true)`, excludes anonymous/staff linking, requires recent mobile authentication, and verifies role eligibility. This experiment links identities; it does not mint a Supabase session, migrate profiles, or enable write access through the linked view.
3. Require proof of control of both accounts for linking. Do not merge on names, phone strings, email strings or client UIDs. Preserve existing institutional approval separately. Detect conflicting forward/reverse bindings and refuse ambiguous links.
4. Export Firestore profiles and Supabase profiles through authorized server tooling. Match Firebase profiles by verified UID/document identity, native profiles by UUID, and cross-provider accounts only through an approved verified binding. Compare name, contact verification provenance, district/region, role, timestamps, language and relationships. Never replace a nonempty registered name with role text or an empty source field.
5. Prepare additive, idempotent import batches with a migration ID and per-row source/version/checksum. Back up source exports securely. Quarantine identity/role/data conflicts; do not overwrite trusted roles from a client-controlled document. Verified phone/email provenance comes from authentication providers, not editable profile fields.
6. Copy profiles to compatible Supabase storage in staging while leaving Firestore intact. Validate counts and field checksums; compare authorized own-profile reads and report ownership from all clients. Explicitly assess farmer fields and web `farmer_fields` versus mobile `farm_fields`; names alone do not establish schema equivalence.
7. Introduce native Supabase email/Google journeys for the confirmed cohort with verified linking/reauthentication and recovery. Do not migrate password hashes through unsupported paths. Firebase phone users may continue issuing Firebase tokens during this stage. No unsupported Firebase-to-Supabase session minting endpoint is proposed.
8. Enable Supabase profile reads and farm flags only for a verified staging cohort. Avoid global mixed dual-writes; define the authoritative writer and version checks before profile-edit cutover. Confirm cross-client name consistency, restart, logout and account switching.
9. Production cutover requires explicit target approval, successful staging acceptance, backup verification and a scheduled rollback window.

## Rollback

Retain old binaries/configuration and all original Firestore records. Record migration-added rows and binding revisions. Before cutover, rollback consists of disabling the staged feature flags and retaining migrated copies for review; never delete existing users or reports. After authoritative writes move, export/reconcile post-cutover changes before reverting reads. A blind flag rollback after new writes risks stale profiles and is not acceptable. Never revoke institutional access or relabel legacy report owners as part of an unrelated rollback.

## Hosted farm activation

Use `farmer_workspace_preflight.sql`, then compare migration history and schema. Apply only missing reviewed SQL in order: profile prerequisite, 20261203, 20261204, 20261205. The third file is already present despite its date suffix. Current SQL intentionally requires Firebase issuer/audience and a trusted farmer profile; it is NOT native-Supabase-UUID ready. Canonical/native-owner support needs a separately reviewed additive policy/RPC change, not relaxing issuer checks.

Validate two farmers and a citizen with real signed tokens: create/read/edit/delete, nullable acreage, exact retry, conflicting revisions, account switching, process restart, denial of foreign rows/direct writes and schedule deletion preserving history. Hosted test accounts/reports and migrations require owner authorization under the master prompt.

## Exact owner decisions needed

- Identify each project's purpose and confirm the intended staging target after inventory.
- Restore local management authorization; no secret values in chat.
- Approve a specific migration batch only after its preflight and diff are available.
- Authorize disposable hosted accounts/reports and controlled status-transition tests in the confirmed environment.
- Identify any truly separate third web repository and intended deployed branch. Current evidence shows multiple worktrees of Afaq's repository, not three independent products.
