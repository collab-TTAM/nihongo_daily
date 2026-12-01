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
