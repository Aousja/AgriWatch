# Physical feedback corrections - 2026-12-04

Individual improvements implemented; full Figma parity remains PARTIALLY IMPLEMENTED. Language retains 230x230 logo, existing branding/navigation; heading 26, support 15, option labels 17, primary label 15.5, minimum action height 52, reduced gaps and padding. Width/text-scale tests pass at 320/393 and 1/1.5/2. No global typography reduction. Home greets both roles by registered first name with neutral missing-name handling. Profile reduces unsupported/duplicate actions and adds role-gated shortcuts using the existing workspace. Four-tab dock, ivory/forest/sage palette, fonts and native status bar remain.

Profile disposition: retained avatar/name/role/district/edit/reports/language/privacy/Help/About/logout; retained honest unavailable notifications information; moved institutional access and linked sign-ins/recovery under Account & Security; removed visible nonfunctional Refer a Farmer/Change phone; hid bridge diagnostics behind explicit developer flag; removed redundant manual refresh from main profile. Existing backend services are preserved. Account-only Settings hides duplicate Preferences/Support/Session groups. Farmer shortcuts are absent for Citizens.

Phone is connected, but Android denies automated input injection. Physical after-update English/Urdu layout checks are pending owner-assisted navigation. Local widget success does not certify phone interaction or complete screenshot parity.

---

# AgriWatch reference parity review

## Continuation acceptance — 2026-12-04

Existing TypeScript source remains the reference; its localStorage/demo records and simulated provider responses are not production services. The native system status bar is retained. This continuation extends existing widgets rather than restarting the UI migration.

| Area | Concrete change / remaining reference difference |
|---|---|
| Farmer Home | Removed misleading temporary-record action subtitles; accepted changes retain save/retry state. Dashboard still uses honest unavailable observations; full reference metric layout awaits real observations. |
| Citizen Home / guest | Existing citizen advisory and four-tab navigation retained. Public Explore remains available from welcome; no guest farmer permissions introduced. Interactive guest/device acceptance remains unverified. |
| Farmer onboarding | Existing name/district/role/review/save retained. Reference's combined crop/water-source and canonical province/tehsil onboarding is still incomplete; must use the farm tables and authoritative geographic catalog rather than pretend these are profile columns. |
| Fields | Stable durable IDs; existing add/edit/confirmed-delete and nullable-acreage forms retained. Canonical field location and exact reference illustration/spacing acceptance remain incomplete. |
| Irrigation | Added edit/remove schedule, completed manual watering entry, correction and confirmed deletion. Removing schedules preserves history; editing schedules does not recreate or erase recorded history. Manual inputs remain distinct from AI advice. |
| Account | My Reports opens the real existing report list. Profile editing, Firebase recovery/linking and confirmed logout remain. Phone change/delete/preferences need the services recorded in backend requirements. |
| Explore/detail | Existing repository-driven panels now retain dataset version, horizon and explicit geographic coverage labels. Mapped-only coverage cannot produce numeric observations. Chart/weather/alert visual parity awaits authoritative services; no fake graphs. |
| Reports | Existing categories/wizard/review/CMP receipt/tracking preserved. Reference title/incident date/GPS/photos and richer metadata remain unsupported by the active backend. |
| Notifications | Unavailable screen remains truthful. Reference inbox/search/read/filter/preference interactions require separately approved infrastructure. |
| English/Urdu / responsive | New actions have paired copy; unknown legacy irrigation methods remain editable. English/Urdu Flutter renders now include fields and irrigation at 390×844. Existing narrow-phone tests remain; comprehensive large-text, screen-reader and device acceptance is incomplete. |

Visual evidence: `.local/render_migration_test.dart` rendered **18** production-widget screenshots in English/Urdu (nine screens each), using test-only identities and fixture records. Fields and both irrigation-language images were inspected. These are Flutter-rendered layout checks, not interactive Figma screenshot comparisons; scrolling/keyboard/physical device behavior is not certified. No Android device was available, and unavailable browser/native automation was not repeatedly attempted.

Review date: 2026-12-03. This is an acceptance ledger, not a declaration of full parity.

## Sources and baseline

Reference root: `../agriwatch-reference/AgriWatch Authentication Redesign/`. Flutter root: this repository. `425176f` is the current committed pre-migration comparison point: it merges the tested auth/report work in `3092768`, Home retention in `cf0feca`, and citizen advisory access in `89bdfdf`. The current UI migration is uncommitted. No wholesale revert was performed. Existing generated platform files, assets, schema draft and unrelated edits were retained.

