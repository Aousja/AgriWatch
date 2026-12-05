# Authority identity and workflow rollout candidate

2026-12-05 update. [Hosted readiness and deployment order](HOSTED_AUTHORITY_HANDOFF.md) supersedes the earlier access and UI status below. Project A read access is verified. The reviewed candidate includes the web membership directory and dedicated, idempotent mobile submission RPC. The protected React routes are integrated locally, and both rollout flags remain gated.

Status: local implementation and isolated database tests only. Project A is `gtbfmrefgwodphjurvdq`. Project B is untouched. The owner's architecture approval authorizes local work, not hosted execution. Do not run `supabase db push` against this proposal.

## Exact local authentication action

In the owner's interactive PowerShell terminal:

```powershell
cd C:\agriwatch_mobile\agriwatch
npx --yes supabase login
npx --yes supabase projects list
```

CLI 3.5.0 was verified locally. Complete browser authentication with an account authorized for Project A. Enter verification codes only in the local terminal. Do not put tokens in chat, Git, command examples or application defines. If the terminal has an old `SUPABASE_ACCESS_TOKEN` environment override, remove that override in that terminal before logging in; it can otherwise take precedence over the CLI login. The earlier `.local/rollout-secrets.json` probe uses a separate saved credential and can still return 401 after a successful CLI login. Do not use that stale file as evidence that the new CLI login failed.

After login, read Project A's catalog using `../rollout/backend_inventory_read_only.sql`. Review function bodies as well as policy expressions, column grants and storage rules. The publishable app key cannot perform this inspection. No database password is needed merely to complete CLI account login.

## Supported compatibility contract

Keep Firebase phone/email/Google sessions and native Supabase sessions. Supabase validates the provider JWT using its supported third-party integration. `aw_account_id()` resolves a verified `(issuer, subject)` to an additive canonical UUID; it never casts a Firebase UID to UUID or mints a replacement session. The canonical UUID is an application identity, not a second Auth account.

`functions/identity-compatibility.js` is a server adapter, not an exposed/deployed endpoint. It calls Firebase `verifyIdToken(token, true)` or Project A Auth `getUser(token)` before binding. The binding SQL RPC is executable only by `service_role`; never expose that key to a client. Linking requires proof of both existing sessions. A conflict between two established canonical accounts stops for review; there is no automatic merge or email matching. Auth credentials, personal names, profile roles, existing complaint owner columns and farm owner columns are untouched. Existing personal Reports retrieval remains unchanged; this phase does not silently unify all legacy personal records across providers.

The single-proof institutional provisioning helper additionally requires the existing trusted web-admin check. It creates only an identity binding; it does not approve a membership. Bind the verified request owner, then use `aw_review_membership_v1` from the native authenticated protected web interface. That RPC rechecks the existing `is_agriwatch_admin` helper, request ownership/status, verified organization and self-approval prohibition, then writes membership and review history transactionally. It does not change existing Firebase claims. Organization/jurisdiction catalog provisioning remains a trusted management task, not public registration.

## Exact candidate and affected records

Candidate: `20261204_authority_workspace_v1.sql` in this directory. It is deliberately outside `migrations/` so ordinary migration tooling cannot deploy it accidentally.

It creates these additive tables: `aw_accounts`, `aw_identities`, `aw_identity_events`, `aw_organizations`, `aw_jurisdictions`, `aw_memberships`, `aw_routing_rules`, `aw_cases`, `aw_case_events`, `aw_notifications`, `aw_membership_reviews`. It creates the `aw_*` resolver/helper and versioned RPC functions defined in the file. All new tables have RLS enabled and no direct public/anon/authenticated grants. Private case payloads use a restricted projection; no contact/CNIC/farm/attachment columns are returned. Both providers invoke the same case APIs and permission checks.

Applying this SQL inserts **zero** identities, memberships, assignments or complaints, and rewrites **zero** legacy owners/roles/statuses. Approvals and routing happen only through later explicit requests. Existing `complaints` RLS remains unchanged: the exact hosted policy audit must demonstrate that an NGO cannot bypass the restricted RPC using a legacy broad table grant. The isolated fixture intentionally denies direct base-table reads; it cannot certify hosted policies.

Prerequisites to reconcile against the catalog:

- `public.complaints` UUID `id`, `ref`, nullable UUID `user_id`, text `firebase_uid`, `category`, `district`, `description`, `created_at`.
- `public.access_requests` `id`, `status`, and trusted `firebase_uid` or native `user_id`; approved/pending spelling and existing triggers must be verified. The default legacy Firestore approval store is **not** automatically migrated into this SQL table. Import only reviewed request records or adapt the trusted server workflow before enabling this approval RPC for that cohort.
- Existing native `public.is_agriwatch_admin(uuid)` must be inspected and tested. Its default/missing values cannot grant access.
- JWT issuer/audience values must match Project A and `agriwatch-pakistan`; confirm third-party integration and native tokens in staging. Do not relax checks to make a test pass.
- Reconcile `aw_jurisdictions` with reviewed existing geographic IDs. The draft stores exact province/district names alongside IDs; it does not invent new boundaries or automatically remap old locations.

