# N5 grammar quiz

The `/grammar` route provides a deterministic local recognition exercise from
the canonical N5 grammar export. The bundled
`apps/flutter_app/assets/curriculum/n5/grammar.json` file must remain
byte-for-byte equal to `data/n5/grammar.json`; the source export is not edited
by this feature.

## Question rules

- Preserve source order and the original row ID/content version.
- Show the Vietnamese meaning and ask for its Japanese grammar pattern.
- Use the target pattern plus three distinct patterns from other active rows in
  the same level. No generated or fabricated distractors.
- Rotate the correct option slot deterministically. A source with fewer than
  four eligible patterns shows an insufficient-content state.
- Duplicate active patterns or Vietnamese meanings fail closed rather than
  creating ambiguous questions.
- Accept only the first answer for the current question. Do not advance an
  unanswered or stale question.
- Feedback shows the original pattern, explanation, usage notes, common
  mistakes and Japanese/Vietnamese examples.

## Immutable attempt and server receipt boundary

The strict `nd-grammar-quiz-attempt-1` snapshot captures a completed round,
canonical UTC completion time, target item/content version, exact ordered four
choice IDs and their content versions, and the selected option. It omits owner
IDs, score and client correctness. The owner comes only from `auth.uid()`; the
additive `submit_grammar_quiz_attempt(p_request jsonb)` RPC requires the
caller's provisioned profile, validates every active same-level choice/version
and rejects duplicate patterns/meanings before deriving the score from the
target item ID.

The append-only `grammar_quiz_attempt_events` ledger is unique by
`(user_id, client_event_id)`, owner-RLS scoped and not directly writable by
authenticated or service-role clients. Exact replay returns the original receipt;
changed payload under the same owner/event ID returns `SYNC_CONFLICT`. The RPC
does not update SRS, `MASTERED`, study minutes or Daily Plan progress.

This is a server receipt boundary. The /grammar route now invokes the typed
captured-session repository only when the caller supplies a current ready-session
capability. A completed round is written to the local owner partition before RPC
dispatch and acknowledged only after a strictly validated receipt and a still
current owner/generation. Saved success displays the server receipt separately
from the provisional local score. The default session provider remains null.
The additive owner-derived read-only grammar history RPC is now available with bounded keyset pagination and server-validated answer snapshots. A captured-session read-only Flutter history adapter is now implemented; the /progress projection remains pending. Hosted JWT/PostgREST proof is not included.
N4 remains unavailable in the current core bundle and no Pro-owned N4 content
is changed.

## Scope and limits

This increment is N5-only. N4 remains explicitly unavailable and is not
substituted with N5 data. Answers for an incomplete round exist only in the
mounted in-memory round; route exit/reload discards an incomplete round.
Completed attempts are separately journaled before RPC dispatch. The server submit RPC, strict captured-session adapter and same-device durable
retry journal are integrated into the grammar route when a caller supplies a
current ready session. Without that capability the default remains local-only.
The route displays a server receipt only after strict validation and does not
award mastery, change SRS or grant study minutes/Daily Plan credit. The additive
history RPC and captured-session read-only history adapter exist, but /progress
does not yet render grammar history. Vocabulary quiz history remains separate.

The strict decoder bounds source size, entry count, fields, arrays and text;
checks UUIDs, content versions, difficulty, active flags and example shape; and
rejects unknown fields. The builder independently enforces unique active
patterns and meanings.

