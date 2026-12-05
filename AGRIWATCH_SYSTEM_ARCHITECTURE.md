# AgriWatch system architecture

The Project A hosted pilot uses expiring subject enrollment, separate provider proofs for mobile and web, and explicitly scoped synthetic organization memberships. The existing web administrator guard remains the only route to management actions. The signed demo administrator candidate received no legacy grant. Any positive managed approval test requires the authorized operator's session. Project B remains outside AgriWatch.

Project A is the only hosted backend for AgriWatch. Project B is outside the project and must remain untouched. The Project A catalog confirms separate Firebase and native complaint owners, a Firebase-only SQL request owner, and separate native farm data. Local PostgreSQL validates the combined rollout. Project A schema approval, demo enrollment and signed-session checks precede feature activation. [Exact batch and deployment order](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

Updated 2026-12-04. Distinguish inspected source from hosted verification. This document does not authorize a production cutover.

## Revised role decision (2026-12-04)

### Approved local implementation stage

The owner approved this architecture and authorized implementation. Local code now includes `lib/features/authority/` (Home / Explore / Cases / Profile, registered greeting, live membership selection, restricted case projection, history, responses, transfer actions and notifications), the server identity-verification adapter in `functions/identity-compatibility.js`, and the shared web RPC adapter in `staging/firebase-web/src/supabase/authorityApi.js`. Trusted legacy officer/NGO profiles enter the new workspace but get no operations without active server membership. Administrator remains a backend/web permission; its mobile profile label is neutral Account.

The reviewed local SQL candidate and exact staged/rollback instructions are in [Authority rollout](supabase/proposals/AUTHORITY_ROLLOUT.md). The candidate was executed against isolated PostgreSQL, including cross-provider resolution, denial tests, protected web membership review, referral/response history and rollback. It has **not** been deployed. `ENABLE_AUTHORITY_MEMBERSHIPS` remains off in the device build; no existing identities/roles/owners were rewritten and no new Auth accounts were created. It enables canonical membership discovery, automatic compatible-category routing after submission and extended reporter tracking only after the backend is approved.

This phase uses an additive canonical application UUID with verified external bindings, not a replacement authentication system. The identity verification module is prepared server code, not an exposed production linking endpoint. Existing Firestore access requests must be reconciled with the SQL request cohort before activating the new approval RPC; no silent request migration or broad claim backfill is included. Production capability integration and institutional device acceptance remain gated by hosted inventory and approval.

The owner's revised direction supersedes the earlier PDMA-only product design. Mobile has three primary registered account types: **Farmer**, **General Public / Citizen**, and **Authority / Organization**. Guest is public read-only access, not a registered account type. System Administrator is a protected web capability, never a mobile registration choice or dashboard. Backend administrator permissions remain intact.

This is the recommended architecture and implementation contract, not a claim that organization workspaces or routing have shipped. Project A (`gtbfmrefgwodphjurvdq`) remains the confirmed primary Supabase backend. A fresh read-only management access check on 2026-12-04 returned HTTP 401. Hosted policies, equivalent organization tables and migration state remain unverified; no institutional SQL, permission grants or identity changes were applied.

### Inspected implementation and gaps

| Existing source | Finding | Consequence |
|---|---|---|
| `lib/features/auth/services/application_role.dart` | Trusted Firebase `agriwatch_role` accepts `pdma_officer`, `ngo`, `admin`; database role must remain `authenticated`. Untrusted stored roles collapse to farmer/citizen. | Preserve denial of self-elevation; do not add organization claims from editable profiles. |
| `lib/features/profile/screens/access_request_screen.dart` and `functions/access-request-approval.js` | Requests already carry organization, designation and location. Approval maps `officer` to PDMA and `ngo` to NGO, with compensating approval-run records. | Reuse request/review history; broadening the officer label alone would wrongly grant PDMA identity. |
| `supabase/migrations/20261006_access_request_approval_workflow.sql` | Existing `access_requests`, approval runs and trusted web-admin helper. | Extend the trusted approval workflow; do not create a parallel registration/approval system. |
| M08 migrations dated 20261007 through 20261009 | Shared complaints, CMP references, owner namespaces, native UUID PDMA district permissions, assignment and review/response RPCs. | Extend these records and audit evidence; Firebase approval alone is insufficient for UUID-based case operations. |
| `../agriwatch-web/src/supabase/complaintsApi.js` | Web reads shared complaints and report-access RPC, uses review RPCs; legacy public attachment URL helper exists. | Upgrade both client contracts together. Review actual storage policies before enabling evidence or NGO views. |
| Mobile shell, Home and Profile | Home/Explore/Reports/Profile are shared; farmer tools are guarded by farmer role; profile still labels legacy admin/PDMA/NGO roles. | Dedicated authority navigation/capability UI and removal of the mobile Administrator label remain rollout work. Do not treat current shared Home as a completed authority workspace. |

These are local source findings, including the sibling web checkout; they do not establish which web worktree is currently deployed. Earlier identity-link experiments remain experiments, not proof of compatible institutional sessions.

### Keep these concepts separate

| Concept | Trusted meaning and recommended representation |
|---|---|
| Identity | Verified issuer + subject; retain Firebase text UID and native Supabase UUID ownership. An approved binding may resolve both to the same person, never matching by email/name alone. |
| Primary account type | Farmer, citizen or authority for the mobile experience. Selecting Authority starts a request and grants no authority. Pending applicants see request status and public information. |
| Organization | A verified institution/office, with type, service categories, active status and parent organization where needed. PDMA, NDMA, DDMA, agriculture, irrigation, water and authorized NGO partners are organization records, not application roles. |
| Membership | A person's approved, active relationship with an organization, reviewer, approval date and revocation/expiry state. One person may have multiple memberships; actions explicitly select one and never silently combine powers. |
| Designation | Descriptive institutional title. A title such as Director does not itself confer permission. |
| Jurisdiction | Approved geographic coverage using stable geographic IDs and reviewed crosswalks. Incident location, home district and office location are distinct. Unknown or ambiguous locations require review. |
| Permission | Explicit capability within an active membership and approved scope. Default deny. Organization type may suggest a template but never automatically grants capabilities. |
| Assignment | An audited grant for a specific case and recipient membership/organization. It does not grant access to the reporter's unrelated profile, fields or reports. |

Institutional approval: authenticated request -> web verifier checks identity, organization and requested jurisdiction -> authorized web approver grants membership and explicit capabilities -> server confirms active access -> client refreshes capabilities. Requested organization, designation and district remain applicant statements until verified. Reject, suspend, expire and revoke must be supported. An applicant cannot approve themselves. Only platform administrators with the relevant web capability manage organizations/permissions; ordinary caseworkers cannot invite or elevate themselves.

### Recommended role-permission matrix

Every operational entry below requires a live server authorization check. These columns are capability bundles within the single Authority type, not additional account roles.

| Capability | Guest | Farmer | Citizen | Government caseworker | NGO caseworker | PDMA/DDMA coordinator | NDMA analyst | Protected web administrator |
|---|---|---|---|---|---|---|---|---|
| Public drought maps, published alerts, general guidance | Yes | Yes | Yes | Yes | Yes | Yes | Yes | Yes |
| Fields, crop advisory, irrigation workspace | No | Own | No | No | No | No | No | No by default |
| Submit and track personal complaints | No | Own | Own | No default operational submission | No default | No default | No default | No default |
| View private case details | No | Own | Own | Assigned; jurisdiction queue only with `case.triage` | Explicit assignment and minimum fields only | Scoped oversight grant | Explicit escalations only | Explicit oversight grant |
| Review, request information, respond | No | Reply to own information requests | Reply to own information requests | Assigned + capability | Assigned + capability | Scoped + capability | Escalated + capability | Explicit capability |
| Assign/reassign cases | No | No | No | No by default | No | `case.assign` within scope | No by default | `case.assign` |
| Refer/escalate | No | Request review only | Request review only | `case.refer` / `case.escalate` | Request coordinator referral; no default external transfer | Explicit scope + capabilities | Authorized higher-level coordination | Explicit capabilities |
| Resolve / close | No | Request reopening | Request reopening | Separate `case.resolve` / `case.close` grants | No default; assigned assistance response only | Explicit grants | No default | Explicit grants |
| Manage alerts | No | No | No | Only `alert.manage` | No default | Only `alert.manage` | Only `alert.manage` | Only `alert.manage` |
| Aggregated intelligence | Public only | Public only | Public only | Scoped | De-identified assigned-work summaries | Scoped provincial/district | Authorized aggregated national | Explicit analytics grant |
| Approve access, manage organizations/jurisdictions/permissions | No | No | No | No | No | No by default | No | Web only, separate grants |
| Platform administration and monitoring | No | No | No | No | No | No | No | Web only |

PDMA coordination does not mean blanket access to every personal record. National aggregate access does not imply raw record access. Technical support is a restricted staff capability for technical cases, not a fourth mobile account type. A backend administrator signing in on mobile receives no admin interface or implicit institutional membership. Account settings/sign-out and public access can remain available; operational administration belongs on web.

### Navigation and workspace contract

| Audience | Mobile navigation | Main content |
|---|---|---|
| Farmer | Home / Explore / Reports / Profile | Preserve accepted agricultural dashboard, fields, crop advisory, irrigation, environmental monitoring, report tracking and profile. |
| Citizen | Home / Explore / Reports / Profile | Public drought information, regional alerts, community reports, general advisory and profile; no farmer tools. |
| Authority applicant | Request status + public Explore + account settings | Pending/rejected information, no institutional data or actions. Preserve an existing personal account's rights while its request is pending. |
| Approved Authority | Home / Explore / Cases / Profile | Greeting from registered name; verified organization, designation and jurisdiction; assigned cases and permitted queue, regional monitoring, actual notifications, settings. |
| Guest | Public Home / Explore / sign-in entry | Public drought information and published alerts only; registration required for personal reporting. |

Authority Home uses the registered first name (or a neutral greeting plus profile completion if absent), never a role as the person's name. Show a membership switcher only when needed. Cases shows assigned work by default; requests for information, response, referral, escalation, alert controls and resolution appear only when authorized. No farmer field, irrigation or crop-management tools. Empty/unavailable states must distinguish no cases, permission denied and failed retrieval. Notifications appear only from real persisted events; no sample counts or claimed push delivery.

Web navigation: operational Overview / Cases / regional monitoring / permitted Alerts; management Access Requests / Organizations & Members / Jurisdictions / Permissions / Assignment Oversight / Analytics / Audit & Platform Monitoring. Each route and API independently enforces capabilities; browser sessionStorage and menu visibility are not security boundaries.

### Backend work and approval boundary

1. **Read-only inventory first:** inspect Project A catalog, RLS, grants, function definitions, identity issuers, storage policies and deployed versions. Use the existing local database for migration tests. Project B is excluded from all AgriWatch work.
2. **Reuse before adding:** map existing organization/member/jurisdiction structures if any. Otherwise propose minimal logical entities: organizations, memberships, membership capabilities/jurisdictions, versioned routing rules, case assignments, append-only case events/messages. Extend `access_requests` and approval runs. Do not create a separate complaints table or new authentication provider merely for this workflow.
3. **Identity compatibility:** design the server-side membership subject resolver for existing Firebase and native Supabase sessions. UUID-only PDMA permissions cannot authorize an arbitrary Firebase UID. Reuse verified bindings only after review; no owner-ID rewriting, silent linking, claim mass-update or forced re-registration. Keep backend `admin` permissions distinct from account type.
4. **Complaint contract:** additive category/location/routing and assignment fields, revision/idempotency key, reporter-visible responses, internal-note visibility, actor/time events. Existing `id`, `ref`, `user_id`, `firebase_uid`, historical category and action fields remain readable. Preserve current Reports query until both clients negotiate the extended contract.
5. **Authorization:** transactional RPCs validate active membership, capability, scope/assignment and transition under lock. Client-supplied actor/role/organization is not trusted. RLS denies cross-organization reads and self-grants. An NGO must not get full `select *` access to complaints: provide an authorized restricted projection/RPC and deny base-table reads for NGO-only users; RLS alone cannot hide sensitive columns. Apply equivalent checks to messages, attachments, notifications and aggregate endpoints.
6. **Revocation and audit:** check membership live on every operation rather than trusting stale role claims. Revocation removes case access and returns unattended work to an authorized queue. Record assignment/referral/revocation actor, reason and time, retaining history. Redact internal notes and unrelated personal information from reporter/NGO responses.
7. **Compatibility rollout:** approve an exact additive migration and adapter diff only after hosted inspection. Test in an owner-confirmed isolated environment. Upgrade web/mobile readers before enabling new statuses/categories; retain old RPC adapters until the supported client cutover. Migrate approved legacy PDMA grants only with explicit verified organization mapping; ambiguous entries remain pending review, never become broad Authority permissions.

No deployable institutional migration is supplied before the blocked hosted inventory is resolved. This avoids guessing existing schema or silently overriding policies. The concrete approval package must include SQL, target/environment, catalog preconditions, affected-row preview, backup and rollback plan, exact identity/grant changes and staging results. Review approval is required before hosted execution, as requested by the owner.

Rollback preserves all existing accounts, CMP references and events. Disable new routing/writes, retain new records and reconcile any post-cutover changes before reverting reads. Do not drop audit records, fabricate legacy actions or restore broad grants to make an old client work.

### FYP feasibility and scope-review register

| Prior approach | Revised recommendation | Benefit | Requirement impact |
|---|---|---|---|
| PDMA officer and NGO role-specific treatment | One Authority type, organization memberships and scoped capabilities | Extensible without separate apps/role proliferation | Adds membership/permission verification; preserves disaster reporting objective. |
| Administrator exposed as a mobile role label | Web-only administration; no mobile admin registration/dashboard | Clearer mobile experience and smaller privileged UI surface | Presentation change; backend admin retained. |
| All reports receive admin review then PDMA assignment | Verified category/location routing, authorized review fallback | Relevant departments can act directly | Revises the earlier agreed admin-first acceptance workflow; requires new routing/security acceptance. |
| Four drought-only submission categories in agreed auth/report scope | Versioned categories for crop damage, irrigation, drinking water, disaster impact, humanitarian and technical reports | Matches practical reporter needs | Controlled scope extension; retain old categories and CMP records, never relabel historical reports. |
| Fixed PDMA district assignment columns | General assignments plus auditable referral/escalation and messages | Traceable ownership and actual reporter responses | Additive contract; adapters needed for old clients. |
| Institutional access inferred from a role | Verified active membership + capability + jurisdiction/assignment | Prevents NGO overreach and self-grants | RLS/RPC work and negative tests required. |
| National operational access potentially treated like local access | Aggregated intelligence and explicitly escalated cases for NDMA | Avoids unnecessary national case handling and data exposure | Scope-specific analytics; no blanket national private-data entitlement. |

MVP: one authority workspace, a small capability vocabulary, manually verified organizations, deterministic routing rules and existing protected web approvals. Implement referral/information requests as audited case events/messages, not separate departmental applications. Defer external government dispatch integrations, custom workflow builders, arbitrary permission designers, automated organization verification and complex national BI. No official partnerships or service levels are assumed.

The proposal is consistent with NDMA's published distinction between national coordination and district operational responsibilities; it does not claim an official complaint-routing mandate or delivery agreement. Context source: [NDMA annual review descriptions](https://www.ndma.gov.pk/publication_by_category/2), consulted 2026-12-04. Specific recipients must be verified in AgriWatch before activation.

### Acceptance before enabling Authority operations

- Preserve owner-reported device PASS for Home, Reports, Profile, Explore, Navigation and Farmer tools; App Language remains awaiting device re-acceptance after the typography-only correction.
- Check farmer and citizen own records, account switching, restart and the same existing CMP reference on both compatible clients. Never create hosted test reports without the agreed test authorization.
- Reject signup-only authority, editable-profile authority, inactive membership, wrong organization/district, unassigned NGO, guessed case ID, forged actor, stale token after revocation and unsupported issuer.
- Test explicit cross-jurisdiction case grants without exposing other cases, restricted NGO fields/attachments, scoped PDMA oversight and aggregate-only NDMA access.
- Test no recipient, competing recipients, revoked recipient between route and assignment, duplicate retry, concurrent assignment, information request/reply, referral acceptance/failure, escalation, resolution/closure and reporter-visible versus internal events.
- Verify matching capability decisions on mobile/web and database APIs. Authority greeting uses the registered name; farmer tools and ungranted alert actions are absent; no mobile admin route exists.

## Actual applications

| Application | Source and evidence | Authentication/data |
|---|---|---|
| Flutter mobile / Flutter web target | This repository; package `com.example.agriwatch` | Firebase session; Firestore `user_profiles`; Firebase-token Supabase data client |
| Afaq web | `../agriwatch-web`, remote `https://github.com/Afaq-Munir12/AgriWatch.git` | Root checkout is `rollout/access-request-approval`; native Supabase UUID registration/report paths |
| Personal web integration | Worktrees `.firebase-latest-main`, `.firebase-personal-preview` in Afaq repository; also this repository's `staging/firebase-web` | Personal Firebase auth/profile paths alongside Supabase institutional auth; not a separately established third repository |
| Identity-link experiment | Afaq worktree `.identity-link-audit` | Server verifies both sessions, explicit bidirectional linking, isolated Firestore link store, read-only combined account/report view |
| Design reference | `../agriwatch-reference/AgriWatch Authentication Redesign` | React/Figma Make reference only; demo data is not a service |

The deployed URL is `https://agri-watch-rho.vercel.app/login`. Local branch presence does not establish which deployment is live. A separate independently developed third web application's repository has not been identified.

## Current flow

```mermaid
flowchart LR
  Mobile[Flutter mobile] --> Firebase[Firebase Auth]
  Personal[Personal web branch] --> Firebase
  Firebase --> Token[Firebase ID token]
  Mobile --> Firestore[Firestore user_profiles]
  Personal --> Firestore
  Token --> Bridge[Supabase third-party Firebase trust]
  Staff[Institutional web] --> Native[Supabase Auth UUID session]
  Native --> RLS[Project A RLS and RPCs]
  Bridge --> RLS
  RLS --> Reports[Existing complaints and CMP references]
  RLS -. pending deployment .-> Farm[Farmer workspace tables]
  Mobile --> Advisory[Existing authenticated advisory API]
  Mobile --> Environment[EnvironmentalRepository]
  Environment -. no adapter yet .-> Models[Future observations and validated models]
```

## Existing relational model and identity boundary

This diagram describes repository SQL contracts; hosted schema inspection is blocked by management HTTP 401. Report `user_id` and `firebase_uid` are different ownership namespaces. Neither display names nor email matching establishes a relationship.

```mermaid
erDiagram
  SUPABASE_AUTH_USERS ||--o{ COMPLAINTS : "user_id UUID"
  FIREBASE_IDENTITIES ||--o{ COMPLAINTS : "firebase_uid text"
  FIREBASE_IDENTITIES ||--o| MOBILE_FIREBASE_PROFILES : "firebase_uid text"
  MOBILE_FIREBASE_PROFILES ||--o| FARMER_WORKSPACES : owner_uid
  MOBILE_FIREBASE_PROFILES ||--o{ FARM_FIELDS : owner_uid
  FARM_FIELDS ||--o| IRRIGATION_ROUTINES : field_id
  FARM_FIELDS ||--o{ IRRIGATION_EVENTS : field_id
  SUPABASE_AUTH_USERS ||--o{ REGISTRATIONS : user_id
```

`FIREBASE_IDENTITIES` in this diagram is an external identity system, not a newly created SQL table. The three farm migrations are local-tested, not deployed by this stage. Existing reporting migrations implement trusted review/assignment/action helpers; retain them rather than creating another complaints system.

## Proposed canonical identity extension (not deployed)

Introduce one canonical application account per verified person, with unique `(issuer, subject)` external identities. Native Supabase UUIDs and Firebase text UIDs both resolve to it through trusted verification. Do not rewrite existing report owners; an additive verified mapping can authorize legacy rows. Mapping conflicts quarantine the migration row for review. Public clients cannot insert bindings, approve staff, or change authority.

Proposed organization membership/jurisdiction/assignment entities extend existing reporting permissions only after current schema review. Existing trusted roles remain authoritative until that extension passes RLS tests and a coordinated client rollout.

## Service boundaries

Manual fields/irrigation need no AI. EnvironmentalRepository remains unavailable until a real transport/schema/catalog is supplied. Keep observation, forecast and chat contracts separate. Never infer scientific values from advisory prose. The 126 mobile boundaries must remain stable until the V2 export and reviewed crosswalk are available.

Native Supabase email authentication is a planned migration, not enabled by this change. Firebase OTP, email, Google, recovery and existing linked sign-ins are preserved during transition. A Firebase JWT accepted by database APIs is not a native Supabase Auth session. See the [supported Firebase integration](https://supabase.com/docs/guides/auth/third-party/firebase-auth) and [native identity linking](https://supabase.com/docs/guides/auth/auth-identity-linking).
