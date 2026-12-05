# Hosted Authority and farm readiness

## Controlled pilot evidence

Project A now has the approved synthetic demo cohort, with 36-hour scopes and no legacy admin grant. Synthetic personnel and organization labels make clear that no official affiliation or real-world authority is implied. The hosted tests used the actual Firebase password and native Supabase password provider sessions. They verified shared membership resolution and names, separate farm owners, positive workflows on the shared complaint RPCs, and denial and revocation on signed sessions. Windows keeps the local pilot credentials encrypted under the current user. The recovery archive remains private and its checksum still matches.

The local React web pilot displayed the hosted crop case under the same CMP reference and with the actual closure response after synthetic Agriculture sign-in. Web sign-out cleared case access and a signed-out visit to protected administration was redirected to sign-in. Production activation remains disabled. Pending release gates include native phone OTP, physical Android App Language and logout acceptance, positive protected-web administrator approval and revocation with an existing authorized operator, and case submission and tracking through the physical Flutter UI. The pilot's scoped revocation and applicant rejection were performed through a reviewed demo-only operation and verified through signed sessions. The stale-farm and competing-case requests timed out at the client although stored state stayed correct. Prompt conflict responses and confirmed alert delivery remain release gaps. Future AI features are outside this checkpoint.

## Approved deployment readiness result

**Deployed to Project A on 2026-12-05.** The reviewed apply and rollback SHA-256 values matched. The final preflight returned zero failures and the catalog and five inspected legacy function bodies had no pre-deployment drift. The approved transaction committed once. No rollback ran.

Native PostgreSQL 19.0 tools connected to Project A's PostgreSQL 17.11 over `verify-full` using the Supabase public CA. The private recovery archive created at 08:02 UTC contains the public, auth and storage database schemas, including required legacy table data. Archive size: 397,522 bytes. SHA-256: `88e60834490fe37c8309d0ab87d0468305f45418fab71788cee735158fbdeb08`. The archive table of contents and required data entries were checked and the complete archive decoded successfully. The backup and verification manifest are stored under the ignored local recovery directory with restricted Windows access. Storage object binaries are outside this database backup. No restore rehearsal was performed. A PostgreSQL 19 dump can capture version 17, but loading into an older major version requires compatibility testing before any recovery execution.

The read-only postflight found all 17 tables and 23 functions, enabled RLS on the new tables, no anonymous access to new tables or functions, no direct Authority-table grants for authenticated users, and no direct authenticated access to internal farm writes or the pilot helper. The anonymous web RPC returned HTTP 401. Pilot scopes, canonical bindings, Authority cases and mobile workspaces are all zero. Legacy data fingerprints and inspected catalog entries matched. No demo data was inserted and all relevant client flags remain disabled. The earlier recovery hold below is historical.

The next controlled step is separate approval for named demo identities and scoped enrollment. Verify signed sessions and unauthorized access before enabling the demo-client flags. Then run mobile-to-web complaint resolution and farm persistence checks with the authorized demo data.

Renewed approval recheck: the exact target, both artifact hashes, compatibility preflight and catalog comparison passed again. The recovery listing remained empty with PITR disabled. Execution remains pending a verified Project A recovery point. After recovery is confirmed, the approved order remains schema batch, read-only postflight, then a separately authorized demo cohort with limited feature activation.

The owner approved the hashed schema batch for Project A only. The CLI confirmed production project `gtbfmrefgwodphjurvdq`. The reviewed apply and rollback hashes matched. The fresh preflight returned no failures, and the catalog and saved legacy function comparison found no differences. Legacy baseline counts were 13 native Auth users, five complaints (three Firebase and two native), one mobile profile, one SQL access request and ten native farmer fields.

Execution is paused at the owner's recovery prerequisite. The [Project A backup listing](https://supabase.com/docs/reference/cli/supabase-backups-list) reported no physical backups and PITR disabled. The logical dump attempt failed before producing an artifact because Docker and Podman were unavailable. The tested application rollback disables newly added APIs and preserves data, and does not replace a restorable database backup. Once a suitable Project A backup or recovery point is available, repeat the target, hash and read-only drift checks before executing the approved batch. Pilot enrollment and demo data require separate approval after successful deployment verification.

Project A (gtbfmrefgwodphjurvdq) is AgriWatch's only hosted Supabase backend. Project B is excluded from AgriWatch and must remain untouched. Use the existing local PostgreSQL/PGlite infrastructure for isolated validation. This plan follows the read-only Project A inspection completed on 2026-12-05.

| Area | Project A evidence | Deployment consequence |
| --- | --- | --- |
| Auth | 13 native Auth users. Provider rows include email and Google. Public policies validate the Firebase issuer and audience. Three Firebase-owned and two native-owned complaints exist. | Keep both existing providers and verify fresh signed demo sessions in Project A after approval. Catalog checks do not exercise token validation. |
| Profiles and farms | One mobile Firebase profile with the legacy role constraint. Ten native farmer fields protected by UUID owner RLS. The mobile workspace tables and RPCs are absent. | Keep the native farm separate. Stage the existing mobile migrations with trusted Firebase farmer profiles. |
| Complaints | Existing UUID default and unique generated CMP reference. Separate native UUID and Firebase text ownership. Legacy status default Under Review. The live trigger accepts Crop Damage and Irrigation Shortage. | Use existing receipt defaults and accepted labels. Keep Authority statuses in the additive case tables. |
| Requests | UUID request key, nullable Firebase UID and no native user_id. One row in the SQL table. Firestore is a separate request path. | Resolve only verified Firebase SQL request owners. Establish the request store for the test cohort before approval. |
| Permissions | Admin helper uses the admins allowlist. Existing report SELECT permits the owner, authorized admin, or explicit native PDMA assignment with an active district grant. No active PDMA grants. | Verify direct table access against separate NGO, PDMA and admin personas. Never give the NGO persona a legacy case grant or admin privileges. |
| History | The standard supabase_migrations schema is absent. Public catalog contains M08 report/PDMA assignment functions and lacks additive Authority or mobile farm objects. | Reconcile catalog state and record the hashes of the exact files applied. |
| Web | The sibling agriwatch-web checkout has local edits and legacy admin/PDMA routes. The tracked staging/firebase-web app has the native Auth integration and separate Firebase sign-in preview. | Use the tested tracked app for staging. The deployed web revision was not independently established. |

