# Vocabulary quiz attempt receipt — nd-quiz-attempt-result-1

## Request and ownership

The additive public RPC is submit_vocabulary_quiz_attempt(p_request jsonb). Its
p_request is exactly the owner-free nd-quiz-attempt-1 object produced by
VocabularyQuizAttempt.toJson():

- format_version: nd-quiz-attempt-1
- event_id: canonical lowercase UUID, immutable for one attempt
- level: N5 or N4
- completed_at: canonical UTC Z instant in 2000–2100
- answers: 1–10 unique target items; each has item_id, content_version,
  choice_ids (exactly four ordered strings) and selected_option_id

The caller never sends user_id. The RPC derives auth.uid(), requires a provisioned
own profile, and rejects missing/expired identity through the database Auth
boundary. Unknown fields, client-supplied score/correctness, malformed UUIDs,
noncanonical timestamps, duplicate targets/choices, invalid selection, empty
rounds and future completion more than five minutes ahead fail closed.

## Server validation and scoring

Each target must still be active in the selected level at the exact content
version and have a Kanji-containing expression. The four choice IDs must be
distinct canonical readings present in active same-level Kanji-containing
vocabulary, and the target reading must be among them. The server compares the
selected option to the database reading and stores a derived per-answer result.
It never trusts a client is_correct or score.

The receipt returns nd-quiz-attempt-result-1 with event_id, level, original
completed_at, answer_count and integer correct_count. There is no percentage,
mastery threshold, SRS mutation, MASTERED transition, study-minute credit or
Daily Plan update. The previously reviewed nd-quiz-recall-1 remains a separate
local recall-evidence model, not certified mastery.

## Idempotency, RLS and retention

A transaction-scoped advisory lock serializes one owner's event UUID. An exact
request replay returns the original stored response before checking current
content, so later retirement does not rewrite history. A changed request under
the same owner/event ID returns SYNC_CONFLICT. Different users may use the same
event UUID without sharing receipts.

The ledger is append-only, unique on (user_id, client_event_id), and RLS-scoped to
the owner. Neither authenticated nor service_role receives direct table write
privileges; only the fixed-search_path RPC owner inserts validated events.
Authenticated readers can select only summary columns; raw request and per-answer
derived rows remain unavailable to direct table reads. The read-only `get_vocabulary_quiz_attempt_history` RPC now returns bounded,
owner-filtered history from the validated answer-result ledger. It accepts a
level, an optional paired cursor (completion instant + event UUID) and a page
size from 1 to 100. Ordering is descending by completion instant then event UUID;
a cursor must match an existing event owned by the caller at that level. The
response contains event ID, level, completion time, answer/correct counts and
server-derived answer results, plus `has_more` and an optional next cursor.
It does not return owner IDs, raw request JSON, stored response JSON or created
metadata. The function uses SECURITY DEFINER with an empty search_path, fully
qualified references, an explicit auth.uid() predicate and authenticated-only
EXECUTE. Direct table grants and RLS are unchanged.

## Verification

The database job runs:

- supabase/tests/vocabulary_quiz_attempts.sql for owner A/B isolation, exact
  replay, changed conflict, current content/version/choice checks, missing Auth
  and profile, column grants, retirement replay and no SRS/legacy-counter writes.
- scripts/test_vocabulary_quiz_attempt_concurrency.py using two native PostgreSQL
  sessions. It proves the second request actually waits on the owner/event
  advisory lock before the first transaction is released; identical replay
  returns one receipt and changed concurrent input conflicts.

Run bash scripts/test_database.sh against a fresh empty disposable PostgreSQL 17
database. The SQL bootstrap and role claims are TEST ONLY. These checks are not
signed-JWT/PostgREST or hosted Supabase learner evidence.

## Captured-session Dart RPC adapter — Draft PR #43

CapturedVocabularyQuizAttemptRepository now binds the existing submit and
read-history RPCs to one caller-owned ready-session capture. The caller supplies
only the verified owner ID, session generation, a current-generation predicate
and an RPC callback already bound to that session; this feature never accepts a
learner-entered URL/key or reads/logs tokens. Owner IDs are not sent in RPC
parameters because both functions derive ownership from auth.uid().

