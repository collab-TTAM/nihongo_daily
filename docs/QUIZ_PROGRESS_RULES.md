# Vocabulary quiz progress projection

Rule version: `nd-quiz-recall-1`

This is a pure, owner-bound projection component for the vocabulary quiz.
The validated append-only server receipt, read-only owner-history RPC and
captured-session Dart adapter now exist. The /quiz route submits a completed
round only when a caller injects a current ready-session capability; the app
default remains null and never simulates Auth or save success. The /progress
route now consumes the same captured-session history adapter and this projection
when a caller supplies a current ready session.

## Owner and event boundary

- The caller supplies `ownerId` from its captured ready account/session and passes only history records bound to that same owner. Cross-owner records fail closed.
- The owner ID is a local projection scope, not an event field or learner input. A future server request must derive the owner from the verified Supabase JWT.
- Each immutable attempt has a canonical UUID event ID, selected JLPT level, UTC completion time and answer snapshots.
- Each answer captures the original item ID, content version, exact ordered choice IDs and selected option. The model never trusts a client-supplied `isCorrect` flag.
- Replaying the exact same event ID and payload is deduplicated. Reusing that ID with different content raises a typed conflict.

## Local snapshot format

The immutable attempt has a strict, versioned JSON codec named `nd-quiz-attempt-1`. It records the event UUID, selected level, canonical UTC completion instant and each answer's item ID, content version, ordered four choice IDs and selected option. Unknown/missing fields, noncanonical timestamps, unsupported versions, duplicate items/choices, invalid selections and more than ten answers are rejected. The owner ID is intentionally not serialized; the captured ready-session repository binds it to the verified account outside this payload.

The codec is only a deterministic serialization boundary. It does not write a file, database, browser store or server receipt, and does not enable a save-success state.

## Current-content matching

An answer contributes only when its item ID, content version and exact ordered choice IDs match the current question. Older content versions and changed choice order remain historical but do not change current-item counters. Correctness is recomputed from the current question's answer key.

- **Attempt count** is the number of unique events for the selected level.
- **Answer/correct counts** include only answers matching current content.
- **Practiced** means at least one matching current-content answer exists.
- **Needs review** means the latest matching answer for that item is incorrect; the list is ordered by accumulated incorrect answers, recency and stable item ID.
- **Unpracticed** means a current quiz item has no matching answer history.

## Local spaced-recall milestone

The previously reviewed `nd-quiz-recall-1` engineering rule is deliberately modest and transparent; it is not an empirically validated learning threshold or certified mastery.

1. The first correct observation counts as one.
2. Another correct observation counts only after at least 24 elapsed hours since the last counted correct. A rapid correct answer does not move that anchor.
3. Three counted correct observations are required; therefore the third cannot occur earlier than 48 hours after the first.
4. Any matching wrong answer resets the count and anchor, including a wrong answer at the same instant.
5. Events are ordered by UTC completion time and then lexicographic event UUID so equal-time observations are deterministic.

The milestone is named recall evidence, not mastery. It never writes SRS `MASTERED`, study minutes, Daily Plan progress or server counters.

## Limits and verification

The Flutter increment supplies an immutable attempt factory, strict local JSON
codec, pure current-content projection, captured-session submit/history adapter,
N5 quiz submit UI and owner-partitioned durable same-device pending journal.
A completed round is sent only when a caller injects a current ready-session
capability; the app default remains null. The server receipt is validated before
the UI acknowledges a saved result. A retryable failure retains the same event
ID and payload for manual recovery; process-restart persistence is covered by
the local journal tests, not by hosted Auth or multi-device sync.

The `/progress` route consumes the read-only owner-history RPC only through the
same current captured-session capability. It builds all deterministic quiz
batches before matching server-validated answers to current item ID, content
version, ordered choices and answer key. Late or changed generations do not
publish captured history. No default Auth or save-success simulation is enabled;
recall evidence is not mastery and does not grant SRS, study-minute or Daily
Plan credit.

Run:

```sh
cd apps/flutter_app
flutter test test/features/quiz/vocabulary_quiz_progress_test.dart
```

The exact PR-head GitHub Actions run must still verify formatting, analysis, the full Flutter suite, wire checks and Web/Windows builds. The component does not complete Issue #13 or any Personal Alpha release gate.


## Codec verification

The codec regression suite covers complete-round round-trip, owner omission, strict format version/field sets, canonical UTC timestamps, ordered choice integrity, selected-option membership and the one-round ten-answer limit. Run the existing command above; the full exact-head CI remains required.


## Server attempt receipt boundary — nd-quiz-attempt-result-1

The additive submit_vocabulary_quiz_attempt RPC now accepts the exact owner-free
nd-quiz-attempt-1 snapshot. It derives user ownership from auth.uid(), requires an
owned profile, validates one to ten unique items, active same-level/current-version
Kanji-containing vocabulary and four distinct canonical reading choices that
exist in the published level. It derives correctness from the database reading;
the client cannot submit score or is_correct fields.

The append-only event receipt is unique by (user_id, client_event_id). An exact
replay returns the original response before current-content checks, including
after content retirement. Reusing an event ID with changed content returns
SYNC_CONFLICT. The response contains integer correct_count and answer_count only.
No SRS counters, MASTERED state, study minutes or Daily Plan fields are updated.

