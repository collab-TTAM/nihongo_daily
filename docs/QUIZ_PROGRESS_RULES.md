# Vocabulary quiz progress projection

Rule version: `nd-quiz-recall-1`

This is a pure, owner-bound projection component for the N5 vocabulary quiz. It is not a persistence layer, server receipt API or data-backed dashboard. The `/progress` route currently shows an honest no-history state and does not consume this projection; the quiz route remains in-memory.

## Owner and event boundary

- The caller supplies `ownerId` from its captured ready account/session and passes only history records bound to that same owner. Cross-owner records fail closed.
- The owner ID is a local projection scope, not an event field or learner input. A future server request must derive the owner from the verified Supabase JWT.
- Each immutable attempt has a canonical UUID event ID, selected JLPT level, UTC completion time and answer snapshots.
- Each answer captures the original item ID, content version, exact ordered choice IDs and selected option. The model never trusts a client-supplied `isCorrect` flag.
- Replaying the exact same event ID and payload is deduplicated. Reusing that ID with different content raises a typed conflict.

## Local snapshot format

The immutable attempt has a strict, versioned JSON codec named `nd-quiz-attempt-1`. It records the event UUID, selected level, canonical UTC completion instant and each answer's item ID, content version, ordered four choice IDs and selected option. Unknown/missing fields, noncanonical timestamps, unsupported versions, duplicate items/choices, invalid selections and more than ten answers are rejected. The owner ID is intentionally not serialized; a future store must bind the snapshot to the captured ready account outside this payload.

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

The current increment supplies an immutable attempt factory, strict versioned local JSON codec and pure projection only. It does not save events, restore them after restart, synchronize devices, call Auth/Supabase, populate server receipts or feed a data-backed Progress UI. The `/progress` route is deliberately an explicit no-history state until captured-session durable attempts and server-authoritative owner history are integrated. No default save-success state is enabled.

Run:

```sh
cd apps/flutter_app
flutter test test/features/quiz/vocabulary_quiz_progress_test.dart
```

The exact PR-head GitHub Actions run must still verify formatting, analysis, the full Flutter suite, wire checks and Web/Windows builds. The component does not complete Issue #13 or any Personal Alpha release gate.


## Codec verification

The codec regression suite covers complete-round round-trip, owner omission, strict format version/field sets, canonical UTC timestamps, ordered choice integrity, selected-option membership and the one-round ten-answer limit. Run the existing command above; the full exact-head CI remains required.