## Ordered staged execution after inventory and approval

1. Export schema, policies, grants, function definitions, migration versions and a protected data backup. Retain current APK and web deployment. Record baseline counts/checksums for Auth identities, profiles, complaint IDs/CMP references and farm owners.
2. Confirm an isolated staging target; do not assume Project B is disposable. Run this exact candidate in a transaction there after reconciling the prerequisites. No production migration command is currently authorized.
3. Provision reviewed test organizations, jurisdictions, verified subject bindings and pending request records. Preserve source issuer/subject and reviewer provenance. Do not bulk-map `officer` to arbitrary government departments or activate legacy NGO grants by inference.
4. Use protected web approval for explicit memberships/capabilities. Verify rejected/pending/self-approval denial. Publish the staged web adapter `staging/firebase-web/src/supabase/authorityApi.js` only as part of an approved protected web integration; it is not automatically routed into the existing live dashboard.
5. Build a staging client with `ENABLE_AUTHORITY_MEMBERSHIPS=true`. The installed personal-client build keeps this false. With the flag, profile loading reads active server memberships, the reporter detail gains the organization tracking/routing/reply panel, and personal workflows retain their existing retrieval paths. Legacy trusted `pdma_officer`/`ngo` accounts enter the new workspace but still need active server membership for any case access.
6. Validate actual signed Firebase/native sessions, role revocation, cross-organization and cross-district denial, NGO projection isolation, legacy report/farm ownership and old-client compatibility. SQL tests use synthetic request claims, not hosted signature verification.
7. Present the reconciled SQL diff, exact target, affected binding/request rows, test evidence and rollback window for owner approval before any production deployment or identity provisioning.

## Routing and client scope in this implementation

`aw_route_case_v1` routes an existing owner-held CMP record using an explicit category and reviewed location. Exactly one active direct-assignment rule with an eligible member commits an assignment; zero or multiple matches leave Pending assignment. Scoped government `case.oversight` + `case.route` members see and can assign that review queue. NGO members only receive explicitly assigned/transferred cases. Escalation outside the district requires a government recipient with `case.escalation.receive`. A transfer request retains the old responsible member until acceptance. Revocation suppresses access and displays active unattended cases as pending assignment.

The extended reporter panel is opt-in: it categorizes an un-routed saved record and confirms its saved incident district/province, then displays server history and sends requested information. With the feature flag enabled, submission invokes `aw_route_new_report_v1` after durable insertion. That compatibility adapter uses the actual existing category and an unambiguous reviewed district; ambiguous water categories go to review. A failed routing attempt does not turn a saved complaint into a failed submission or prompt a duplicate insert. Current production submission categories and legacy status columns are unchanged. A broader incident-location/category form, immutable routing-rule version enforcement, configurable escalation chains and full web organization management UI remain activation follow-ups; do not claim them deployed or complete.

Authority navigation is Home / Explore / Cases / Profile, with registered name, organization/jurisdiction, actual accessible assigned count, recorded notifications, case details and capability/state-gated actions. No farmer tools or mobile admin dashboard. Alert/advanced analytics capabilities direct users to web rather than pretending that mobile publishing/analytics services exist. Initial new Authority copy is English; a full Urdu pass remains before institutional device acceptance.

## Rollback

Before activation: disable `ENABLE_AUTHORITY_MEMBERSHIPS`, keep the installed personal build and leave additive tables empty. No identity/auth rollback is needed because no Auth records changed.

After staged/approved activation: stop new routing/approval writes; export all new case events, bindings and membership reviews. Run the companion `authority_disable_v1.sql` to revoke the new public RPC entry points and the trusted binding entry point. Revert clients/adapter to the saved versions. Preserve all additive tables and audit history; do not delete Auth accounts, merge/unmerge profiles or rewrite complaint/farm owners. Existing personal APIs and old RLS remain intact. New memberships will be unavailable, not converted into broad legacy PDMA grants. Reconcile new events before any later reactivation; do not infer old statuses from new actions.

Sources: [Supabase Firebase integration](https://supabase.com/docs/guides/auth/third-party/firebase-auth), [supported third-party authentication](https://supabase.com/docs/guides/auth/third-party/overview), [CLI login](https://supabase.com/docs/reference/cli/v0/supabase-login). Consulted 2026-12-04.