The adapter validates the immutable submit receipt, reads the bounded keyset
history sequentially (100 rows per page, at most 100 pages), preserves the exact
six-digit UTC cursor string returned by PostgreSQL, rejects malformed/duplicate
pages and attaches each result to the captured owner in memory. Late responses
after an owner/generation change are discarded. Server correct_option_id and
is_correct are retained in the typed history projection; progress ignores rows
whose content version, ordered choices or current correct option no longer
match.

## Captured-session quiz submission UI — Draft PR #43

The N5 /quiz route now submits a completed round only when its caller injects a
current CapturedReadyQuizSession. The app-level provider defaults to null; it
does not create a fake user, initialize Auth, accept learner-entered URL/key
settings or report a local score as saved. The capability contains only the
verified owner ID, generation predicate and an RPC callback already bound by
the caller to that session.

The route creates one immutable owner-free attempt with a cryptographically
random UUIDv4 and canonical UTC completion time, then calls
submit_vocabulary_quiz_attempt(p_request). It displays saved success only after
the adapter validates the server receipt and confirms the same captured
generation is still current. The server-derived receipt count is shown
separately from the provisional in-memory round score.

A retryable transport failure retains the same attempt object, event ID and
request payload in the open route; explicit retry therefore replays the same
idempotency key. A late response after owner/generation change is discarded,
and the pending attempt cannot be retried under a different account. Raw errors
are redacted. The pending attempt is still memory-only: route exit/process
restart recovery is not implemented, so this is not a durable offline queue.

The /progress route now reads the captured-session history RPC and projects
server-confirmed answers onto all current N5 quiz batches. It separates saved
attempts, current-content matches, weak-point candidates and transparent recall
evidence. The default captured-session provider remains null; N4 content is
unavailable in this core bundle and no Pro-owned content is changed. There is
still no hosted signed-JWT/PostgREST learner evidence or physical multi-device
acceptance. PR #37's caller-owned Auth/vault work remains Draft pending protected
hosted acceptance; no credentials were read and no hosted workflow was
dispatched.


## Durable local quiz-attempt journal — Draft PR #43

The owner-derived captured-session adapter now writes the immutable `nd-quiz-attempt-1`
payload to a versioned `nd-quiz-journal-1` local journal **before** calling the submit
RPC. The journal partitions records by the caller's captured owner ID outside the
request payload; the RPC still derives identity only from `auth.uid()`. Access and
refresh tokens, project URL/key, client score and client correctness are never stored.

Native storage uses a per-path in-process async mutex plus an OS file lock, a
flushed same-directory temporary file and backup/restore rename. Web storage uses an IndexedDB read/modify/write
transaction, serializing concurrent tabs. Both stores bound pending attempts to 100
per owner / 500 total and reject changed payloads under an existing owner/event ID.
No pending record is evicted automatically.

The repository retains an attempt after an uncertain transport response or invalid
receipt. It removes the record only after a strictly validated server receipt and
a still-current captured session. If local acknowledgement fails after the server
has committed, replaying the same event ID/payload obtains the original server
receipt and can safely acknowledge the local record. A storage write failure blocks
RPC dispatch. `loadPendingAttempts()` exposes only the captured owner's records
inside an owner/generation-bound snapshot.

Automated coverage includes native file reopen/restart, owner isolation, exact
replay, changed-input conflict, acknowledgement, corrupt-state fail-closed,
storage failure, concurrent journal instances and interrupted-backup recovery;
Chrome runs real IndexedDB close/reopen, owner-isolation, conflict and concurrent
readwrite tests. Repository tests cover write-before-dispatch, uncertain response
retention, receipt-only acknowledgement, acknowledgement-failure replay and A/B
late-response isolation. These are local storage/adapter
tests, not hosted learner Auth, PostgREST/RLS, multi-device sync or production
acceptance.

## Manual owner-bound pending recovery — Draft PR #43

The /quiz route now exposes a manual recovery panel only while a caller supplies
a current captured ready session. It lists only that session owner's pending
records and shows the JLPT level, completion time and answer count; it never
displays event IDs, answer payloads or credentials. With no ready session the
panel is absent rather than showing a fabricated signed-out/empty account state.

