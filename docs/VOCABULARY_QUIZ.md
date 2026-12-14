# N5 vocabulary reading quiz

## Learner route

The `/quiz` route presents deterministic vocabulary-reading rounds from the
canonical N5 export packaged with the Flutter app.

- The bundled N5 asset is a byte-for-byte copy of `data/n5/vocabulary.json`;
  repo-sanity CI checks parity so packaging cannot silently drift.
- N4 remains explicitly unavailable in this core bundle until the separate
  Pro-owned content lane is reviewed and integrated. The app never substitutes
  N5 when N4 is selected.
- Loading, safe error, manual retry, empty, insufficient-content and stale-target
  states are explicit.
- Each question asks for the canonical reading of an active Kanji-containing
  expression. All four choices are distinct readings from the same selected
  source; rounds preserve source order and contain at most ten questions.
- A current Progress weak-point card can open exactly one current-content item
  for targeted review. The route carries a typed in-memory owner/generation
  capability, not a learner-editable URL identity. Missing or retired items do
  not fall through to a general quiz.
- The first valid answer wins. Vietnamese feedback shows the original reading
  and meaning. The targeted route has an explicit return-to-progress action.

## Persistence and progress

A completed attempt is an immutable owner-free snapshot with a random UUIDv4
and canonical UTC instant. When a caller injects a current ready-session
capability, the route writes the attempt to the owner-partitioned durable journal
before calling the validated submit RPC. Saved success appears only after a
strict server receipt and a still-current captured owner/generation. Pending
attempt recovery is manual and exact-payload; uncertain responses remain queued.
The default session provider remains null and does not simulate Auth or save
success.

The `/progress` route reads only server-acknowledged history through the same
captured session. It projects answers onto the exact current content version and
ordered choices, lists items whose latest validated answer is incorrect, and
shows a transparent recall milestone (three correct observations at least
24 hours apart). Weak-point cards open the targeted flow described above.

## Deliberate limits

The recall milestone is not certified mastery, SRS `MASTERED`, study credit,
Daily Plan minutes or a Progress write. Quiz attempts do not mutate SRS or study
sessions. The core bundle still contains only the original N5 seed; it has not
received independent teacher/native-speaker review and does not claim complete
JLPT coverage. Missing audio remains outside this quiz. Local journal, SQL role
fixtures and injected RPC tests are not hosted JWT/PostgREST/RLS learner evidence
or multi-device sync proof.

## Verification

From `apps/flutter_app`:

    flutter test test/features/quiz/vocabulary_quiz_test.dart
    flutter test test/features/quiz/vocabulary_quiz_screen_test.dart
    flutter test test/features/quiz/progress_screen_test.dart

The pinned-SDK formatter, analyzer, full Flutter suite, Chrome IndexedDB tests,
SRS/Kanji wire checks and Web/Windows release builds remain required on the exact
PR head. Independent linguistic review, hosted learner acceptance and Personal
Alpha release gates remain separate.