Reference entry points are `src/App.tsx`, `src/FarmerDashboard.tsx`, `src/StartupLoading.tsx`, `src/explore`, `src/reports`, `src/notifications`, and `src/account`. Their CSS, component and model files establish the design and prototype interactions. Reference localStorage records, sample weather, demo accounts and notification examples are not backend requirements or real observations.

Colors are centralized in `lib/core/design/app_colors.dart`; typography in `app_typography.dart`; shared controls in `app_components.dart`. The explicit user-supplied palette wins over earlier CSS declarations in the reference. Fonts and geographic assets remain bundled. Native status-bar styling replaces the reference `PhoneStatusBar.tsx`; no mock clock is required.

## Reading the matrix

`Partial` in Visual means source implementation exists but full screenshot acceptance is outstanding. No row is visually certified solely by source inspection. `Retained` describes code/service wiring, not a completed live backend journey. P0 is data/access safety; P1 is demonstration readiness; P2 is polish or infrastructure-dependent functionality. Paths starting `features/` are under `lib/`; reference paths start under reference `src/`.

| Reference screen/component | Flutter path | Visual | Interaction | Existing functionality / backend | Gap or regression / required action | AI dependency | Priority |
|---|---|---|---|---|---|---|---|
| App splash | features/Splash/splash_screen.dart | Partial; legacy video | Playback/fallback/Continue | Real session routing retained | Playback failure no longer traps startup; device check pending | None | P1 |
| App welcome, atlas, language pill | features/auth/screens/welcome_screen.dart; widgets/welcome_atlas.dart | Partial | Create/sign in/public map/language | Public bundled geometry; real auth routes | Screenshot comparison and reduced-motion review remain | Monitoring only | P1 |
| App register and login | features/auth/screens/phone_screen.dart | Partial | +92 phone form, Google/email entry | FirebaseAuthService retained | Live OTP/Google capability testing needed | None | P0 |
| App OTP and resend | features/auth/screens/otp_screen.dart; widgets/otp_input.dart | Partial | Six digits/edit/resend/error | Firebase verification, no simulation | Removed fixed feedback delays; resend clears old invalid state; live expiry/resend pending | None | P0 |
| App email auth | features/auth/screens/email_auth_screen.dart | Partial | Real sign-in/sign-up | Existing Firebase wrapper retained | Localized errors; password whitespace retained; real account test pending | None | P0 |
| App recovery | features/auth/screens/password_recovery_screen.dart | Partial | Request/validation/retry/conditional acknowledgement | Firebase reset-email operation | Delivery and provider setup unverified; never claims a password changed | None | P1 |
| App auth edge-case previews | No production equivalent | Intentionally excluded | Automated error tests instead | No simulated accounts | Keep preview fixtures out of production | None | P0 |
| App role selection | features/profile/screens/profile_setup_screen.dart; features/auth/services/application_role.dart | Partial | Farmer/citizen selection | Trusted institutional claims retained | Full reference staged layout remains incomplete; no client officer grants | None | P0 |
| App personal onboarding | features/profile/screens/profile_setup_screen.dart | Partial | Name/district/review/confirmed profile save | Existing profile service; failure retention tested | Province/canonical location and device visual parity remain | None | P1 |
| App farmer onboarding | features/profile/screens/profile_setup_screen.dart; features/fields | Partial | Separate field setup | Profile schema has no crop/water-source fields | Do not pretend temporary farmer form fields are persisted in profile | None | P1 |
| App review/completion | features/profile/screens/profile_setup_screen.dart; features/auth/auth_gate.dart | Partial | Existing save then workspace | Real profile operation | Dedicated reference review/success acceptance incomplete | None | P1 |
| App government access/status | features/profile/screens/access_request_screen.dart | Partial | Existing request/read status | AccessRequestService + trusted role rules | Institutional operational pages not implemented; retain recorded status only | None | P0 |
| App organization briefing | Existing public map + access request | Incomplete | Public geography available | No briefing endpoint | Dedicated briefing submission pending approved service | None | P2 |
| StartupLoading | features/shell/workspace_loading_screen.dart | Partial | Actual pending profile request | AuthGate/ShellProfileView | Role/district parameters exist; not always known during initial fetch | None | P1 |
| FarmerDashboard dock | features/shell/app_shell.dart | Partial | Home/Explore/Reports/Profile, IndexedStack | Existing refresh/session handling | Bell opens alerts; nested Home Explore scaffold/back restored | None | P0 |
| Farmer Home | features/home/home_screen.dart | Partial | Fields/irrigation/advisory/reports/explore/alerts | Profile and gated workspace repository | Wheat photo/weather strip parity incomplete; no invented readings | Environmental data | P1 |
| Citizen Home | features/home/home_screen.dart | Partial | Own Home and general advisory | Existing citizen permissions retained | No farmer field controls; live advisory acceptance pending | Environmental data | P0 |
| Farmer Advisor | features/advisory/advisory_screen.dart; chat/chat_api.dart | Partial | Composer/history/attachments/retry | Existing authenticated API retained | Field-context contract absent; do not imply environmental context is sent | Future validated context | P0 |
| General citizen Farming Advisory | Same advisory screen/API | Partial | Home entry retained | Existing authorized service | Kept distinct from farmer-only tools | Existing API, not future model gate | P0 |
| ExploreExperience map | features/explore/explore_screen.dart | Partial | Pan/pinch/zoom/select/layers | Local boundary asset | Device gestures and visual acceptance pending | Values pending | P1 |
| Explore search | features/explore/models/district_labels.dart; explore_screen.dart | Partial | English/Urdu search, province filter | Same 126 boundaries/IDs | Added display translations; official name review advisable | None | P1 |
| Explore layer/about/legend | features/explore/explore_screen.dart | Partial | Four topics, unavailable legend | No monitoring endpoint | Neutral unavailable rendering must remain distinct from Normal | Observations/models | P0 |
| District overview | features/explore/explore_screen.dart | Partial | District navigation/metric placeholders | No current observations | Typed client contract added; adapter and real records pending | Mixed observations/models | P1 |
| District history | Same | Partial | History panel | No historical service | No fabricated chart points; future repository boundary available | Historical data | P1 |
| District 30-day outlook | Same | Partial | Outlook panel | No deployed model integration | Do not imply a 30-day horizon until returned by service | Required | P1 |
| District weather | Same | Partial | Weather panel | No weather service | No seven-day fixtures used; issue/validity metadata in provisional types | Weather data, not necessarily AI | P1 |
| District alert detail | Same + features/alerts/alerts_screen.dart | Partial | Alert entry reachable | Live service absent | Detailed alerts pending backend | Alerts service | P1 |
| Fields list/select | features/fields/screens/fields_screen.dart | Partial | Add/select/edit/confirmed delete | Temporary by default, gated account storage | Deployment and field-location contract pending | None | P1 |
| Field form/edit | features/fields/screens/field_form_screen.dart | Partial | Validation/duplicate names/stable ID | Existing FarmField model | Unsaved guard added; unknown stored crop remains editable; acreage currently required | None | P1 |
| Irrigation setup/routine | features/irrigation/screens/irrigation_screen.dart | Partial | Explicit schedule acceptance | User-entered interval/method/date/time | No automatic model recommendations; persistence conditional | Recommendation only | P1 |
| Irrigation activity/edit | features/irrigation/screens/watering_event_form_screen.dart | Partial | Complete/skip/reschedule through existing state | Manual records | Lifecycle guards and invalid-interval failure added; device testing pending | None | P1 |
| Reports list/filter/search | features/complaints/screens/complaints_screen.dart | Partial | Real list/counts/search/filters | SupabaseComplaintRepository | Live own-record checks pending; no local demo replacement | None | P0 |
| Report intro/category | features/complaints/screens/submit_complaint_screen.dart | Partial | Five-stage wizard | Four supported backend categories | Reference's seven categories cannot silently replace backend validation | None | P0 |
| Report location | Same + profile_edit_screen.dart | Partial | Saved district/edit path | Existing report profile district | Manual incident locality/GPS requires supported contract; no centroid as incident GPS | None | P1 |
| Report description | Same | Partial | Required description/crop | Existing description/crop fields | Separate title/incident date/area unsupported by current submit signature | None | P1 |
| Report photos | Same; widgets/evidence_upload_card.dart | Partial | Explicit unavailable stage | Active Supabase adapter rejects evidencePath | Historical Firestore uploader exists but must not bypass active report ownership backend | None | P1 |
| Report review/confirmation | Same | Partial | Explicit confirmation, duplicate prevention | Real repository insert | Draft retained on error; unsaved Back protection added | None | P0 |
| Report receipt/tracking | complaint_detail_screen.dart; complaint_timeline.dart | Partial | Recorded reference/status/timeline | Actual returned record | No fabricated referrals; deployed lifecycle unverified | None | P0 |
| Notification inbox/search/read | features/alerts/alerts_screen.dart | Incomplete | Bell/back/unavailable state | No live feed identified | Inbox, read state and preferences need approved infrastructure | Live alert service | P1 |
| Notification push previews | No production equivalent | Excluded | No fake delivery | Push flag alone is not service integration | Do not show sample official warnings | Required service | P0 |
| Account hub/avatar | features/profile/screens/profile_screen.dart | Partial | Existing personal details/actions | Existing profile/identity | Profile field/reports shortcuts require further parity work | None | P1 |
| Account edit | features/profile/screens/profile_edit_screen.dart | Partial | Save/error/retry/unsaved protection | Existing UserProfileService | Identity unchanged; keep institutional authority read-only | None | P0 |
| Account phone/password/security | settings_screen.dart; linked_sign_in_methods_screen.dart | Partial | Existing linking and reset-email path | Real Firebase identities | Phone change/account deletion not implemented; never claim success | None | P0 |
| Account language | features/language/language_screen.dart | Partial | Persistent language and return | LocalStorageService | Theme aligned; whole-app large-text/RTL acceptance incomplete | None | P1 |
| Account notification preferences | app_information_screen.dart | Incomplete | Truthful explanation | No preference service | Pending backend rather than fake toggles | None | P2 |
| Account help/about | app_information_screen.dart | Partial | Informational content | No support submission | Detailed FAQs/version/runtime release check incomplete | None | P2 |
| Account terms/privacy/update | app_information_screen.dart | Incomplete | Privacy information only | No published policy/release service supplied | Product policy text and update source needed | None | P2 |
| Account switch/logout | profile_screen.dart; settings_screen.dart | Partial | Existing logout confirmation | Real Firebase sign-out | No simulated role/account switching | None | P0 |
| Shared buttons/cards/forms/icons | core/design; auth/widgets; complaints/widgets | Partial | Wraps/validation/reusable controls | No backend | Full font scaling, semantics and icon consistency review remains | None | P1 |