Run from `apps/flutter_app`:

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test test/features/quiz/grammar_quiz_test.dart
```

CI on the exact PR head remains the authoritative Flutter verification when the
cloud authoring runtime does not have the pinned SDK. This feature is not
independent linguistic review or Personal Alpha acceptance.


## Captured-session receipt adapter — Draft PR #43

`CapturedGrammarQuizAttemptRepository` submits the existing
`submit_grammar_quiz_attempt(p_request)` RPC only through a
`CapturedReadyQuizSession` supplied by the caller-owned ready-session host.
The request contains the immutable owner-free attempt only; the adapter sends
no user ID and accepts no learner-entered project URL/key or token.

Before dispatch, after the response and before publishing the receipt, the
adapter checks the captured owner/generation. It validates the exact receipt
format, event ID, level, completion instant and answer totals. RPC and transport
errors map to fixed Vietnamese messages; raw server messages and exception
details are never surfaced. The Riverpod repository provider remains null
unless a caller injects a current ready-session capability.

The adapter is paired with a separate durable queue. The grammar screen submits
and offers manual pending recovery only when a current captured session is
injected; the default session provider remains null. The read-only history
adapter is not yet rendered in /progress. Hosted learner acceptance and
mastery/SRS/study-credit integration remain separate work.


## Durable grammar-attempt journal — Draft PR #43

The nd-grammar-quiz-journal-1 queue stores immutable owner-free attempt
snapshots under a local owner partition. The owner ID is partition metadata only;
it is never added to the RPC request. The native implementation uses a separate
atomic-file namespace and the browser implementation uses a separate IndexedDB
database, so vocabulary and grammar queues cannot overwrite each other's state.

The captured-session repository now follows write-before-dispatch ordering:
enqueue the exact attempt, verify the captured generation, call the
owner-derived RPC, validate the full receipt, then acknowledge the local record.
An uncertain RPC response or local acknowledgement failure retains the same
event ID and payload for idempotent replay. A storage write failure prevents RPC
dispatch. Pending records can be read only for the captured owner/generation.

The journal is bounded to 100 pending records per owner, 500 total and 2 MiB.
Corrupt state fails closed without deleting it; exact replay is idempotent and
changed payload under the same owner/event ID conflicts. This is same-device
recovery infrastructure, not multi-device sync. The /grammar screen now exposes
manual pending recovery and receipt-only saved state when a current captured
session is supplied; the default provider remains null. No mastery, SRS,
study-minute or Daily Plan credit is created by this queue.


## Captured-session submission and manual pending recovery

When a round completes, the route captures the current caller-owned ready
session, creates one immutable owner-free attempt with a UUIDv4 and UTC
completion instant, and calls the existing repository. The repository persists
the exact event ID and payload before dispatching
`submit_grammar_quiz_attempt(p_request)`. The route displays the server-derived
receipt only while the same owner/generation remains current. A transport or
local-acknowledgement failure retains the same attempt for explicit retry; no
new event ID, timestamp, answer order or selection is generated.

The pending panel is available only for a current captured session. It lists
level, completion time and answer count, not event IDs or answer payloads. A
manual retry uses the original journal record and the same idempotent RPC. A/B
session changes fence stale results; the normal app default still has no Auth
or captured-session provider. This is same-device recovery, not background sync,
hosted learner proof, multi-device reconciliation, mastery, SRS or study-minute
credit.


## Captured-session read-only history adapter — Draft PR #43

CapturedGrammarQuizHistoryRepository calls the owner-derived
get_grammar_quiz_attempt_history RPC through one CapturedReadyQuizSession
captured for the complete read. The request contains only the level, paired
keyset cursor and bounded page size; it never sends user_id or owner_id.
The caller-provided capability owns the authenticated RPC and generation check.

The adapter preserves the exact six-digit UTC cursor text returned by SQL,
validates descending (completed_at, event_id) ordering across pages, rejects
duplicate events/cursors and caps a read at 100 pages / 10,000 records. Each
answer snapshot is checked for exact fields, four unique choices and versions,
selected/correct option membership, target content-version agreement,
correctness agreement and record-level totals. Unknown fields and malformed
snapshots fail closed. Server and transport failures use fixed safe Vietnamese
messages; raw server text and exception details are never surfaced.

grammarQuizHistoryProvider remains null when no caller supplies a current
ready-session capability. It checks the same owner/generation after the complete
read. The /progress screen has not yet been updated to render this history;
the next increment will add loading/error/empty states and a transparent grammar
recall summary without awarding mastery, SRS state or study minutes.

Run flutter test test/features/quiz/grammar_quiz_history_repository_test.dart
with the pinned Flutter SDK. These captured-session/fixture tests are not hosted
signed-JWT/PostgREST evidence or Personal Alpha learner acceptance.


## Captured-session grammar progress

The /progress route now loads grammar history independently from vocabulary
history, using the captured ready-session capability and the existing
owner-derived get_grammar_quiz_attempt_history RPC. The default session
provider remains null. Loading, retryable error, empty history and late
owner/generation invalidation are separate from the vocabulary section.

For bundled N5 grammar, the provider builds every deterministic question batch.
The projection counts a saved answer as current practice only when the target
ID, content version, exact ordered option IDs, option versions and server
answer key still match the current source. A latest matching wrong answer is
listed as a weak-point candidate using the existing original grammar pattern.
The nd-quiz-recall-1 milestone is transparent recall evidence only; it is not
mastery and never writes SRS, study minutes or Daily Plan progress.

The core bundle does not include N4 grammar content. N4 history may still be
read independently from the server and display only server-confirmed attempt,
answer and correct totals. It does not display N4 item-level practice, weak
points or recall, and it does not load, replace or modify Pro-owned N4 content.
Fixture/widget coverage is not hosted signed-JWT/PostgREST/RLS learner evidence
or multi-device synchronization.