## Exact schema batch for approval

The batch starts with an empty, expiring server-side pilot registry. No new users, organizations, memberships, cases, or farm records are seeded. Existing Auth rows, names, profiles, reports and owner columns are preserved. A native web administrator needs both the existing allowlist grant and pilot enrollment for the new management operations. Authority users need enrolled provider identities and active memberships. The farm path needs an enrolled Firebase subject with an existing trusted farmer profile.

| Order | SQL source |
| --- | --- |
| 1 | [Catalog guard](../rollout/project_a_preflight.sql) |
| 2 | [Empty pilot registry](../rollout/project_a_pilot_registry.sql) |
| 3 | [Farm base](../migrations/20261203_farmer_workspace.sql) |
| 4 | [Farm hardening](../migrations/20261204_farmer_workspace_hardening.sql) |
| 5 | [Farm retry support](../migrations/20261205_farmer_workspace_retry.sql) |
| 6 | [Farm pilot restriction](../rollout/project_a_farm_pilot.sql) |
| 7 | [Authority schema and protected RPCs](20261204_authority_workspace_v1.sql) |

The assembler removes the component transaction wrappers and emits one transaction with lock and statement timeouts. This keeps intermediate farm grants invisible to clients. It aborts if any component fails. Project A already has the mobile profile prerequisite and legacy complaint infrastructure. This batch therefore skips profile creation, M08 rewrites, legacy request approval changes and the native farm schema. It does not depend on a managed migration-history table.

Generate clean files locally using the following commands. They assemble files only.

```powershell
node scripts/project_a_rollout.cjs apply .local/project-a-pilot-apply-reviewed.sql
node scripts/project_a_rollout.cjs rollback .local/project-a-pilot-rollback-reviewed.sql
```

Reviewed SHA-256 values:

- Apply: `cebfb8992e151891f7f5264e8abcb57e763a128f7e0739715396079202947d3b`
- Rollback: `4797cc2e128b42d7fbbab8bf8eb4433d9b2a0d660f26edf441a1294fabe94f5a`

The Project A SELECT-only preflight returned zero failures. The local harness applied the exact assembled SQL, rejected a repeat application, preserved seeded legacy report/profile/native field data and the owner policy, and verified default denial, pilot expiry, and data retention after rollback.

1. Obtain approval for the schema batch on Project A. Confirm backup availability, rerun the preflight via read-only SQL, record legacy counts and recheck the artifact SHA-256.
2. Execute the approved apply artifact once through the authenticated CLI with explicit target `--remote=gtbfmrefgwodphjurvdq` and `--file .local/project-a-pilot-apply-reviewed.sql`. Keep all client flags off. Avoid a broad migration push that would replay legacy history.
3. Run [postflight](../rollout/project_a_verify.sql) read-only against the same reference. The pilot, binding, case and workspace counts must be zero. Confirm legacy ownership counts, RLS, grants, RPC signatures and the un-enrolled client denials. Pause on any unexpected drift before enrollment.
4. Obtain separate approval for the Project A demo cohort and limited writes. Use newly created, clearly labeled demo Farmer A and B, Citizen, Agriculture, Irrigation, PDMA reviewer and NGO identities, plus a specifically authorized existing web operator for administrative review. Do not give demo representatives legacy admin or PDMA grants. Record the exact provider subjects, action scopes, enrollment expiration, expected demo complaints and cleanup disposition privately. Use the existing isolated SQL request path for the named demo accounts, with tested reauthentication or an approved trusted adapter to verify both provider sessions before binding. Keep the live Firestore request endpoint intact.
5. Verify signed identity resolution, owner/district checks, raw complaint read denial for NGO, scoped case projections, pending and revoked-session denials, anonymous and un-enrolled denials. Only then build demo clients with Authority flags enabled. The farm demo build needs ENABLE_FARM_PERSISTENCE and USE_SUPABASE_PROFILES enabled with trusted demo mobile profiles. If submitting institutional requests through SQL, enable USE_SUPABASE_ACCESS_REQUESTS only for that demo build. Existing distributed builds keep their configuration.
6. Run the named demo workflows. On mobile, submit Crop Damage and Irrigation Shortage using the approved jurisdiction, compare the generated CMP reference in web case management, request information in web, reply in mobile, and verify investigation response, resolution and closure in mobile. Check the general-public and pending fallback paths, NGO explicit assignment and PDMA escalation. Replay the same submission ID and confirm a single record. Save distinct fields, irrigation schedules and history for two farmers. Restart and switch accounts to verify persistence and isolation.

If rollback is needed, stop demo writes, restore the previous client builds or their disabled flags, and execute the separately reviewed rollback artifact. It disables all pilot enrollments, revokes the new Authority and farm entry points and preserves every receipt, binding, membership, audit event, field and watering record. Existing owner reads and native farm access use their original policies. Project A's existing web-only administration and the future AI work stay outside this rollout.
