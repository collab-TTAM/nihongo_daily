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

## Not yet integrated

The Flutter /quiz route still does not call either receipt RPC and must not show
a saved state. There is no captured-session repository, durable client retry
journal or Progress history adapter in this increment. The /progress route
remains the honest no-history state. The new SQL history RPC is verified only by
TEST ONLY PostgreSQL roles; it is not signed-JWT/PostgREST or hosted learner
evidence. PR #37's caller-owned Auth/vault work is still a Draft component
pending protected hosted acceptance; no credentials were read and no hosted
workflow was dispatched.