## Geographic compatibility

The Flutter asset remains `assets/data/pakistan-geography.json`: version 1, 2019 geoBoundaries gbOpen PAK ADM1/ADM2, 7 province/territory shapes and 126 district shapes. Urdu labels do not modify IDs or geometry. The user-described pipeline's 160 districts, 577 tehsils and 145,506 settlements are a different catalog. A reviewed versioned crosswalk, split/rename handling and per-variable modeled coverage are mandatory. No name-only scientific joins, inferred village predictions, or fabricated settlement catalog were added.

## Verification boundary

See `AGRIWATCH_REGRESSION_REPORT.md` for completed command results. Browser automation exposed no browser sessions; the Windows computer-use helper reported its native pipe unavailable. These are concrete blockers to interactive reference comparison in this session. Widget layout tests cannot certify device rendering, real keyboard behavior, live authentication or pixel parity.

## Continuation acceptance deltas

- Fields/list/irrigation: configured account persistence now loads automatically and saves accepted edits, with status inside nested screens; default unconfigured Home entry explains unavailability rather than opening temporary editing. Deployment remains blocked. Acreage is optional and NULL-aware. Full location/form screenshot parity remains partial.
- District overview/history/outlook/weather: existing repository abstraction is now used by request state and provenance cards, with stale-response and foreign-geography rejection. Default remains honestly unavailable. Backend/model adapters and complete reference chart layout remain pending.
- Settings: real Firebase email password recovery is reachable. No phone-change/account-delete success is simulated.
- Icons: catalog of 61 used original glyphs avoids an unused invalid package codepoint; normal web tree-shaking succeeds without changing the intended icon shapes.
- Geography: 603 directly modeled settlements are distinct from 145,506 registry entries. Exported 126 mobile IDs remain unreviewed against the missing pipeline catalog; Urdu does not establish mapping.

These are scoped improvements, not a declaration of complete visual parity. Existing rows remain partial unless explicit screenshot/device acceptance is recorded.