The /quiz screen now uses the captured-session adapter for completed N5 rounds
when a caller supplies a current session capability. The default provider stays
null, so the normal preview remains unsaved and cannot claim a receipt. A
retryable failure retains the same immutable event ID/payload only while the
route remains mounted; there is no durable client queue or process-restart
recovery. The /progress route now loads the read-only owner-history RPC through the
captured ready-session capability. It builds every deterministic quiz batch from
the current bundled source (not only the first ten questions), then projects only
server-validated answers whose item ID, content version, ordered choices and
current answer key still match. Loading, retryable error, empty history, changed
session and unavailable-content states are explicit and redacted. The default
session provider remains null; no Auth or save-success simulation is enabled.
The current core bundle contains N5 quiz material only; N4 remains explicitly
unavailable until its Pro-owned content is reviewed and integrated. SQL role
fixtures/native PostgreSQL concurrency and fixture session callbacks are not
signed-JWT or hosted Supabase learner evidence.


## Durable attempt queue boundary

The immutable `nd-quiz-attempt-1` snapshot is now stored in a separate
`nd-quiz-journal-1` owner-partitioned local queue before the captured-session
submit RPC. Native file transactions and browser IndexedDB transactions preserve
the exact event ID and request payload across route/process restart. Acknowledgement
occurs only after a valid server receipt; uncertain responses remain pending.
The owner ID is local partition metadata, never a request field or learner input.
This queue is not multi-device sync and does not grant mastery/SRS credit.
The /quiz route exposes manual same-device pending recovery, while /progress
reads server-confirmed history; neither proves hosted A/B or multi-device sync.


## Captured-session Progress dashboard

- `/progress` watches only `capturedReadyQuizSessionProvider`. A null or stale
  capability produces a sign-in/readiness notice and no history RPC.
- For a ready session, the provider loads the selected level's current quiz
  source and builds all deterministic ten-question batches. This ensures items
  beyond the first round can still match historical answers.
- `loadAllHistory(level)` performs the existing bounded keyset read. The RPC
  receives level/cursor/limit only; it derives the owner from `auth.uid()`.
  The adapter binds the returned records to the captured owner/generation.
  Late responses or a changed generation are never published.
- The Vietnamese dashboard separates saved attempt count from answers that
  still match current content, current items practiced, latest-answer review
  candidates and the transparent `nd-quiz-recall-1` milestone.
- Recall evidence is not mastery. It never changes SRS, study minutes or Daily
  Plan progress. The current /progress screen does not issue an N4 vocabulary
  history read when N4 vocabulary content is unavailable. The separate grammar
  history adapter can read N4 receipts when explicitly requested without
  requiring or changing Pro-owned N4 content; /progress does not yet call it.
- Widget regressions cover no-session behavior, full multi-batch matching,
  N4-unavailable behavior, redacted retry and a late response after account
  change. These tests are component evidence, not hosted learner acceptance.

Run:

```sh
cd apps/flutter_app
flutter test test/features/quiz/progress_screen_test.dart
```

  
## Targeted weak-point review

A current-content `needsReview` card may open a one-question quiz for that exact
item. The navigation carries a typed in-memory `CapturedVocabularyQuizTarget`
containing the captured owner, generation, level and item ID plus a predicate
bound to the Progress snapshot; no owner or item ID is placed in a learner-editable
URL. The quiz screen rechecks that capability against the current ready session
before loading, before submitting and before accepting a late receipt. A session
change returns an explicit state and never transfers the target to another
account.

The builder re-resolves the item against the selected level's current active
source and reuses only the same four distinct original readings as the normal
quiz. An inactive, retired or missing target returns `targetUnavailable`; it
never substitutes a neighboring item or another JLPT level. A completed targeted
round is an ordinary immutable one-answer attempt, written to the existing
owner-partitioned journal before the captured RPC and acknowledged only after a
validated current-generation receipt. It adds no mastery, SRS, study-minute or
Daily Plan credit.


## Grammar history adapter — read-only, not yet projected

The additive grammar history adapter is independent of the bundled grammar
content. grammarQuizHistoryProvider watches only
capturedReadyQuizSessionProvider and remains null when the app has no caller-
supplied ready-session capability. For an explicit N5 or N4 request,
CapturedGrammarQuizHistoryRepository uses the captured owner's authenticated
RPC, paired microsecond keyset cursor and bounded pagination. It rejects stale
generations, malformed answer snapshots and duplicate/out-of-order pages.

The current /progress screen remains the vocabulary recall dashboard and does
not yet render grammar history. A later UI increment must add separate
loading/error/empty states and a transparent grammar recall summary; it must not
call recall mastery, write SRS state or grant study minutes/Daily Plan credit.
This adapter and its fixture tests are not hosted learner or multi-device proof.


## Grammar history and recall projection

The captured-session grammar history provider now feeds /progress independently
from the vocabulary history provider. For N5, it loads the complete bundled
grammar source and builds all deterministic batches before matching history.
Only an answer with the same item ID, content version, exact ordered option IDs,
option versions and server correct option contributes to current-content
counters or recall evidence. Latest matching wrong answers become weak-point
candidates tied to existing original grammar patterns.

The projection also retains server-confirmed attempt/answer/correct totals. When
N4 grammar content is unavailable in the core bundle, /progress displays those
aggregate totals only; it does not claim current-content matching or recall and
does not substitute or edit Pro-owned N4 material. Loading, retryable errors,
empty history and captured-generation changes are handled independently from
vocabulary history. The default captured-session provider remains null.

Grammar recall uses the same nd-quiz-recall-1 three-correct-observations /
24-hour-gap rule. It is descriptive recall evidence, not mastery, SRS, study
minutes or Daily Plan credit. Widget/domain fixtures are not hosted learner or
multi-device acceptance.
