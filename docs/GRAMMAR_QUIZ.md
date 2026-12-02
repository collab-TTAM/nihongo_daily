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

This is a server receipt boundary only. The current `/grammar` screen remains
local-only and must not display saved success; no captured-session adapter,
history projection or hosted JWT/PostgREST proof is included in this increment.
N4 remains unavailable in the current core bundle and no Pro-owned N4 content
is changed.

## Scope and limits

This increment is N5-only. N4 remains explicitly unavailable and is not
substituted with N5 data. Answers exist only in the mounted in-memory round;
route exit/reload discards them. There is no server attempt RPC for grammar yet,
so the screen never displays a saved-success state, awards mastery, changes SRS,
or grants study minutes/Daily Plan credit. Vocabulary quiz history and its
server-backed progress projection remain separate.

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