A retry calls the existing captured-session repository with the original
immutable attempt object. The journal's exact owner/event/payload idempotency
check is preserved; the event ID, completion time, choice order and selections
are not regenerated. A pending record is acknowledged only after a strictly
validated server receipt and a still-current matching owner/generation. A
transient transport failure keeps the record and enables explicit retry; a
late response after account/session change cannot acknowledge it. Storage read
and retry errors are shown through fixed safe messages.

The panel is manual, not background synchronization. It does not submit under a
different account, does not create Auth, and does not turn the default null
session provider into a fake saved state. Local widget tests cover A/B partition
visibility, exact retry payload, retry after a transient failure, storage-read
failure, late-generation response and 320px/200% text. These are fixture and
same-device journal UI checks, not hosted signed-JWT/PostgREST/RLS learner
evidence or multi-device reconciliation.

The /progress route now consumes the read-only owner-history RPC and pure
current-content projection through the captured ready-session capability. The
next increment is hosted A/B and Windows process-restore acceptance, followed by
learner journey and multi-device checks. PR #37's caller-owned Auth/vault work
remains Draft pending protected hosted acceptance; no credentials were read and
no hosted workflow was dispatched.

  
## Targeted weak-point review — Draft PR #43

The Progress card passes a typed `CapturedVocabularyQuizTarget` through
GoRouter's in-memory `extra`. It binds the current owner and generation to the
item ID and level, so the target cannot be replayed after an account/session
change or copied as an arbitrary learner URL. The quiz rechecks the captured
capability before building the question, before creating/submitting an attempt,
and before accepting a receipt.

The builder selects one exact active current-content item and uses the same
four original same-level readings as distractors. A stale/retired item produces
an explicit unavailable state. A successful targeted round contains one answer
and uses the existing durable journal, idempotent RPC and receipt validation;
there is no alternate save path or client-derived score.


## Captured-session grammar quiz submission UI — Draft PR #43

The N5 `/grammar` route now uses `CapturedGrammarQuizAttemptRepository`
only when a caller injects a current `CapturedReadyQuizSession`. The app
provider remains null by default. Completing a round creates one immutable
`nd-grammar-quiz-attempt-1` snapshot with a UUIDv4 and canonical UTC instant;
the repository writes it to the separate owner-partitioned
`nd-grammar-quiz-journal-1` before calling
`submit_grammar_quiz_attempt(p_request)`. No owner ID, client score or
correctness flag is sent.

The route displays the server receipt only after strict event/level/time/count
validation and a still-current matching owner/generation. The local score is
labelled provisional. A retryable failure retains the exact attempt object,
event ID and payload. The manual pending panel lists only level, completion
time and answer count and replays the original record after a same-device
remount/restart. It does not run background sync.

A stale or changed session cannot publish saved success or retry under another
account. Fixed safe messages hide raw RPC/storage exceptions. No default Auth,
fake save success, grammar history projection, mastery, SRS or study-minute
credit is enabled. Widget fixtures and local journal tests are not hosted
signed-JWT/PostgREST/RLS learner evidence or multi-device sync.


## Captured-session grammar history adapter — Draft PR #43

CapturedGrammarQuizHistoryRepository reads the owner-derived
get_grammar_quiz_attempt_history RPC through one caller-captured
CapturedReadyQuizSession for the entire bounded read. The request sends only
level, paired cursor and page size; owner identity is derived by auth.uid().
The default session provider remains null.

The adapter preserves the exact six-digit UTC cursor, validates stable
descending (completed_at, event_id) order across pages, rejects duplicate
events/cursors and bounds a read to 100 pages / 10,000 receipts. It validates
the exact answer-result fields, four unique choice IDs and versions, target
content-version agreement, selected/correct option membership, correctness and
record totals. Late owner/generation changes discard the result. Server and
transport errors use fixed safe messages; raw messages and exception details are
not surfaced.

The adapter is not yet rendered by /progress. It does not derive mastery, mutate
SRS, award study minutes or update Daily Plan. Fixture tests are not hosted
signed-JWT/PostgREST/RLS or multi-device learner evidence.
