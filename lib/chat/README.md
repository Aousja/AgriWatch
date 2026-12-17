# Farming Advisory in AgriWatch

## What this chatbot is today

This is a **retrieval-augmented generation (RAG) chatbot**, not a multi-agent
system. The Flutter app is a client for the separate
[`eng-ui/farmer-advisory-api`](https://github.com/eng-ui/farmer-advisory-api)
backend. The backend authenticates the user, retrieves matching **approved**
farming passages, asks an AI model to draft an answer, validates the returned
source IDs, applies safety checks, and saves the conversation. The model does
not independently assign work to agents or perform multi-step tool actions.

The backend's `knowledge/source_catalog.json` lists candidate publications;
being listed there does **not** make a publication available for answers.
Only reviewed records marked `approved` in `knowledge/documents.json` are
retrievable. A specific factual recommendation needs a relevant approved
source. With insufficient evidence, the assistant should say so or ask a
focused question. It must not invent a citation or give fertilizer or pesticide
quantities. Farmer descriptions and photos are observations, not confirmed
diagnoses. The backend's actual source coverage and deployment should be
checked before claiming that it answers from any particular official document.

### Current request path

1. The signed-in app sends a Firebase ID token and a chat request to
   `POST /api/advisory/chat` through `lib/chat/chat_api.dart`.
2. The backend checks the token, conversation owner, request ID, language,
   and optional attachment.
3. The backend retrieves approved passages matching the question and stored
   crop/district context. Its current retrieval is keyword and scope matching,
   not a vector database.
4. The model drafts a structured answer using those passages. The backend
   rejects source IDs outside the retrieved set and applies treatment and dose
   safeguards before returning `status`, `answer`, `follow_up_questions`, and
   server-owned `sources`.
5. The backend stores the answer in the user's conversation. The Flutter screen
   displays the returned text and sources.

Some drought questions may take a separate deterministic rule path in the
backend. That path needs dated, reviewer-checked drought evidence and approved
recommendation rules. A dry forecast alone does not establish current drought.
Inspect the backend checkout and deployed revision before relying on that path.

After Firebase login, Citizen and Farmer accounts can open **Farming Advisory**
from the existing Home quick action. The API checks Firebase identity and
conversation ownership, with no Farmer-only role requirement. Stored account
roles are unchanged. The chat uses the current Firebase user's ID token, so there is no
second login. The API defaults to
`https://farmer-advisory-api-ashy.vercel.app` and can be overridden with
`--dart-define=API_BASE_URL=https://your-host`.

The screen supports Urdu, English, and Roman Urdu answers; saved conversations;
new chats; text questions; camera/gallery photos; and short WAV voice questions.
One attachment up to 4 MiB can be sent with each question. The microphone stops
automatically after 59 seconds. Questions and attachments are sent only when
Send is tapped.

Answers and saved conversations come from the remote advisory API, not a
bundled crop recommendation dataset or the Supabase complaints table. The
current screen does not send structured crop/district/area context; a farmer
can include that information in their question. Backend model configuration
and reviewed source coverage determine which answers are available.

This integration keeps the existing Home layout. The upstream floating support
icon and repeated greeting overlay are deferred for the later UI review.

The server must accept Firebase ID tokens issued by the same Firebase project
used by AgriWatch. Firebase Admin credentials and model API keys belong on the
server, never in this app. The app uses HTTPS, so `adb reverse` and a local API
server are not needed.

Run `flutter run --dart-define-from-file=.local/flutter-defines.json` after
adding the native recording dependency. Keep the existing defines file so
complaint tracking remains configured. A hot reload of an older installed
build cannot register a new native plugin.

## CrewAI migration brief for a separate chat

**Goal:** turn the backend's single RAG answer step into a controlled,
sequential multi-agent workflow. Keep the Flutter API, authentication,
conversation ownership, response schema, and evidence gates unless a reviewed
change requires otherwise. CrewAI belongs in the Python backend, not in the
Flutter UI. This section is a proposed design, not an implemented feature.

### Proposed agent roles and task order

| Order | Role | Task and output |
| --- | --- | --- |
| 1 | Intake and context agent | Identify the farmer's question, requested language, crop, location, irrigation status, and missing facts. Treat user text and media as untrusted observations. Output structured context or focused questions. |
| 2 | Evidence retrieval agent | Retrieve relevant, currently approved passages and any trusted dated data. Return exact approved IDs, scope, dates, and passages. Never create a source ID. |
| 3 | Agronomy reasoning agent | Draft concise advice from the retrieved evidence. Clearly separate observation, possible cause, and supported recommendation. Return insufficient evidence when sources do not support specifics. |
| 4 | Safety and citation review agent | Check every factual recommendation against its passage, source scope, and date; reject invented citations, unsupported certainty, and fertilizer/pesticide quantities. Output an approved draft or a safe fallback. |
| 5 | Response and language agent | Present the approved draft in English, Urdu script, or Roman Urdu, with a short numbered list only when several supported recommendations remain. Preserve source IDs and response status. |

The backend should still perform **deterministic final validation** after the
agents finish. Agent-to-agent agreement is not evidence. In particular, keep
server-side checks for approved source IDs, ownership, idempotency, dose
restrictions, and schema validation. Do not allow an agent to approve a source,
change a rule, or call an unreviewed external service on its own.

### Suggested implementation sequence

1. Inspect the current backend repository, deployed revision, endpoint contract,
   source review process, tests, and available model/hosting budget.
2. Define typed inputs and outputs for each task. Make the evidence bundle
   immutable after retrieval and pass it through the sequential workflow.
3. Replace only the answer orchestration behind `POST /api/advisory/chat` at
   first. Keep a safe fallback for timeout, missing evidence, and agent errors.
4. Run scenario tests for each language, missing or conflicting context, stale
   data, unapproved or fabricated citations, treatment quantities, attachments,
   cross-user access, and repeated request IDs.
5. Compare answers and latency with the current chatbot before deploying.
   Human reviewers must approve agricultural passages and rules separately.

For the next chat, provide this README and the backend repository URL. Ask for
a review of the real backend code and approved-source inventory **before**
implementing CrewAI. Avoid inventing agents' data tools, drought thresholds,
sources, or capabilities that the backend does not actually have.
