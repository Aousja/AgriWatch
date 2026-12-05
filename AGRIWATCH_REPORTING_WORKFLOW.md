# Reporting workflow and institutional extension

Controlled signed pilot evidence covers the same hosted CMP record across Firebase and native Supabase sessions, including crop-damage closure and recorded replies, irrigation routing, PDMA/NDMA transfer, fallback and explicit NGO assignment. Concurrent review yielded one committed transition. The competing request timed out, so a prompt conflict response remains to be verified. The records are synthetic and the test does not imply participation by any real organization.

2026-12-05 update. With the mobile Authority flag enabled, the new submission form accepts crop damage, irrigation and other supported incident categories with a reviewed district/province. The versioned RPC commits the shared complaint, database-generated CMP receipt, routing and retry record together. The protected React case desk reads the same CMP reference and records authorized actions against the same revision. NGOs require an explicit assignment or transfer. The production client flag remains off. [Hosted compatibility findings](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

Updated 2026-12-04. Existing report implementation is retained. The broader institutional workflow below is a design proposal, not an operational government integration.

## Revised routing contract (2026-12-04)

Implementation update: the local candidate `supabase/proposals/20261204_authority_workspace_v1.sql` implements owner-authorized category/location routing, one verified direct recipient or pending fallback, scoped government review queues, explicit NGO assignments, capability/transition checks, revision control, recorded responses, information requests/replies, transfer request/accept/decline and transactional notifications. `aw_route_new_report_v1` adapts actual legacy submission categories; the opt-in client calls it only after the shared complaint insert succeeds. Routing failure leaves the saved CMP receipt intact. Existing production submission/category and Reports retrieval contracts remain unchanged.

The Authority mobile UI consumes the shared restricted RPC projection; reporter detail has a feature-gated organization tracking/reply panel. The staged web adapter uses the same RPC names. See [exact rollout and rollback](supabase/proposals/AUTHORITY_ROLLOUT.md) for implemented boundaries, tests and remaining hosted checks. No official government delivery, external integration or hosted workflow completion is claimed.

Read with [the role, permission and navigation decision](AGRIWATCH_SYSTEM_ARCHITECTURE.md#revised-role-decision-2026-12-04). This revision supersedes the PDMA-only/admin-first recommendation; current deployed behavior must not be described as already migrated. Project A management inspection currently returns HTTP 401. Preserve the working complaint retrieval, ownership namespaces and real CMP references.

### Submission and routing

The reporter chooses a category, the incident province/district (not automatically their home district), and a description. Preserve a draft if validation/network submission fails. Optional coordinates must not become a mandatory GPS permission. Use the existing geographic catalog and reviewed identifiers; do not invent a new district list or silently map ambiguous historical names.

| New category/function | Proposed recipient | Fallback |
|---|---|---|
| Crop damage | Verified Agriculture Department office serving the incident district | Authorized regional review queue |
| Irrigation/canal shortage | Verified Irrigation Department office with relevant coverage | Authorized regional review queue |
| Drinking water shortage | Verified local water authority serving the location | Authorized regional review queue; never assume a single national water provider |
| Regional drought/disaster impact | Verified DDMA/district disaster office or PDMA according to configured jurisdiction | Authorized provincial review queue |
| Humanitarian assistance | Verified relief coordinator; authorized NGO partner only with explicit case grant | Authorized relief review queue; do not broadcast to NGOs |
| Incorrect prediction/alert or app defect | AgriWatch technical/data support | Authorized technical review queue; no automatic government referral |
| Legacy/unknown/ambiguous category or location | No guessed recipient | Authorized review queue with recorded reason |

These are configurable recommendations, not official jurisdiction determinations. Separate proposed organization from assigned organization and assigned member. An organization name or submitted request is not evidence of a verified recipient.

```mermaid
flowchart TD
  A[Authenticated complaint submission] --> B[Validate category and incident geography]
  B --> C[Persist existing complaint and CMP reference]
  C --> D[Evaluate versioned category and location rules]
  D --> E{Verified active organization and authorized recipient?}
  E -->|One eligible route and direct assignment permitted| F[Recheck scope and membership in assignment transaction]
  F --> G[Record assignment and audit event]
  E -->|None or ambiguous| H[Pending assignment in authorized review queue]
  H --> I[Authorized reviewer selects verified eligible recipient]
  I --> F
  G --> J[Review and request information or respond]
  J --> K[Authorized referral or escalation when needed]
  J --> L[Resolve with recorded response]
  L --> M[Close under explicit closure permission]
```

Server algorithm:

1. Authenticate the reporter and validate ownership, category version and incident location. Create with a per-owner idempotency key so retrying a lost response returns the same case/CMP reference, not a duplicate. Do not accept assignment/status/actor fields from the reporter.
2. Select active rules matching category and geographic scope. Prefer the most specific approved jurisdiction, then explicit configured priority. Equal eligible matches require review; do not choose an arbitrary organization or send to all of them. Save rule version, reason and proposed organization as routing evidence.
3. Verify organization status, service category, active membership and recipient capability. Direct assignment is permitted only by an approved rule and recipient policy. Organization queues need at least one active authorized triage member; NGOs require an explicit member-level case grant.
4. Recheck eligibility and lock the case revision in the assignment transaction. Record responsible organization, recipient, actor/system rule, timestamp and reason. If eligibility changed, retain the case as pending assignment. A routing proposal is not a referral or confirmed receipt.
5. If no recipient is available, record an authorized internal queue if one exists. If even that queue has no active reviewer, show **Pending assignment - no verified recipient available**. Never invent an assignee, official address, delivery confirmation or response deadline. Reviewers can retry routing after organization verification.
6. Deliver in-app notification records only after assignment commits, with idempotent event handling. Notification failure does not erase the case or imply delivery. Keep technical retries separate from case status.

PDMA/DDMA coordination uses an explicit scoped oversight capability and does not require manually handling every crop/water report. NDMA receives authorized escalations (for example multi-province coordination or an unresolved provincial escalation) and de-identified aggregate intelligence, not every individual complaint. Referral/escalation targets and reasons are configured and approved; elapsed time alone does not manufacture a national referral.

### Tracking and transitions

Keep workflow state distinct from routing/assignment state. `Referred` and `Escalated` are auditable transfer events with requested/accepted/declined outcomes; neither automatically resolves a case. A pending referral retains the previous responsible organization until the destination accepts or authorized policy completes the transfer. Cross-jurisdiction access requires a specific approved case grant; the destination must not gain all cases in the source region. Prevent circular referrals and duplicate transfers.

| Case state/action | Required evidence/actor | Reporter sees |
|---|---|---|
| Submitted | Durable accepted insert and real CMP reference | Receipt, submission time, current routing state |
| Pending assignment | No committed authorized assignment; reason recorded | Honest pending state; proposed recipient clearly labeled if shown |
| Assigned | Active verified organization/member and scoped assignment event | Responsible organization and assignment time |
| Under review / In progress | Authorized assigned reviewer starts work | Actual review/progress event, not inferred from an old default status |
| More information required | Reviewer question marked reporter-visible | Question and reply action for the owner only |
| Information supplied | Owner reply linked to the request | Recorded reply; return to review without silently closing the case |
| Responded | Authorized case response, author organization and time | Recorded response; response alone is not resolution |
| Referral/escalation requested | Capability, reason, eligible destination, case revision | Requested transfer, not external delivery |
| Referral/escalation accepted | Destination acceptance/approved transfer with audit evidence | New responsible organization and recorded transfer |
| Resolved | `case.resolve`, active case access and required resolution note | Resolution and time; optional reopening request |
| Closed | `case.close`, resolved state and recorded closure reason | Closure event; reopening request remains policy-controlled |
| Reopened | Authorized review of reporter request and recorded reason | New active state with complete prior history |

All mutations are transactional RPCs with transition checks, expected revision and idempotency. Audit events are append-only; separate internal notes from reporter-visible messages. Reporter replies cannot alter assignment, permissions or official status. Rejection/duplicate handling requires a reason and must not reveal another reporter's private case reference.

Do not immediately add these strings to the currently deployed status constraint. Introduce a versioned extended contract and reader adapters after catalog review; retain legacy `Under Review`, `Forwarded`, `Resolved` and PDMA assignment fields. An old `Forwarded` value remains historical data and is never backfilled as a real institutional referral. Display only timestamps/responses backed by recorded evidence.

### Minimum additive backend contract to review

Logical names below are proposals, not confirmed hosted table names:

- Reuse `complaints`; add canonical incident geography/category version, routing result/rule version, responsible organization and a concurrency revision where equivalent fields do not exist.
- Organization verification, active membership, scoped capabilities/jurisdictions and versioned routing rules belong to the protected management workflow.
- Case assignments and append-only events/messages retain previous assignments and transfer outcomes. Store reporter-visible and internal visibility separately, enforce at read time, and prohibit direct client audit edits.
- Restricted case projections for NGO recipients exclude unrelated farmer fields, contact identifiers, institutional application/CNIC data and internal notes. Explicitly approve any necessary contact sharing. RLS must cover cases and their children; base-table access cannot bypass projection restrictions.
- Preserve existing owner SELECT behavior and CMP references; add owner-scoped reply and tracking APIs. Update native web and Firebase mobile authorization together; membership must resolve a verified subject without UUID casts of Firebase UIDs.
- Before enabling attachments, replace public URL/fallback assumptions with private authorized storage and signed reads; inspect actual buckets first. Attachments and push are not required to change complaint routing in the first implementation phase.

Required migration review: inventory and exact diff, legacy-row compatibility preview, permission tests, staged client interoperability, backup/rollback and owner approval. No hosted schema/identity change or test-data creation is authorized by this design document.

## Actual contract

Reuse `public.complaints`, existing IDs and CMP references. Mobile owns rows through Firebase `firebase_uid`; native web users use Supabase UUID `user_id`. Shared M08 SQL preserves legacy categories/statuses and adds trusted review/PDMA assignment helpers. Mobile retrieves its owner-filtered rows and builds the timeline only from recorded server actions; a legacy Forwarded value does not prove referral. Existing active submission supports the reviewed four-category contract, district, crop and description. It rejects photo evidence rather than pretending to upload it.

The master prompt's larger categories, title/date/coordinates/area fields, messages and attachments are proposed extensions, not silently accepted columns. Keep legacy records readable and use an additive server contract with explicit validation. Do not send new payloads to an older schema. Existing submission has in-flight duplicate protection and preserves drafts on failure; durable server idempotency for a lost creation response remains an extension requiring schema review.

## Proposed routing

| Category | Candidate responsible function | Operational rule |
|---|---|---|
| Drought/community impact | District administration / DDMA where applicable | Internal review until a verified recipient exists |
| Crop damage / soil degradation | Agriculture / extension / relevant environmental specialist | Geographic membership and explicit assignment |
| Canal/irrigation issue | Relevant Irrigation Department office | Scope limited to assigned jurisdiction |
| Drinking water | Relevant local government / water authority | No fabricated address or confirmed delivery |
| Humanitarian need | Relief coordinator and verified NGO partner | Explicit case grant and minimum necessary personal data |
| Incorrect AgriWatch alert / app issue | AgriWatch technical/data support | Do not route application defects as government emergencies |

Proposed escalation is district first, then appropriate provincial/regional coordination, then authorized national coordination where warranted. These are configurable human-authorized routes, not automated NDMA dispatch or guaranteed response deadlines. No official agreements, accounts, addresses or integrations are claimed.

## Proposed state machine (requires additive migration)

| Transition | Required trusted actor/evidence |
|---|---|
| Submitted -> Under Review | Authorized reviewer; recorded actor/time |
| Under Review -> Assigned | Reviewer; active recipient membership, jurisdiction and case assignment |
| Assigned -> In Progress | Assigned authorized officer |
| Under Review/In Progress -> More Information Required | Reviewer/officer; reporter-visible question |
| More Information Required -> Under Review | Authorized review after reporter response |
| Review/In Progress -> Referred | Authorized destination; pending destination remains assignment-pending, not received |
| Review -> Rejected/Duplicate | Reason; duplicate reference subject to privacy constraints |
| In Progress -> Resolved | Authorized officer/reviewer; resolution note/evidence/time |
| Resolved -> Closed | Authorized reviewer according to policy |
| Resolved/Closed -> Reopened | Authorized review of a reporter request; retain history |

Existing status values remain valid until all clients support extensions. Do not rename existing Under Review/Forwarded/Resolved values or fabricate action timestamps. Reporters may submit information or request reopening but cannot officially resolve cases. Implement transitions in a locked transactional RPC, with revision checking and append-only audit events; revoke arbitrary client status updates after coordinated compatibility rollout.

## Permissions and proposed entities

Extend current trusted admin/PDMA permission helpers after inspecting hosted policies. Logical capabilities: organization, membership, jurisdiction, report assignment, messages/information requests, private attachment metadata, immutable action audit, notification and read state. Reuse equivalent existing entities instead of blindly creating tables.

Public registration grants only personal account roles. Trusted staff approval establishes organization/role/jurisdiction. District reviewers see authorized jurisdiction cases; provincial/national reviewers see only scoped/explicitly escalated data. NGO caseworkers require explicit active assignment and see only necessary case fields; they cannot grant access or impersonate government staff. Technical support has a separate scope. UI hiding is not authorization; enforce every read/write in RLS/RPCs.

## Attachments and notifications

Before enabling photos: private Supabase bucket, authenticated owner upload, server-verified MIME/type/size (JPG/PNG/WebP, up to 3, each under 5 MB subject to final contract), randomized object keys, report ownership FK, malware/content handling policy, failed-upload orphan cleanup, progress/retry/remove, short-lived authorized signed reads. Do not make a bucket public or persist signed URLs as permanent evidence. Strip unnecessary location metadata when appropriate.

Create real owner-scoped in-app notification records from committed report events, with read state and preferences. Realtime, if enabled, must subscribe only through RLS-authorized user scopes and refresh on reconnect. Existing mobile manual refresh is retained; no push/realtime delivery is claimed. Push requires separate token registration, permissions and delivery infrastructure.

## Acceptance gates

Local tests must cover authorized transitions, denied self-elevation, citizen/staff jurisdiction boundaries, unassigned NGO denial, immutable audit history and attachment isolation. Hosted tests require a confirmed environment and approved test accounts/reports. Verify mobile creation -> authorized web review -> mobile refresh using the same CMP/row, then rejection of cross-account access. No production test report or real status change was made in the immediate correction stage.
