## Latest CI follow-up — PR #43 — 2026-12-02T21:28Z

- Parent/exact-head run [46973789010](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46973789010), attempt 1, targets `138059f7cf9108df8d681442184bd87e55b635b9`. `repo-sanity` and `ai-boundary` passed; `database` and `flutter` failed; `windows` remained in progress at last observation.
- Database failure at `supabase/tests/grammar_quiz_attempts.sql:96`: owner B has two distinct valid event receipts (`owner-b` and `owner-b-second`), so the B-only isolation count is two. Corrected the fixture assertion/message only; ownership, RPC, RLS and grants are unchanged.
- Flutter's pinned Dart 3.35.4 formatter reported only `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart` changed after the syntax fix. Applied that exact formatter output, without retaining the formatter summary line.
- The in-progress Windows job may be cancelled by the next push; no result is inferred. This runtime has no local Flutter/Dart/PostgreSQL SDK; no local format/analyze/test/build pass is claimed. New exact-head Actions is required.
- PR #43 stays Draft; Issue #13 stays open. No N4/Pro scope, Auth/default provider, schema/RLS, hosted secret, production or release gate changed. Next: inspect every latest-attempt job/step on the new exact head.

---

## Latest exact-head CI repair — PR #43 — 2026-12-02T21:15Z

- Branch `automation/issue-13-n5-vocabulary-quiz`; parent/exact failed CI head `e434da3edde73cd9dec287fa7c83a6a5358d064d`; base `main` `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. [Actions run 46940668066](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46940668066), attempt 1, targets this exact head and completed with `repo-sanity` and `ai-boundary` SUCCESS, and `database`, `flutter`, `windows` FAILURE.
- Database log identifies `supabase/tests/grammar_quiz_attempts.sql:78`: owner A submits a second distinct valid event after exact replay, so the correct isolated event count is two, not one. The assertion and message now reflect the existing fixture; RPC, migration, RLS and privileges are unchanged.
- Flutter/Windows logs identify an accidental formatter diagnostic appended as source line 299 of `pending_grammar_quiz_attempts_panel.dart`; it is removed. The pinned Dart 3.35.4 formatter also reported seven existing Dart files requiring its exact output; those seven outputs are applied. The same formatter log found a malformed `GrammarQuizBuilder` group callback in `grammar_quiz_test.dart`; it is corrected to a callback, not a set literal.
- Changed paths: `supabase/tests/grammar_quiz_attempts.sql`; `apps/flutter_app/lib/features/quiz/presentation/pending_grammar_quiz_attempts_panel.dart`; `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`; seven formatter-reported Dart paths; and this status file. No N4/Pro-owned content, manifest, data README or content-test paths are touched.
- This cloud authoring runtime has no pinned Flutter/Dart/PostgreSQL SDK; no local format/analyze/test/build is claimed. Run 46940668066 is the pre-fix failing evidence, not a pass. A new exact-head Actions attempt is required before accepting this repair.
- PR #43 remains Draft and Issue #13 remains open. No merge, Auth/default-provider change, RPC/schema/RLS change, hosted secret use, deployment, mastery/SRS/study-credit promotion or Personal Alpha release is claimed. Next: inspect all jobs and steps on the new exact PR head; continue hosted A/B, Windows restore, sync and learner acceptance separately.

---

## Grammar quiz read-only history RPC — 2026-12-02T16:36Z

- PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; source commit `ffd8e8b47ced9e728305ba64890aac8c7f705b3d`; base `main` `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added additive migration `supabase/migrations/20261202163600_grammar_quiz_attempt_history.sql` with owner-derived `get_grammar_quiz_attempt_history`: authenticated `auth.uid()` + owned-profile check, N5/N4 validation, paired receipt-owned cursor, page size 1–100, descending timestamp/event keyset order, immutable server-validated answer snapshots only, fixed errors, empty search path, explicit owner predicate and EXECUTE only for `authenticated`.
- Extended `supabase/tests/grammar_quiz_attempts.sql` for A/B isolation, equal-time stable tie order, two-page cursor traversal, foreign cursor rejection, invalid level/limit/partial cursor, missing Auth/profile, answer snapshot allowlist and authenticated-only execute. No table grants, RLS, append-only trigger, submit RPC, SRS, mastery or study-minute mutation changed.
- Updated `docs/API_CONTRACTS.md`, `docs/GRAMMAR_QUIZ.md`, `supabase/README.md` and `qa/matrix.json`; added automated case `grammar-quiz-history-rpc`.
- Source commit tree audit: 247 → 248 untruncated entries; exactly one new migration path, no removals or mode/type changes, all unmodified blobs byte-identical. Six intended blobs changed.
- Exact-head Actions has not yet returned a workflow run for source commit `ffd8e8b47ced9e728305ba64890aac8c7f705b3d` at the last observation. The cloud authoring runtime has no PostgreSQL 17 or pinned Flutter/Dart SDK; no local SQL/Flutter execution or hosted learner proof is claimed. The new database test must pass on exact-head CI before this increment is accepted.
- Remaining: Flutter captured-session history adapter and Progress projection; hosted signed-JWT/PostgREST/RLS A/B; independent linguistic review; physical multi-device sync; mastery/SRS/study-credit remain intentionally separate. PR #43 stays Draft and Issue #13 stays open.
- Next: inspect every exact-head CI job/step; fix only observed failures. If green, implement the captured-session grammar history adapter and Progress projection without promoting quiz recall to certified mastery.


## Latest handoff — Grammar Quiz durable attempt journal — 2026-12-02T11:36Z

- PR: https://github.com/collab-TTAM/nihongo_daily/pull/43
- Branch: automation/issue-13-n5-vocabulary-quiz
- Source HEAD at this checkpoint: 0debacbb93abb9d0965df2f2e4044aaf65c6a9a7
- Scope: separate owner-partitioned nd-grammar-quiz-journal-1, native atomic-file namespace and browser IndexedDB database, immutable write-before-RPC, captured-generation recheck, strict receipt-only acknowledgement, pending snapshot and exact replay.
- Key source commits: 3a9869d68fde6949de5a03221364af2fb98aff84 (journal/repository implementation), 1f1fe2ae141e76910282526cbbbaca6d1cd9fb41 (grammar-specific storage error mapping and documentation), bf59a4238889a77eff2e8ba4bcb707aff77eb65e (native adapter reconstruction), 54e6d5bac5c680b5464cc5ee180308d0c2f229a7 (formatter cleanup), 0debacbb93abb9d0965df2f2e4044aaf65c6a9a7 (final grammar journal formatting).
- Changed implementation paths: apps/flutter_app/lib/features/quiz/data/grammar_quiz_attempt_journal.dart; grammar_quiz_attempt_journal_factory.dart; grammar_quiz_attempt_repository.dart; vocabulary_quiz_attempt_journal_io.dart; vocabulary_quiz_attempt_journal_web.dart; vocabulary_quiz_attempt_journal_stub.dart; application/grammar_quiz_provider.dart.
- Added/extended tests: grammar_quiz_attempt_journal_io_test.dart (reopen, owner isolation, exact replay/conflict, concurrent transactions, corrupt state and storage failure); grammar_quiz_attempt_repository_test.dart (write-before-RPC, storage failure blocks RPC, uncertain response replay, acknowledgement failure and owner/generation snapshots); vocabulary_quiz_attempt_journal_web_test_impl.dart (IndexedDB reopen/owner isolation and replay/concurrency).
- QA inventory: grammar-quiz-attempt-journal added as an automated baseline; grammar adapter limitation updated.
- CI history: 46869752548 exposed an unterminated native adapter string; 46870231139 exposed formatter-log text accidentally appended during an earlier extraction; 46870610098 then identified one remaining formatter-only change in grammar_quiz_attempt_journal.dart. These were repaired in subsequent commits. No success is claimed for those intermediate heads. At the time of this checkpoint, no Actions run had yet been returned for exact HEAD 0debacbb93abb9d0965df2f2e4044aaf65c6a9a7; final formatter/analyze/test/build evidence remains pending.
- Product boundary: the /grammar screen remains local-only; the new pending snapshot is not yet wired to a recovery UI. No history projection, hosted signed-JWT/PostgREST proof, mastery, SRS, study credit or multi-device sync. Default captured-session provider remains null. No Auth/RPC/schema/RLS/production/N4/Pro-owned content changes.
- Next action: verify the latest exact-HEAD workflow in full. If all required jobs pass, wire the grammar screen to captured-session submission and manual pending recovery while keeping receipt-only success. If a job fails, use its exact diagnostic before changing code.

---

# PROJECT STATUS

## Latest handoff — PR #43 captured-session grammar receipt adapter — 2026-12-02T06:25Z

- Core run \`core-20261202T0607Z-pr43-grammar-captured-receipt-adapter\` is RELEASED. Branch \`automation/issue-13-n5-vocabulary-quiz\`; base main \`61604bc21da64a0dd94dbb97ba3c4b1d035430a6\`; source commit \`18034a679f940c62ffa7c8737299c3bb417ebd8a\`, parent \`6d0dc9775d402a8c5326e8c216f0acea1c1614c5\`.
- Added \`CapturedGrammarQuizAttemptRepository\` for the existing owner-derived \`submit_grammar_quiz_attempt(p_request)\` RPC. It accepts only a caller-captured \`CapturedReadyQuizSession\`, sends no client owner ID, validates exact receipt format/event/level/completion/answer totals, and checks owner/generation before dispatch, after response and before receipt publication. Fixed safe Vietnamese errors do not echo raw server or transport details.
- Added a Riverpod repository provider that remains null without a caller-injected current ready session. Added six tests for captured RPC shape, pre-dispatch stale session, late response after account replacement, receipt mismatch, redacted server/transport errors and default-null behavior.
- Changed source/docs paths: \`apps/flutter_app/lib/features/quiz/data/grammar_quiz_attempt_repository.dart\` (new), \`apps/flutter_app/test/features/quiz/grammar_quiz_attempt_repository_test.dart\` (new), \`apps/flutter_app/lib/features/quiz/application/grammar_quiz_provider.dart\`, \`docs/GRAMMAR_QUIZ.md\`, \`qa/matrix.json\`, and this status file.
- Recursive tree audit before source commit: 241 entries / 177 blobs. After source commit: 243 entries / 179 blobs; exactly two new Dart paths, zero removals, exactly three existing blobs changed (provider, grammar doc, QA matrix), 174 unchanged blobs preserved, and no path mode/type changes. \`create_tree\` used exact base tree \`3f3dfdd35a2a04e79690def5b02ddf85a3a0da44\`; source commit has one parent; \`update_ref(force=false, expected_sha=6d0dc9775d402a8c5326e8c216f0acea1c1614c5)\` succeeded and branch/tree readback matched.
- Exact-head Actions [46823961023](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46823961023), attempt 1, targets source commit \`18034a679f940c62ffa7c8737299c3bb417ebd8a\`. At 06:25Z: database 8/8, AI boundary 12/12 and repo-sanity 14/14 SUCCESS; Flutter formatter was still IN_PROGRESS and Windows Flutter setup was still IN_PROGRESS. Pending steps/jobs are not passes. This cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed.
- Limits are intentional: the grammar screen remains local-only and does not call the adapter or show saved success. No durable grammar retry journal, history RPC/projection, hosted signed-JWT/PostgREST proof, mastery, SRS or study-minute credit is claimed. Default Auth/save-success behavior is unchanged. N4/Pro-owned content and data paths are untouched.
- Next: inspect all jobs/steps on the final exact status-updated HEAD; fix only observed failures. Then separately wire the grammar screen with a durable retry/recovery path. Keep PR #43 Draft and Issue #13 open until full acceptance and Personal Alpha gates are met.


Current release target: Personal Alpha
Overall status: IN_PROGRESS — starter baselines #1–#8 merged; real learner flows, N5/N4 expansion and live integrations remain outstanding.

| Milestone | Status | Owner / prerequisite |
| --- | --- | --- |
| Architecture baseline | MERGED via PR #10; #1 completed | Lead |
| Flutter skeleton | MERGED via PR #19; #2 completed | #2 Flutter |
| Supabase schema/auth | MERGED via PR #21; live Auth tracked in #20 | #3 Backend |
| SRS engine | MERGED via PR #24; pure nd-srs-1; live RPC #22 | #4 Learning |
| Kanji writing engine | MERGED via PR #29; capture/synthetic core; real assets #16 | #6 Kanji |
| AI tutor | MERGED via PR #32; runtime bridge #31 / live providers #17 | #7 AI |
| N5/N4 content pipeline | N5 seed MERGED via PR #27; expansion #26 / N4 #14 | #5 completed |
| QA/security baseline | MERGED via PR #35; #8 inventory completed | #18 integrated release still pending |

## Historical handoff — Issue #1, 2026-10-13

- Completed: resolved rating/units/date/retry/ownership ambiguities; 37 named schema definitions, eight endpoint bindings, 20 fixtures, validator and 15 regression tests; dependency and merge order documented.
- Remaining: Flutter #2, database/RLS #3, SRS #4, curriculum #5 and remaining Personal Alpha modules.
- Changed files: contracts/v0.1/*, contracts/validate.py, contracts/test_contracts.py, contracts/requirements.txt, API_CONTRACTS, DATABASE_SCHEMA, ARCHITECTURE, CONTRACT_BASELINE, this status, README, CI workflow.
- API changes: typed definitions for eight already-planned operations; RPC/Edge boundaries, safe errors, bounded outputs and scoped retries.
- Database changes: specification only; user-scoped review uniqueness/original-result receipts, conversation receipts, parent-message ownership, integrity and validated write requirements. No migration applied.
- Known issues: no Flutter app or live service; fixture validation does not test deployed RLS/providers. Audio streaming/upload contract remains later work.
- Tests: local validator passed all 20 fixtures and all 15 regression tests passed. PR/current-head CI is the integration gate; see #1/its PR for evidence.
- Next task: #2 Flutter shell after #1 integration, without external credentials.
- Blockers/decisions: none for #2; live Supabase/AI/voice configuration is addressed when integration is implemented.

Personal Alpha gaps are queued as #11–#18; see CONTRACT_BASELINE for the map. Issue #16 provides real Kanji reference assets, while #6 can start synthetic primitives after #2.

## Latest handoff — Issue #2 / PR #19, 2026-10-13

- Branch: automation/issue-2-flutter-shell; base main 33f31a8 (PR #10).
- Implemented: Vietnamese Material 3 adaptive shell, GoRouter module discovery and
  unavailable pages, Riverpod-injected typed demo repository, session-only N5/N4
  and theme settings, loading/error/retry/empty handling, regression tests.
- Changed files: apps/flutter_app, README, CI workflow, .gitignore, this status.
- API/database changes: none; demo allocation does not implement get_daily_plan.
- Checks: contract validator passed 20 fixtures; 15 contract regression tests passed.
  Flutter format and analyze passed (no issues); 22 Flutter tests passed, including
  200% text on 320/375px layouts after fixing the theme dropdown overflow. Web
  release build succeeded locally again with the final dependency lock, including
  the optional Cupertino icon font. Local source matches the uploaded tree
  2554e82a1b6e5c8f787fba350bbfe8e734022bfa (code head 20e3088 before this status update).
  Exact-head CI and Windows build evidence are tracked in
  https://github.com/collab-TTAM/nihongo_daily/pull/19/checks; repo-sanity, flutter
  (format/analyze/22 tests/web build), and windows (release build) must all pass
  before integration. Artifacts: flutter-web-preview and flutter-windows-preview.
  CI run 38407859810 passed repo-sanity and all Flutter checks, but Windows failed
  because windows-latest supplied VS 2026 and Flutter 3.35 selected the fallback
  VS 2019 CMake generator. The Windows job is now pinned to windows-2022 / VS 2022;
  no checks were removed. Current-head rerun remains the integration gate.
  Direct browser smoke was not observed:
  the local headless Chrome process crashed before the app could load.
- Known limitations: real content, auth, storage, sync, SRS, scoring, progress,
  providers and voice remain unimplemented; preview routes state this explicitly.
- Next: integrate #2 only after separate review and current-head CI; then #3
  Supabase schema/RLS. #4 can use the Dart package after #2 merge.
- Blockers: none requiring user input. Native Windows launch, iOS runner,
  signing and device validation remain later work.

## Integrated handoff — Issue #3 / PR #21, 2026-10-13

- Merged: PR #21 (https://github.com/collab-TTAM/nihongo_daily/pull/21) as
  4dd5e134ec2bfdc93bac97ed796ba882c9e98af6; #3 completed. Shared contracts #1 and
  Flutter preview #2 are also integrated; earlier handoffs above are historical.
- Delivered: additive 22-table migration; owner/parent-message RLS; explicit
  table/column grants; allowlisted own-profile settings; backend-only scenario
  context; immutable review requests/original responses; typed curriculum FKs;
  normalized relationship FKs, indexes and checked receipt state.
- Evidence: separately reviewed head 240ef15190dbaa3ffc191cf212dba7a8c262e686.
  CI https://github.com/collab-TTAM/nihongo_daily/actions/runs/38421789675 succeeded:
  repo-sanity (20 contract fixtures, 15 tests), database (250 SQL assertions plus
  two native concurrent sessions committing exactly one event), flutter
  (format/analyze/22 tests/web release build), windows (release build).
- Local checks: the migration/SQL suite passed on PostgreSQL 18.6 via PGlite 0.5.9;
  contract fixtures/tests, bash syntax, Python compilation and whitespace passed.
  Native PostgreSQL 17 evidence comes from CI, not this local environment.
- Review fixes: canonicalize Asia/Saigon to Asia/Ho_Chi_Minh with UTC+7 conversion
  checks; use FOR SHARE for active-content validation; revoke inherited service-role
  TRUNCATE; verify restrictive FK rejection and unchanged curriculum/history across
  observed native PG17/local PG18 error codes. No security/test gates removed.
- Not delivered: hosted Supabase/PostgREST/Auth, public submit_review, account
  lifecycle, real providers, offline sync or production deployment. Storage replay
  is not a functioning review endpoint, and the UI remains a labeled demo.
- Follow-ups: #20 real Auth/session lifecycle; #22 authenticated atomic review RPC
  after #4 pure scheduler; #7 provider-neutral validated interfaces; #17 live
  AI/voice. Read supabase/README.md for storage/export mapping and safe test setup.
- Next task: #4 deterministic pure Dart SRS on automation/issue-4-srs-core, then
  #5 original N5 content according to dependency order. #4 needs no live secrets.
  Main stays IN_PROGRESS toward Personal Alpha; no release completion claimed.

## Integrated handoff — Issue #4 / PR #24, 2026-10-13

- Merged: https://github.com/collab-TTAM/nihongo_daily/pull/24 as
  d4ed337dc8a5bcce46bc830e0e10528b8bd04e56; #4 completed as a pure scheduler.
- Delivered: immutable Dart card/request projections, nd-srs-1 rating/transition
  rules, bounded learning/relearning/early/overdue intervals, capped review growth,
  validated counters/difficulty and deterministic UTC duration arithmetic.
- Evidence: reviewed head 7e656d445bbca00216f601fc203f14f923068b03; all jobs succeeded at
  https://github.com/collab-TTAM/nihongo_daily/actions/runs/38426443750:
  repo-sanity (20 baseline fixtures/17 regression tests), database (retained SQL/RLS
  and native race), Flutter (format/analyze without issues, full unit suite,
  26 policy cases and actual Dart output/schema validation, web release build),
  Windows (release build). Separate source and verifier lint-fix reviews recorded.
- Local evidence: raw pure-Dart execution and actual-output validation of all 26
  cases, domain/tool analysis, formatting, 17 Python tests and whitespace/syntax.
  Full Flutter package resolution was unavailable locally; full unit/build evidence
  comes from CI. No browser/native interactive smoke or hosted integration claim.
- Shared fields/enums are unchanged. docs/SRS_ALGORITHM.md specifies the heuristic,
  rounding and #22 backend parity/auth/locking/replay requirements. Versioned
  golden cases are contracts/srs/v1/golden.json. No calibrated memory prediction.
- Not integrated: SRS UI study flow, public submit_review, stored receipt replay,
  auth or durable offline persistence. #22/#15/#20 retain these responsibilities.
  MASTERED remains reserved; memory stability/retrievability are not estimated.
- Next task: #5 original schema-valid N5 seed content. #22 can now port the pure
  scheduler with authoritative transaction tests; #11's #2/#3/#4 dependencies are
  satisfied. Live configuration does not block original content work.
- Personal Alpha remains IN_PROGRESS with curriculum, study screens, real auth,
  sync, Kanji, AI/voice and integrated release evidence still outstanding.

## Development handoff — Issue #5, 2026-10-13 UTC

- Branch automation/issue-5-n5-seed, base main 73c1dc8. Original editorial N5
  seed: 24 vocabulary, 8 Kanji, 10 grammar and 44 embedded example entries.
  Stable IDs, version/count/scope manifest, Vietnamese explanations and readings.
- Added strict offline export gate and 17 mutation/regression tests; CI runs the
  gate and all existing tests. Wire models, Flutter source and database unchanged.
- Local: content/schema/count/reference validation passed; 20 baseline fixtures
  and all 34 Python tests passed; Python compile/whitespace passed. Eight stroke
  counts cross-checked against pinned KanjiVG metadata; assets not redistributed.
- Flutter SDK/native PostgreSQL are absent locally. Existing full Flutter format,
  analyze/tests/SRS output validation, web/Windows builds and SQL/race checks must
  pass in CI for the PR's exact head before integration; no such result claimed yet.
- Not full N5/N4 curriculum; no audio, reference strokes, importer, hosted service
  or UI integration. Linguistic correspondence manually reviewed by the worker;
  independent teacher review is not observed. Details/provenance in data/README.md.
- Resume this PR first, then #6 Kanji capture/synthetic primitives. #26 tracks N5 expansion; #14 can extend
  the content gate with N4; #12 consumes original exports; #16 provides real assets.
  Personal Alpha remains IN_PROGRESS; no new user action is needed for #6.

- Separate review fix: reject duplicate JSON object members and fullwidth romaji
  readings; two mutation regressions added. No validation/security gate weakened.

## Integrated handoff — Issue #5 / PR #27, 2026-10-13 UTC

- Merged PR #27 as d5afac06f129f1c9ae899bd3827b24dfc89ae8d6; #5 completed.
  Separately reviewed exact head d1756a389895e7910d0fe6ff20b8d684006558fb.
- Original seed: 24 vocabulary, 8 Kanji, 10 grammar and 44 embedded examples with
  kana readings/Vietnamese text; stable IDs and honest scope/count/asset manifest.
  Pinned metadata provenance and linguistic notes are in data/README.md.
- Evidence: https://github.com/collab-TTAM/nihongo_daily/actions/runs/38443120630
  completed successfully; repo-sanity, database, flutter and windows all passed.
  repo-sanity validates the exports, 20 baseline fixtures and 34 Python regressions.
  Flutter retained format/analyze/full tests, 26 SRS policy cases and actual-wire
  schema checks/web release build; Windows release and SQL/RLS/native race passed.
- Local checks: 34 Python tests, content/contracts, Python compile, manifest schema,
  forbidden-file and whitespace checks. Local Flutter/native PostgreSQL unavailable;
  their evidence is CI, not local execution. Remote uploaded tree matched reviewed
  local files. No interactive browser/native or hosted service validation claimed.
- Review fixes: duplicate JSON object members and fullwidth romaji are rejected.
  No frozen wire schema, RLS, migration, Flutter or provider change.
- Limits: small editorial seed, not complete N5/N4 support. No audio/stroke geometry,
  importer or content UI integration; independent teacher review not observed.
  #26 tracks N5 scope/expansion, #14 N4, #12 study and #16 real reference assets.
- Next: #6 Kanji capture/normalization and synthetic scoring primitives, with #2
  and #1 already merged. No external credential blocks this work. Resume any open
  evidence PR first. Personal Alpha remains IN_PROGRESS with live integration,
  broader curriculum, offline/sync and release acceptance still outstanding.


## Development handoff — Issue #6, 2026-10-13 UTC

- Fresh main 8559956 includes merged #5 evidence PR #28; no open PR on claim.
  Branch automation/issue-6-kanji-capture, one sequential worker.
- Added pure immutable normalized models, bounded single-pointer capture, undo/
  clear, square mouse/touch/stylus prototype and synthetic-only geometric scores.
  Real grading is explicitly unavailable; no canonical assets or persisted progress.
- Local SDK exists but Flutter dependency bootstrap cannot complete in this
  environment. Raw Dart capture/scorer verifier passed and emitted two actual
  schema-valid requests; full Flutter analyze/tests/build and database/Windows
  checks require observed exact-head CI before integration.
- Added domain/widget regressions and actual-wire CI gate; no dependencies or
  frozen contracts/auth/RLS changed. docs/KANJI_CAPTURE.md records heuristic/limits.
- Resume this PR and CI first; after integration next worker task is #7 validated
  AI interfaces. #16 still gates real stroke assets/grading. Personal Alpha remains
  IN_PROGRESS; no hosted/backend/recognition/real-grade claim.

- Separate review fix: enforce event-time monotonicity even for coalesced stationary
  samples; added targeted regression. Added spacing for readable canvas guidance.


## Integrated handoff — Issue #6 / PR #29, 2026-10-13 UTC

- Merged PR #29 as 9d66f36123e5a2a958cf4a1c1b2177bbf5a46494; #6 completed.
  Separately reviewed/tested head 2743ed2e0388d2aaa69f2bf4282c6931a00c58f9.
- Delivered immutable finite/bounded square-coordinate models; single-pointer
  capture with relative monotonic time, boundary clamp, cancel/tap/limit handling,
  undo/clear; local Riverpod prototype on /kanji for mouse/touch/stylus.
  Pure nd-kanji-synthetic-1 primitives compare shape/order/direction/balance.
- Evidence: https://github.com/collab-TTAM/nihongo_daily/actions/runs/38446275479
  succeeded with all four jobs. Flutter format/analyze (no issues), 91 tests
  (21 new domain/6 widget tests), 26 SRS wire cases, 2 actual Kanji capture encodings
  validated against frozen schema, web release build; Windows release and retained
  database/RLS/native concurrent uniqueness passed. No required job skipped.
- Local evidence: raw Dart identity/reversal verifier, actual request schema,
  authored content/20 baseline fixtures/34 Python regressions, formatting/Python
  compilation/whitespace. Flutter dependency bootstrap unavailable locally; full
  Flutter/native PostgreSQL evidence comes from CI. All 15 uploaded files matched
  reviewed local hashes. No interactive browser/native device launch observed.
- Review fix: decreasing time after stationary/coalesced input cancels the stroke,
  with regression. Documentation distinguishes pure engines from integrated flows.
  No auth/RLS/dependency/provider/frozen-schema changes or weakened gates.
- Limits: no persisted Kanji attempts, curriculum selection, tracing/animation,
  canonical reference assets or real grade. evaluateReal explicitly reports
  reference absence; synthetic scores never appear as learner grades. #16 retains
  vetted assets/real grading work; docs/KANJI_CAPTURE.md records heuristic limits.
- Next sequential worker task: #7 provider-neutral validated AI interfaces after
  any open evidence PR. No secret/configuration needed for pure adapter tests;
  #17 still owns live services/voice. Personal Alpha remains IN_PROGRESS.


## Development handoff — Issue #7, 2026-10-13 UTC

- Branch automation/issue-7-ai-boundary; fresh main 59506e2, no open PR on claim.
- Added server-only provider-neutral TypeScript contracts/ports, strict original
  JSON Schema validation, immutable bounded requests/context, auth/rate guard,
  safe Vietnamese errors and deadline/abort handling. No live provider configured.
- Added private durable SQL receipt lookup/claim/token-completion, permission tests
  and native two-session claim race. Pending uncertainty never renews dispatch;
  lookup-only recovery must validate/correlate an existing result.
- Local: TypeScript check/format and 38 Node tests passed, original 34 Python tests,
  20 contract fixtures/content checks, Python compile/bash syntax/whitespace passed.
  Native PostgreSQL/full Flutter/web/Windows checks require exact-head CI; no such
  result claimed until observed. Existing CI gates retained; ai-boundary job added.
- Limits: injected test Auth/limiter/context/provider/memory store only; no deployed
  Edge/Deno compatibility, distributed runtime limiter, complete conversation
  transaction adapter, live provider, Flutter AI UI or voice. Follow-up runtime
  binding #31 must prove ownership/sequence/restart/reconciliation; #17 live/voice.
- Resume PR/CI/review first. After #7 merge next sequential task #8 QA matrix.
  Personal Alpha remains IN_PROGRESS; no external configuration needed for #8.

- Local additive migration, retained SQL/RLS suite and new AI receipt/security
  assertions passed on PGlite 0.5.9; native multi-session concurrency still needs CI.

- Separate review fixes: reject empty/oversized dispatch tokens before provider
  calls, freeze validated outputs/recovered context before asynchronous persistence,
  with two targeted regressions. No security/test gate weakened.

- Dependency audit found moderate Ajv advisory GHSA-2g4f-4pwh-qvx6; $data is
  disabled, and Ajv was upgraded from 8.17.1 to pinned 8.20.0 before integration.
  Added production dependency audit gate; current-head CI must rerun.

- UUID compatibility review: prepared-session binding compares logical UUIDs
  case-insensitively, while receipt comparison keeps immutable request fields.
  Added an uppercase client UUID regression; no auth/ownership check weakened.


## Integrated handoff — Issue #7 / PR #32, 2026-10-13 UTC

- Merged PR #32 as edb6465ed07af54ee2495be706afc2712382efb1; #7 completed.
  Separately reviewed/tested head e3200bc60c58e175d3d0414621f06c6d0b887467.
- Delivered provider-neutral server TypeScript interfaces for five frozen AI
  operations, original-schema validation/generated types, bounded immutable
  request/context/result, required verified-auth/rate/context ports, server identity
  and curriculum-ref checks, safe Vietnamese errors and deadline/abort handling.
  Private invoker receipt lookup/claim/token-completion helpers preserve ownership,
  original replay and pending uncertainty; recovery never dispatches a new call.
- Evidence: https://github.com/collab-TTAM/nihongo_daily/actions/runs/38452125458
  succeeded with all five jobs: repo-sanity, ai-boundary, database, flutter, windows.
  AI format/strict TypeScript/generated-type checks and all 38 Node tests passed;
  production dependency audit reported zero findings. Native PostgreSQL passed
  28 added AI SQL/security assertions and two-session dispatch claim race, retaining
  existing SQL/RLS/review uniqueness tests. Flutter retained 91 tests, analyze with
  no issues, SRS/Kanji actual-wire gates and web release; Windows release passed.
- Local: Node checks/tests, 34 Python regressions, 20 baseline fixtures/content,
  PGlite 0.5.9 migrations/SQL/RLS/AI assertions, Python compilation/bash syntax and
  whitespace. Native concurrency/full Flutter build evidence is CI, not local.
  Uploaded initial/patched trees matched 21 reviewed local files; no secrets.
- Review fixes: frozen output/recovery context, invalid dispatch token, equivalent
  UUID capitalization; Ajv moderate GHSA-2g4f-4pwh-qvx6 audited/patched to 8.20.0
  ($data disabled), production audit gate added. No test/security gate weakened.
- Limits: no deployed Edge/Deno proof, real Supabase Auth verification, distributed
  runtime limiter, actual conversation session/message transaction adapter,
  real provider, Flutter AI UI or voice. Test ports are explicit fixtures and do
  not count as integrations. #31 tracks trusted runtime/transaction/reconciliation
  binding; #17 live provider/voice, #20 account lifecycle, #18 integrated evidence.
  docs/AI_BOUNDARY.md details scope and safe pending recovery requirements.
- Next sequential worker task: #8 reproducible QA/security regression matrix after
  any open evidence PR. No external configuration needed for that inventory.
  #31's library dependency is resolved; real hosted/provider evidence remains
  pending configuration. Personal Alpha stays IN_PROGRESS beyond starter tasks.


## Development handoff — Issue #8, 2026-10-13 UTC

- Fresh main 98397e72; no open PR on claim. Single sequential worker on
  automation/issue-8-qa-matrix. #1–#7 implementation/evidence already merged.
- Added 27-case machine-readable QA matrix: 13 executable baseline groups with
  concrete test anchors, reproduction/scope limits; 14 pending integrated release
  cases. Six ranked findings distinguish missing assurance from a proven exploit
  and the remediated Ajv advisory. Created #34 for unassigned Listening/Reading.
- Added standard-library inventory and exact-head Actions evidence verifier:
  explicit repository/workflow/head/run/attempt, all five jobs/critical steps,
  complete pagination, no missing/skipped/pending/mixed results. CLI never executes
  matrix commands or certifies metadata authenticity. Synthetic test data is TEST ONLY.
- Local: 17 QA negative regressions, original 34 Python tests, 20 frozen fixtures
  and content export checks passed. Prior-main CI 38453557158 passed all five jobs;
  this is historical, not the #8 head. Full current-head Node/SQL/Flutter/web/Windows
  CI must be observed before integration. No new runtime/provider/migration change.
- QA_SECURITY_MATRIX documents reproduction, evidence retrieval, ranked findings
  and the unchecked release checklist. Baseline green cannot pass --release while
  live Auth/RPC/plan/study/content/assets/Edge/AI/voice/sync/progress/smoke/journey
  evidence remains pending; no Personal Alpha completion claim.
- Resume #8 PR/CI and separate review first; next priority #22 authenticated atomic
  review transaction, then #31 runtime bridge and #11 plan/session work by dependency.
  Local implementation can proceed without secrets; hosted evidence remains pending.

- Separate review hardening: verify command/step anchors within their actual CI
  job, so moving an audit elsewhere cannot preserve coverage; reject removed
  ranked findings and out-of-repository test anchors. Three regressions added.

## Integrated handoff — Issue #8 / PR #35, 2026-10-13 UTC

- Merged https://github.com/collab-TTAM/nihongo_daily/pull/35 as
  250cc1ff2c21da876ce7a8e9004b77c0bb6145ef; #8 completed as QA inventory/evidence tooling.
  Separately reviewed/tested head 7ee60f0f54297231147e1dd7ac1e1fe4662ea6fd.
- Delivered qa/matrix.json: 27 assurance cases (13 executable baseline groups,
  14 pending integrations), exact file/statement anchors, reproduction commands,
  issue owners and limits; six severity-ranked findings distinguish five missing
  assurance gaps from the already patched dependency advisory. docs/QA_SECURITY_MATRIX.md
  maintains the reproduction/evidence instructions and unchecked release checklist.
- Standard-library verifier rejects stale head/repo/workflow, mixed run/attempt,
  incomplete pagination, missing/duplicate/unreviewed jobs or steps and non-success
  states. It never executes matrix commands or authenticates saved metadata.
  CI now validates inventory and all 17 QA regressions, retaining every prior gate.
- Evidence: https://github.com/collab-TTAM/nihongo_daily/actions/runs/38455196645
  succeeded with all five jobs: repo-sanity (17 QA, 34 existing Python tests,
  20 frozen fixtures/content), ai-boundary (38 Node tests/format/type/generated
  checks, zero production audit findings), database (retained SQL/RLS and both
  native concurrency races), flutter (analyze without issues/tests/SRS/Kanji
  actual-wire checks/web release), windows (release build/artifact).
- Fetched unmodified workflow run and complete latest-attempt jobs via connected
  GitHub; verifier accepted exact-head evidence. Prior-main CI was rejected for
  missing the new QA step. With the real successful CI snapshot, --release
  intentionally returned nonzero because 14 integration cases remain pending.
  No release completion, interactive device/browser or hosted-service claim.
- Local: 17 QA regressions, 34 Python tests, contract/content checks, compilation
  and whitespace passed. Remote uploaded tree c462f344 matched reviewed local
  files. Full Node/native SQL/Flutter/Windows results came from current-head CI.
- Review hardening: scope step anchors to their actual job, reject test paths
  outside the repository and removal of ranked findings. No wire/auth/RLS,
  runtime/provider/migration changes or weakened checks.
- Follow-up #34 covers the previously unassigned Listening/Reading module with
  honest audio availability and valid-session/retry requirements. Existing issues
  retain all auth, RPC, plan/study, N5/N4, real Kanji, AI/voice, sync and progress gaps.
- Next sequential task: #22 authenticated atomic submit_review, whose schema/SRS
  dependencies are merged. Implement local SQL/typed adapter/transaction evidence
  without waiting for live secrets; do not close #22 without its full acceptance.
  Then #31 runtime binding and #11 plan/session work by dependency. #18 remains
  blocked by integrated Personal Alpha evidence; independent development continues.


## Core worker checkpoint — Issue #13 N5 vocabulary quiz domain — 2026-11-28T05:05Z

- Run core-20261128T0505Z-issue13-n5-quiz-domain; branch automation/issue-13-n5-vocabulary-quiz, parent 61604bc21da64a0dd94dbb97ba3c4b1d035430a6, base main at the same SHA. PR #37's prior core marker was RELEASED; exact-head Actions 46107014884 completed SUCCESS on PR #37 HEAD 03840d8badfed20a0feaa3ca656df1d270fe7c7c, all six jobs/every returned step.
- Added a pure Dart deterministic vocabulary-reading quiz domain and unit suite. The builder validates selected level/source bounds/identity/version, uses only active Kanji-containing original entries, skips duplicate expression headings, builds four distinct original reading choices, rotates the correct slot deterministically, caps rounds at ten and requires explicit batch selection. The immutable session accepts only the first valid answer for the current question; stale/unknown/repeated actions are no-ops, unanswered questions cannot be skipped, and incorrect review retains original source data.
- Changed paths: apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz.dart, apps/flutter_app/test/features/quiz/vocabulary_quiz_test.dart, docs/VOCABULARY_QUIZ.md, qa/matrix.json, and this status file.
- Tests authored for deterministic options, unique choices, duplicate headings/readings, inactive/non-Kanji rows, insufficient/empty sources, mixed levels, duplicate IDs, malformed rows, source/batch bounds, ten-question batches, first-answer-wins, stale answer/next actions, unanswered advance, integer score, incorrect source review and restart. The QA inventory adds only the quiz-domain automated baseline; the broader quiz-progress release case remains pending.
- Main's current N5 export contains 24 active rows, 24 Kanji-containing eligible expressions and 24 distinct trimmed readings (structural JSON inventory only; not linguistic review). N4/Pro-owned content, data/manifest.json, data/README.md, content tests and N4 documentation are untouched.
- Cloud authoring runtime has no pinned Flutter/Dart SDK. No local format/analyze/test/build is claimed; fresh exact-head GitHub Actions must verify all Flutter and repository gates. No UI, durable quiz attempts, user counters, mastery/weak-point derivation, SRS, study-minute/progress credit, Auth/provider, API/schema/RLS, hosted dispatch/secrets, merge, deployment or release change.
- Next: inspect all latest-attempt jobs/steps for the final exact branch head; fix only observed failures. Then implement the learner-facing quiz route and, separately, trusted durable attempt/progress integration. Personal Alpha remains IN_PROGRESS.


## Core worker checkpoint — Issue #13 exact quiz formatter correction — 2026-11-28T06:12Z — RELEASED

- Run `core-20261128T0606Z-pr43-apply-exact-formatter-output` on branch `automation/issue-13-n5-vocabulary-quiz`; parent/current source before correction `19526fffcb5bef225a036c1c9101a3c79c2fc745`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Rechecked PR #37 before resuming: it remains open/Draft on `automation/issue-22-atomic-review`, HEAD `03840d8badfed20a0feaa3ca656df1d270fe7c7c`. Exact-head Actions [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) completed SUCCESS on that exact head: six jobs and every returned step succeeded. This is CI/component and disposable local-stack evidence, not hosted learner A/B or physical two-device proof.
- PR #43 diagnostic Actions [46111569341](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46111569341), attempt 1, completed FAILURE on exact HEAD `19526fffcb5bef225a036c1c9101a3c79c2fc745`: repo-sanity, database, AI boundary and Windows succeeded; Flutter strict Dart 3.35.4 formatter failed. Flutter analyze, full tests, wire validation and Web build were skipped, not passed.
- Applied only the exact formatter diff emitted by that pinned SDK to `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz.dart` and `apps/flutter_app/test/features/quiz/vocabulary_quiz_test.dart`. Removed the temporary diagnostic step from `.github/workflows/ci.yml`; the strict repository-wide format gate and all tests remain unchanged. Updated this status file. No quiz logic, test assertion, content, Auth, API, schema/RLS or Pro-owned N4 path changed.
- Full recursive tree audit before writing: 195 entries, untruncated; parent tree also untruncated with identical path/mode/type sets. The tree update is based on exact root tree `667c8394e196ad61695636397c5f50843a2a5243`; expected-head update is non-force. Exact final blob readbacks and full final-tree preservation are required before handoff.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build claim. Fresh exact-head CI is pending; do not count queued/running/skipped jobs as passes.
- Next: inspect every latest-attempt job/step for the new exact head. If all gates pass, continue #13 with the learner-facing quiz route; durable user-owned attempts, repeated-error history, reviewed mastery/weak-point derivation and Progress integration remain separate acceptance. N4/Pro content remains untouched; Personal Alpha is IN_PROGRESS.


## Core worker checkpoint — Quiz formatter diagnosis — 2026-11-28T07:11Z

- Run core-20261128T0711Z-pr43-dart-format-diagnostic is RELEASED for the diagnostic checkpoint. Branch automation/issue-13-n5-vocabulary-quiz; parent a008eaba65d13247b046accc4417c4a7f58b3e7a; base main 61604bc21da64a0dd94dbb97ba3c4b1d035430a6.
- Exact-head Actions [46115428870](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46115428870), attempt 1, completed FAILURE on matching HEAD. Repo-sanity, database/RLS, AI boundary and Windows completed SUCCESS. Flutter failed only at strict Dart 3.35.4 formatting because test/features/quiz/vocabulary_quiz_test.dart would change; analyze, tests, wire validation and Web build were skipped, not passed.
- Added a temporary output-only formatter diff step immediately before the unchanged strict format gate in .github/workflows/ci.yml. It writes formatted output only to runner temp and prints a unified diff; it does not modify source or soften the gate. No quiz logic/assertions, Auth, RLS, default app activation or Pro-owned N4 paths changed.
- Changed paths in this diagnostic commit: .github/workflows/ci.yml and docs/PROJECT_STATUS.md. Full recursive tree was read untruncated before/after; no path/mode/type changes or removals, only these two blobs changed. Next: inspect the diagnostic log, apply exact formatter output to the test file, remove the temporary step, then require a complete exact-head CI run.


## Core worker checkpoint — Issue #13 quiz formatter fix — 2026-11-28T09:15Z — RELEASED

- Run `core-20261128T0915Z-pr43-format-fix` is RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`; parent `71825e38403c2cf5a47997b445ffaf152de27b1c`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`; final HEAD is recorded by the following GitHub commit/ref readback.
- Parent exact-head Actions [46120509791](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46120509791), attempt 1, matched `71825e38403c2cf5a47997b445ffaf152de27b1c`. Repo-sanity, AI boundary, database and Windows passed; Flutter failed only strict Dart 3.35.4 format. Its diagnostic log identified two long `session.answer(...)` calls in `vocabulary_quiz_test.dart`; Flutter analyze, tests, wire validation and Web build were skipped, not passes.
- Applied exactly those two formatter-emitted line wraps in `apps/flutter_app/test/features/quiz/vocabulary_quiz_test.dart`; removed the temporary output-only diagnostic step from `.github/workflows/ci.yml`. No quiz logic, assertion semantics, dependency, security gate, Auth/provider, API/schema/RLS, default app behavior or Pro-owned N4/content path changed.
- Changed exactly three blobs: `.github/workflows/ci.yml`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_test.dart`, and `docs/PROJECT_STATUS.md`. Full recursive parent/final trees were checked untruncated at 195 entries (137 blobs / 58 trees); identical path/mode/type sets, zero additions/removals, exactly these three intended blobs changed and 134 unchanged blobs preserved.
- `create_tree` used exact parent `base_tree_sha=c2c4c19db59052aef61830d81fd88e489929d8fe`; the commit has one parent; branch publication used `update_ref(expected_sha=71825e38403c2cf5a47997b445ffaf152de27b1c, force=false)`. Branch, PR, tree and all three blob readbacks must match the final commit before this checkpoint is accepted.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build claim. Fresh exact-head Actions after this commit is pending publication/observation; do not count pending, skipped or failed jobs as passes.
- Next: inspect all latest-attempt jobs/steps on the final exact HEAD. If the full CI passes, continue Issue #13 with the learner-facing quiz route; durable authenticated attempts, mastery/weak points and Progress integration remain separate acceptance. N4/Pro content remains untouched; Personal Alpha is IN_PROGRESS.


## Core worker checkpoint — Quiz domain analyzer correction — 2026-11-28T11:24:08Z — RELEASED

- Run `core-20261128-pr43-analyzer-fix`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `f52d7de0a8a860b981990448049d8687ecc5e8ba`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. PR #37 was resumed first: branch `automation/issue-22-atomic-review` remains open/Draft at `03840d8badfed20a0feaa3ca656df1d270fe7c7c`; exact-head Actions [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) completed with all six jobs and every returned step successful. Hosted signed-JWT A/B, deployed PostgREST/RLS, fresh-process hosted learner restore and physical two-device gates remain separate.
- Exact parent Actions [46129838634](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46129838634), attempt 1, matched `f52d7de0a8a860b981990448049d8687ecc5e8ba`. Repo-sanity, database, AI boundary and Windows passed; Flutter format passed, then analyzer failed with two duplicate field-initializer errors for `options`/`questions` and two interpolation lints. Flutter tests, SRS/Kanji wire validation and Web build were skipped, not passed.
- Corrected the two constructor parameters to typed local parameters while retaining `List.unmodifiable`; changed question identity and score formatting to interpolation. Added one regression test that both round questions and question options remain unmodifiable. Focused quiz tests increase from 13 to 14; existing assertions/behavior remain.
- Changed exactly: `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_test.dart`, and this status file. Parent recursive tree was complete/untruncated at 195 entries (137 blobs/58 trees); final tree audit must confirm identical paths/modes/types and only these three intended blob changes. No N4/Pro-owned content, Auth/provider, API/schema/RLS, default app activation or CI gate changes.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build claim. Fresh exact-head Actions is required for formatter, analyzer, all Flutter tests, wire validation and Web/Windows builds.
- Next: inspect every latest-attempt job/step on the new exact HEAD. If all required checks pass, continue #13 with the learner-facing quiz route; durable owner-scoped attempts, reviewed mastery/weak-point derivation and Progress integration remain unimplemented. Personal Alpha remains IN_PROGRESS.


## Quiz N5 learner route — 2026-11-28T13:24:50.707Z — CI pending

- Resumed PR #37 first: branch `automation/issue-22-atomic-review` remains at `03840d8badfed20a0feaa3ca656df1d270fe7c7c`; exact-head Actions [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) completed SUCCESS across all six jobs and every returned step. Hosted signed-JWT A/B, deployed PostgREST/RLS, fresh-process hosted restore/expiry and physical two-device sync remain protected external gates; no hosted workflow was dispatched and no secrets were read.
- Previous PR #43 source `f9bfca2ed22e11fd3ceafb57040e56d9b52c7217` passed exact-head Actions [46139777288](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46139777288): all five jobs and every returned step succeeded, including Flutter format/analyze/full tests, SRS/Kanji wire checks, Web release and Windows release.
- Added the N5 `/quiz` learner route using the deterministic in-memory domain. The app packages a byte-identical copy of the canonical N5 vocabulary export and CI verifies exact byte parity. N4 is explicitly unavailable on main until the separate Pro-owned content is reviewed/integrated; selecting N4 never falls back to N5.
- Changed paths: `apps/flutter_app/assets/curriculum/n5/vocabulary.json`, `apps/flutter_app/lib/app/router.dart`, `apps/flutter_app/lib/features/quiz/application/vocabulary_quiz_provider.dart`, `apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_repository.dart`, `apps/flutter_app/lib/features/quiz/presentation/vocabulary_quiz_screen.dart`, `apps/flutter_app/pubspec.yaml`, `apps/flutter_app/test/app_test.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_repository_test.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart`, `.github/workflows/ci.yml`, `qa/matrix.json`, `docs/VOCABULARY_QUIZ.md` and this status file.
- Tests authored for canonical N5 asset decoding/determinism, N4 no-fallback, duplicate/mismatched rows, Vietnamese answer feedback, first-answer-only scoring/review, loading/error/retry, empty/insufficient source and 320px/200% text. Cloud authoring runtime has no pinned Flutter/Dart SDK; local format/analyze/test/build are not claimed. Fresh exact-head Actions is pending.
- No Pro-owned N4/content files, Auth/provider, API/schema/RLS, default Auth/save activation, SRS/mastery/study credit, production deployment, merge or release changed. Quiz attempts remain local/in-memory; durable user-owned attempts, repeated-error history, reviewed mastery/weak-point derivation and Progress integration remain open. Personal Alpha stays IN_PROGRESS.
- Next: inspect every latest-attempt job/step on the new exact HEAD. Fix only observed diagnostics; if all checks pass, continue with durable quiz-attempt/progress integration without fabricating saved success.


## Quiz route code review follow-up — 2026-11-28T13:29:04.989Z

- Separate source review removed a redundant `PreviewLevel` import (the setting library already exports the enum), marked the unused listener parameter explicitly, and made the unavailable-level message use the typed error's level without mentioning internal branch ownership to learners.
- This is a compile/lint hygiene correction only; quiz rules, N5 source bytes, N4 no-fallback behavior, persistence boundaries and tests are unchanged. New exact-head CI is required; no local Flutter/Dart SDK is available in the authoring runtime.


## Quiz N5 pre-CI source review — 2026-11-28T13:30:57.913Z

- A separate post-write review caught a compile-time issue before the queued workflow ran: the N4-unavailable card was marked `const` while interpolating the typed error's level. Removed the invalid const context and aligned long test declarations with the pinned Dart formatter's multiline form.
- The queued run on the preceding source head is superseded by this follow-up. No quiz scoring, source selection, N4 no-fallback, persistence boundary, Auth, RLS or Pro-owned content changed. Fresh exact-head CI remains required; no local Flutter/Dart SDK is available.


## Core worker checkpoint — PR #43 pinned formatter diagnostic — 2026-11-28T16:05Z

- Run `core-20261128T1605Z-pr43-quiz-pinned-format` is ACTIVE on `automation/issue-13-n5-vocabulary-quiz`, expected HEAD `ca0c6c90655f7cb83f900b776cfab847506d53e2`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. PR #37 was resumed first and remains open/Draft at `03840d8badfed20a0feaa3ca656df1d270fe7c7c`; exact-head Actions [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) completed all six jobs/every returned step successfully. PR #41 exact-head Actions [46158939631](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46158939631) completed all seven jobs successfully.
- PR #43 exact-head Actions [46150008976](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46150008976) failed only strict Dart 3.35.4 formatting in `vocabulary_quiz_screen.dart`, `test/app_test.dart`, `vocabulary_quiz_repository_test.dart` and `vocabulary_quiz_screen_test.dart`. Analyze, full tests, wire checks and Web build were skipped, not passed; repo-sanity/database/AI/Windows succeeded.
- Added an output-only diagnostic before the unchanged strict formatter gate. It formats each of the four files to runner temp and prints a unified diff; it does not modify source or change gate behavior. This diagnostic commit is not a formatting/test pass and will be removed in the same bounded fix after the exact SDK output is applied.
- Changed paths in this diagnostic checkpoint: `.github/workflows/ci.yml` and `docs/PROJECT_STATUS.md`. Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. No N4/Pro-owned paths, Auth/provider, schema/RLS, hosted secrets/dispatch, merge, deployment or release changed.
- Next: inspect the diagnostic Flutter job log for exact Dart 3.35.4 diffs, apply only whitespace/trailing-comma changes to the four files, remove this temporary workflow step, update the handoff and require complete exact-head CI.


## Core worker checkpoint — PR #43 diagnostic script repair — 2026-11-28T17:15Z

- Run `core-20261128T1715Z-pr43-fix-diagnostic-loop`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `cf1b98ca9ade43cf34f948c3d717510c76678d3f`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46163837072](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46163837072), attempt 1, matched the parent SHA. Flutter failed in the temporary formatter-diagnostic shell block at line 3 because the multi-line `for file in` list contained a literal double-backslash; the diagnostic emitted no Dart diff. Strict format, analyze, tests, SRS/Kanji wire checks and Web build were skipped, not passed. Repo-sanity, database, AI boundary and Windows jobs succeeded.
- Replaced only that fragile line-continuation list with a Bash array loop over the same four N5 quiz files. The step remains output-only; the strict repository formatter, analyzer, complete Flutter suite, wire checks, Web and Windows build gates are unchanged. No application source, quiz semantics, N4/Pro content, Auth, API/schema/RLS or dependency changed.
- Changed paths: `.github/workflows/ci.yml` and `docs/PROJECT_STATUS.md`. Full recursive parent tree was 207 entries / 143 blobs, untruncated. The successor tree is checked for identical paths/modes/types and all untouched blob SHAs. The commit is single-parent and branch update uses `expected_sha`, `force=false`.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. Next: inspect exact-head formatter output, apply only Dart 3.35.4 formatting to the four named files, remove the temporary diagnostic, then require complete exact-head CI.


## Core worker checkpoint — PR #43 apply pinned Dart 3.35.4 formatter output — 2026-11-28T17:30Z

- Run `core-20261128T1715Z-pr43-fix-diagnostic-loop`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `ea307250bf75f320f294258dff4c033c1e5e40d9`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46170654750](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46170654750), attempt 1, matched the parent. The repaired output-only diagnostic succeeded and showed four formatting-only changes. The strict formatter then failed, naming exactly those four files; Flutter analyze, tests, SRS/Kanji wire checks and Web build were skipped. Repo-sanity, AI boundary and database succeeded; Windows remained in progress at the latest observation. No overall CI pass is claimed.
- Applied only the exact pinned Dart 3.35.4 output: collapsed long expressions/constructor lists where requested, corrected callback indentation, removed one blank line and ensured EOF newline. Removed the temporary diagnostic step; the strict whole-project formatter gate and all downstream checks are unchanged. Quiz logic, content, tests/assertions and UI behavior are not altered.
- Changed paths: `apps/flutter_app/lib/features/quiz/presentation/vocabulary_quiz_screen.dart`, `apps/flutter_app/test/app_test.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_repository_test.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart`, `.github/workflows/ci.yml`, `docs/PROJECT_STATUS.md`.
- No N4/Pro-owned content, Auth/provider, API/schema/RLS, dependency, hosted secrets, deployment or release changed. Cloud authoring has no pinned Flutter/Dart SDK; no local formatter/analyze/test/build is claimed. Next: require fresh complete exact-head CI and inspect every latest-attempt job/step.


## Core worker checkpoint — PR #43 remaining formatter correction — 2026-11-28T17:36Z

- Run `core-20261128T1715Z-pr43-fix-diagnostic-loop`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `fc68bb1b7267cb2c61dc2ed5531696fcc8e9bfe1`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46171146253](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46171146253), attempt 1, matched the parent. Repo-sanity, AI boundary and database SUCCESS; Flutter strict formatter failed only on `test/features/quiz/vocabulary_quiz_repository_test.dart`; analyzer, full tests, wire checks and Web build were skipped. Windows remained in progress at last observation. No overall pass is claimed.
- Applied the remaining part of the original pinned Dart 3.35.4 diff to the third test wrapper and body indentation. Test inputs/assertions and behavior are unchanged; no formatter suppression or diagnostic workflow step was reintroduced.
- Changed paths: `apps/flutter_app/test/features/quiz/vocabulary_quiz_repository_test.dart` and `docs/PROJECT_STATUS.md`. No N4/Pro content, Auth/provider, API/schema/RLS, dependency, hosted secrets, merge, deployment or release changed.
- Cloud authoring lacks the pinned Flutter/Dart SDK; no local formatter/analyze/test/build is claimed. Next: fresh exact-head CI must run the strict formatter, analyzer, complete tests, wire checks and release builds; inspect every latest-attempt job/step.


## Issue #13 — loading-state test correction — 2026-11-28T17:52Z

- Core run `core-20261128T1745Z-pr43-loading-state-test` resumed the released PR #43 checkpoint on `automation/issue-13-n5-vocabulary-quiz`, parent `b83c8bef924f231ccbf2b5375f6470c75064c7cf`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. PR #37 was checked first: it remains open/Draft at `03840d8badfed20a0feaa3ca656df1d270fe7c7c`; exact-head Actions [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) completed all six jobs / 108 returned steps successfully. The scoped Windows vault review found no additional lifecycle defect; protected hosted A/B, deployed PostgREST/RLS and physical two-device acceptance remain outstanding.
- Exact-head Actions [46171631516](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46171631516) matched `b83c8bef924f231ccbf2b5375f6470c75064c7cf`. Repo-sanity (13/13), AI boundary (12/12), database (7/7) and Windows (10/10) passed. Flutter format and analyze passed; Flutter tests reported 114 passed / 1 failed. The only failure was the loading-state test expecting `CircularProgressIndicator` while the existing quiz screen renders `LinearProgressIndicator` and the visible Vietnamese loading label. SRS/Kanji wire checks and Web build were skipped after the test failure; they are not passes.
- Corrected only `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart`: assert the actual linear indicator, visible loading label, and absence of a question before resolving the held repository future. Production UI, quiz behavior and all other assertions are unchanged.
- Changed paths: this test file and `docs/PROJECT_STATUS.md`. The complete 207-entry / 143-blob parent tree was read untruncated; the final tree is audited against it. No N4/Pro-owned content, Auth/provider, API/schema/RLS, dependencies, CI gates, hosted secrets/dispatch, merge, deployment or release changed.
- Cloud authoring runtime has no pinned Flutter/Dart SDK, so no local format/analyze/test/build is claimed. Fresh exact-head Actions must run the full Flutter suite, wire checks, Web/Windows release builds and all other jobs before any integration decision. Keep PR #43 Draft and Issue #13 open: durable user-owned attempts, repeated-error history, reviewed mastery/weak-point derivation and Progress integration are still not delivered.


## Issue #13 — owner-bound quiz progress projection — 2026-11-28

- Core branch: `automation/issue-13-n5-vocabulary-quiz`; implementation commit [282f034994853c03e325a5ca5dfc832969639429](https://github.com/collab-TTAM/nihongo_daily/commit/282f034994853c03e325a5ca5dfc832969639429). Temporary formatter-diagnostic commit [0fe3991d488864cc35a018fab288d9e6cda67bef](https://github.com/collab-TTAM/nihongo_daily/commit/0fe3991d488864cc35a018fab288d9e6cda67bef) is removed in the current follow-up.
- Added immutable attempt snapshots from completed rounds; owner-bound projection rejects cross-owner records, conflicting event-ID reuse, malformed/duplicate answers, non-UTC timestamps and invalid choice snapshots. Exact replay is deduplicated. Current progress is recomputed only for the current item ID/content version/ordered choices; correctness comes from the current answer key.
- Added practiced/unpracticed counts, repeated-error review and the previously reviewed `nd-quiz-recall-1` local milestone (three correct observations at least 24 hours apart; any matching wrong resets). This is not certified mastery, SRS `MASTERED`, study credit or a server write.
- Changed paths: `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz_progress.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart`, `docs/QUIZ_PROGRESS_RULES.md`, `docs/VOCABULARY_QUIZ.md`, `qa/matrix.json`, `.github/workflows/ci.yml`, `docs/PROJECT_STATUS.md`.
- The first source-head Actions [46175966009](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46175966009) failed only strict Dart 3.35.4 format on the two new Dart files; remaining Flutter checks were skipped. Diagnostic-head Actions [46176158682](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46176158682) passed database 8/8, repo-sanity 13/13 and AI boundary 12/12. The Flutter format gate failed as expected, then the temporary failure-only step emitted the exact pinned formatter diff; analyze, tests, wire checks and Web build were skipped. Windows was still running at the last observation. No full CI pass is claimed.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. The current follow-up applies the exact Actions formatter output, adds the equal-time wrong-reset and invalid event-ID regressions, removes the temporary diagnostic step and preserves the strict formatter gate. Fresh exact-head Actions must verify all jobs.
- No N4/Pro content, Auth/provider, API/schema/RLS, dependency, default save/persistence, hosted secret, deployment or release change. Issue #13 and PR #43 remain open/Draft pending durable repository wiring, server-authoritative attempts, Progress UI and hosted learner acceptance.


## Issue #13 — honest Progress route empty state — 2026-11-28T19:05Z

- Run `core-20261128T1905Z-pr13-progress-ui-empty-state`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `dfd26391dcd4780605c00e85164c9034058f8883`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added an explicit `/progress` route that explains no quiz history is stored yet, does not invent zero counters/mastery/weak points, and links to the existing N5 vocabulary quiz. Added 320px / 200% text coverage and a navigation regression.
- Changed paths: `apps/flutter_app/lib/features/quiz/presentation/progress_screen.dart`, `apps/flutter_app/lib/app/router.dart`, `apps/flutter_app/test/app_test.dart`, `apps/flutter_app/README.md`, `docs/QUIZ_PROGRESS_RULES.md`, `qa/matrix.json`, `docs/PROJECT_STATUS.md`.
- This is UI availability evidence only; it does not consume the pure owner-bound projection, persist attempts, call Auth/Supabase, grant study credit or claim mastery. Durable captured-session attempts, server-authoritative receipts/history and hosted owner/RLS remain outstanding.
- Cloud authoring has no pinned Flutter/Dart SDK. No local format/analyze/test/build is claimed; require exact-head Actions for strict Dart format, analyze, full Flutter tests, Web/Windows release builds and retained SQL/AI/QA jobs. Keep PR #43 Draft and Issue #13 open. No N4/Pro content, Auth/provider, API/schema/RLS, dependencies, default save behavior, hosted secrets, merge, deployment or release changed.


## Issue #13 — exact-head formatter diagnostic — 2026-11-28T19:16Z

- Run `core-20261128T1905Z-pr13-progress-ui-empty-state`; branch `automation/issue-13-n5-vocabulary-quiz`; source HEAD `2eba44d4e0b6dc098a7c68f01a2ceff3a2857a70`.
- Exact-head Actions [46180203960](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46180203960), attempt 1, matched this HEAD. Repo-sanity 13/13, database 8/8 and AI boundary 12/12 succeeded. Flutter strict formatter failed because it would change only `test/app_test.dart`; analyze, full tests, wire checks and Web build were skipped. Windows was still at Flutter SDK setup when inspected. This is not a full CI pass.
- Added a temporary, read-only `dart format --output=show` + unified-diff step restricted to this PR head. The strict `dart format --output=none --set-exit-if-changed .` gate remains unchanged and still follows the diagnostic. The diagnostic must be removed after applying the exact pinned formatter output.
- Next: inspect the formatter diff, apply only those whitespace changes, remove the temporary step, separately review the diff and require fresh exact-head full CI. No local Flutter/Dart SDK; no local format/analyze/test/build claim.


## Issue #13 — diagnostic workflow YAML correction — 2026-11-28T19:19Z

- Exact-head Actions [46180444701](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46180444701) targeted `044d1afe563fd02377ab269206d39bf8c1788d8c` but failed before job creation; GitHub returned zero jobs. Review found the temporary diagnostic step name contained an unquoted colon, invalidating the workflow YAML. No tests/jobs ran and no pass is inferred.
- Quoted only the temporary step name. The diagnostic remains read-only and PR-specific; the strict formatter gate is still present and unchanged.
- Next: require a new exact-head run; inspect the diagnostic diff and all latest-attempt jobs/steps. Remove the temporary diagnostic after applying only the formatter output.


## Issue #13 — Progress widget formatter repair — 2026-11-28T20:06Z

- Run `core-20261128T2006Z-pr43-format-repair` is RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`; source parent `de2bf794155fa26614d6bcc6c459c98ae0698d30`; formatter-repair commit `df8a1380763e6dda8063f6f19ebf67a77a4481f7`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46180556880](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46180556880), attempt 1, matched parent HEAD `de2bf794155fa26614d6bcc6c459c98ae0698d30`. repo-sanity 13/13, database 8/8, AI boundary 12/12 and Windows 9/9 succeeded. Flutter failed only at strict Dart 3.35.4 formatting; its read-only diagnostic identified exactly one file, `apps/flutter_app/test/app_test.dart`. Flutter analyze, full tests, SRS/Kanji wire checks and Web build were skipped, not passed.
- Applied the diagnostic's exact formatter output only to the two Progress widget tests in `apps/flutter_app/test/app_test.dart`: test declaration/indentation, one compact finder expectation and one compact `mountApp` call. No test name, assertion, setup, interaction or behavior changed. Removed the temporary diagnostic step from `.github/workflows/ci.yml`; the original strict repository-wide formatter gate remains unchanged.
- Changed source paths in this increment: `.github/workflows/ci.yml`, `apps/flutter_app/test/app_test.dart`. Separate diff review confirms only diagnostic removal and formatter-only whitespace changes. Full recursive tree audit: parent/final source trees both 211 entries, untruncated; no additions/removals/mode/type changes; only the two intended blob paths changed; 145 unrelated blobs preserved.
- Git Data write used exact parent tree `552830ce7ee65627afbe2599a9544e8edaff708d`; one-parent commit; `update_ref(expected_sha=de2bf794155fa26614d6bcc6c459c98ae0698d30, force=false)` succeeded. Commit and changed-file readbacks matched. Final documentation checkpoint follows this source commit.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local formatter/analyze/test/build is claimed. Fresh exact-head Actions must run the strict formatter, analyzer, full Flutter suite, wire validators, Web and Windows release builds and all retained repository/database/AI checks. PR #43 remains Draft; no durable quiz save, Auth/provider, schema/RLS, hosted dispatch/secrets, N4/Pro content, merge, deployment or release changed.
- Next: inspect every latest-attempt job/step on the final branch HEAD. After complete CI and separate review, continue the captured-session, user-owned durable quiz-attempt integration and Progress history without default fake-save behavior. Personal Alpha remains IN_PROGRESS.


## Issue #13 — Progress CTA viewport test correction — 2026-11-28T21:07Z

- Run `core-20261128T2107Z-pr43-progress-cta-scroll-test`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `4b9545d540e943905bd40acaf7aa1a95a05884e0`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46185048758](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46185048758), attempt 1, matched the parent. repo-sanity 13/13, database 8/8, AI boundary 12/12 and Windows 9/9 succeeded. Flutter strict format and analyze succeeded; 125 tests passed and one failed: `progress explains missing saved history and opens the quiz`. The test tapped `progress-quiz-cta` at y=852 on a 375×812 viewport without scrolling, so the tap missed the scrollable button and the quiz title was absent. SRS/Kanji wire checks and Web build were skipped after the test failure.
- Changed `apps/flutter_app/test/app_test.dart` only for behavior: retain the keyed finder, call `tester.ensureVisible`, settle the scroll, then tap. Production `ProgressScreen` already uses the shared `SingleChildScrollView`; no UI or navigation behavior changed. All original navigation/label assertions remain.
- `docs/PROJECT_STATUS.md` records this observed CI failure and correction. No N4/Pro-owned content, Auth/provider, API/schema/RLS, default save behavior, hosted secrets/dispatch, deployment or release changed. PR #43 remains Draft; Issue #13 remains open for durable owner-scoped attempts, progress history, mastery/weak-point integration and hosted evidence.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local formatter/analyze/test/build is claimed. A fresh exact-head Actions run must pass the strict formatter, analyzer, full Flutter suite, SRS/Kanji wire checks, Web and Windows release builds, plus every retained repository/database/AI job. Next: inspect every latest-attempt job/step for the final commit; do not merge or close #13 on component tests alone.



## Quiz route async asset readiness regression — 2026-11-28T23:14:06.396Z

- On PR #43 head `b2af4f538656a48b718e9e4b8c55c5d1e4818823`, exact-head Actions [46190186527](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46190186527) completed with repo-sanity (13/13), database (8/8), AI boundary (12/12) and Windows (9/9) SUCCESS. Flutter format/analyze succeeded; the full suite reported 125 passed / 1 failed. The sole failure was `quiz route opens the bundled N5 reading quiz`: `pumpAndSettle` timed out while the bundled repository's asynchronous FutureProvider was still in its loading state. SRS/Kanji wire checks and Web build were skipped after the test failure; they are not passes.
- Fixed only the route widget test: after the first frame it awaits the same `vocabularyQuizRoundProvider(N5, batch 0).future` through `tester.runAsync`, then settles and asserts the loaded original N5 question. This waits for actual bundled content instead of asking `pumpAndSettle` to settle an intentionally indeterminate loading indicator. Production UI, repository, content, assertions and CI gates are unchanged.
- Changed paths: `apps/flutter_app/test/app_test.dart`, `docs/PROJECT_STATUS.md`. Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. Fresh exact-head GitHub Actions is required for the fix.
- Next: inspect every latest-attempt job and step for the new exact head; if green, separately review and continue durable captured-session quiz attempts / honest Progress integration. Issue #13 and PR #43 remain open/Draft; hosted learner A/B, server-authoritative attempts/mastery, sync and Personal Alpha acceptance remain outstanding.


## Issue #13 — quiz route test isolation after exact-head timeout — 2026-11-29T00:13Z

- PR [#43](https://github.com/collab-TTAM/nihongo_daily/pull/43), branch `automation/issue-13-n5-vocabulary-quiz`, parent `c3167cb4a954b83c62c953a630a40f901b85f0b0`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46200620565](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46200620565) matched the parent: repo-sanity, database, AI boundary and Windows succeeded; Flutter format/analyze succeeded, then 125 tests passed and the route widget test timed out after ten minutes while awaiting the bundled FutureProvider inside `tester.runAsync`. Downstream wire/Web steps were skipped, not passed.
- Reworked only `apps/flutter_app/test/app_test.dart`: the app-level route test now injects a deterministic four-entry N5 repository and no longer waits for asset I/O inside the widget test's fake-async zone. The independent `vocabulary_quiz_repository_test.dart` still loads and validates the actual bundled N5 export, so bundle decoding/parity coverage is retained. No production code, default provider, curriculum asset, answer assertion, Auth or save behavior changed.
- Local pinned Flutter/Dart SDK is unavailable in this cloud authoring runtime; no local format/analyze/test/build is claimed. Fresh exact-head Actions must verify format, analyzer, full Flutter suite, SRS/Kanji wire checks, Web/Windows builds and all retained jobs.
- Next: inspect every latest-attempt job/step for the new exact head. Keep PR #43 Draft and Issue #13 open; durable captured-owner attempts, server-authoritative progress/mastery/weak-points and hosted learner evidence remain incomplete.


## Issue #13 — versioned immutable quiz-attempt codec — 2026-11-29T01:18Z

- Run `core-20261129T0118Z-pr43-versioned-attempt-codec`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `3aac5c86156c52355284e25bbd6df7574a249c19`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added the strict local format `nd-quiz-attempt-1` to `VocabularyQuizAttempt`: exact versioned fields, canonical UTC timestamp, event UUID, level and immutable answer snapshots (item ID/content version/ordered choices/selected choice). Owner ID is deliberately not serialized; a future store must bind it from the captured ready session. Decoder rejects unknown/missing fields, unsupported versions, noncanonical timestamps, malformed/duplicate choices, invalid selected options and snapshots larger than one ten-question round.
- Tightened attempt validation from the source-catalog maximum to the actual one-round maximum of ten answers; choice IDs are bounded to 128 characters. No file/database/browser persistence, Auth, RPC, schema/RLS, default save UI, mastery, study credit or server-sync claim was added.
- Changed exactly four paths: `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz_progress.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart`, `docs/QUIZ_PROGRESS_RULES.md`, and this status file. Added four codec regression tests; existing owner/dedup/current-content/recall tests remain.
- Cloud authoring has no pinned Flutter/Dart SDK, so no local format/analyze/test/build is claimed. Fresh exact-head Actions must verify strict Dart format, analyzer, all Flutter tests, SRS/Kanji wire checks, Web/Windows release builds and retained repo/database/AI jobs. PR #43 stays Draft; Issue #13 remains open for captured-session durable storage, server-authoritative receipts/progress and hosted learner evidence.
- Next: inspect all jobs/steps on the exact new commit. If CI is green, implement the account-captured durable attempt repository without adding owner/token fields to the event or enabling default save success.


## Issue #13 — exact Dart formatter diagnostic — 2026-11-29T01:24Z

- Exact-head Actions [46210809801](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46210809801) matches codec commit `479f711f73ba8b3c1b6c8873e61c82dc4bea68a0`. Repo-sanity, AI boundary and database jobs completed successfully. Flutter failed at strict Dart 3.35.4 formatting; the only reported changed path was `test/features/quiz/vocabulary_quiz_progress_test.dart`. Windows was still in progress at the last observation. Analyze, Flutter tests, SRS/Kanji wire checks and Web build were not reached and are not passes.
- Added a temporary PR #43-only diagnostic immediately after the unchanged strict formatter gate. It formats only that test file on the disposable runner, prints a unified diff and restores the checked-out file in an EXIT trap. It cannot alter the commit or turn a formatter failure into success. The step runs only when the strict formatter step itself fails on PR #43.
- Next: read the exact diff, apply only the pinned formatter output, remove the diagnostic and require fresh exact-head CI. No source assertions, test gates, N4/Pro paths, Auth/provider, schema/RLS or default save behavior changed.


## Issue #13 — formatter diagnostic condition correction — 2026-11-29T02:08Z

- Re-read PR #43 on branch `automation/issue-13-n5-vocabulary-quiz`, exact parent HEAD `7745db7a5019a5727f28bb6f5c2bfbf56b618e06`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. The prior core worker marker was RELEASED at 01:30Z; no newer ACTIVE marker was present before this run.
- Exact-head Actions [46210980638](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46210980638), attempt 1, reports `head_sha=7745db7a5019a5727f28bb6f5c2bfbf56b618e06` and completed failure. Repo-sanity, AI boundary, database and Windows all succeeded (every returned step). Flutter failed only at strict Dart 3.35.4 formatting: exactly `test/features/quiz/vocabulary_quiz_progress_test.dart` was reported changed. Flutter analyze, tests, SRS/Kanji wire checks and Web build were skipped, not passed.
- The temporary PR #43-only diagnostic was also SKIPPED. Its custom condition checked the failed formatter step but omitted a status-check function; GitHub's implicit `success()` therefore suppressed it after the formatter failure. Added explicit `failure() &&` while retaining the exact PR-number and formatter-outcome guards. The diagnostic still formats only a disposable runner copy, prints a unified diff, and restores the file; the strict formatter gate remains unchanged.
- This increment changes only `.github/workflows/ci.yml` and this status file. No Dart source, tests/assertions, N5/N4 content, Auth/provider, API/schema/RLS, default save behavior, secrets or hosted dispatch changed. No local pinned Flutter/Dart SDK is available, so no local format/analyze/test/build is claimed.
- Next: inspect the diagnostic output on a fresh exact-head CI run; apply only the pinned formatter's exact diff to the one reported test file, remove the temporary diagnostic, and require fresh complete exact-head CI including Flutter tests, wire checks and Web/Windows release builds. PR #43 remains Draft and Issue #13 remains open for durable captured-session attempts, server-authoritative progress/mastery/weak-points and hosted learner evidence.


## Issue #13 — apply pinned Dart formatter and remove temporary diagnostic — 2026-11-29T03:16Z

- Run `core-20261129T0313Z-pr43-apply-exact-formatter-remove-diagnostic`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `f9abbd0b39037d0f0b1d60557b689aa527818697`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46214729769](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46214729769), attempt 1, matched the parent. repo-sanity (13/13), AI boundary (12/12), database (8/8) and Windows (9/9) completed SUCCESS. Flutter failed only the unchanged strict Dart 3.35.4 formatter gate; its temporary read-only diagnostic completed SUCCESS and emitted exactly two whitespace hunks in `apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart`: collapse the three-line `expect` call and remove the extra blank line before the final brace. Flutter analyze, full tests, SRS/Kanji wire checks and Web build were skipped after the strict gate failure; they are not passes.
- Applied only those two exact formatter hunks. Removed the temporary PR #43-only diagnostic step from `.github/workflows/ci.yml`; the original repository-wide strict formatter command and all downstream gates remain unchanged. No test names/assertions, application behavior, N5/N4 content, Auth/provider, API/schema/RLS or default save semantics changed.
- Changed paths in this increment: `apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart`, `.github/workflows/ci.yml`, and this status file. The cloud authoring runtime has no pinned Dart/Flutter SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run must verify the formatter, analyzer, full test suite, SRS/Kanji wire checks and Web/Windows release builds plus retained repo/database/AI jobs.
- Next: inspect every latest-attempt job and step on the new exact HEAD. If the full CI succeeds, separately review the complete PR and continue the captured-session durable quiz-attempt repository; do not claim server-authoritative progress or hosted learner acceptance from pure model/CI tests. PR #43 stays Draft and Issue #13 stays open.


## Issue #13 — fix quiz-attempt test analyzer types — 2026-11-29T04:18Z

- Run `core-20261129T0414Z-pr43-fix-quiz-progress-analyzer`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `5eb961b1edcf2db57dd33fb05fea77c7a46ad619`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46219491821](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46219491821), attempt 1, matched the parent. Repository sanity (13/13), AI boundary (12/12), database/RLS (8/8) and Windows (9/9, release build/artifact) succeeded. Flutter strict Dart format passed, but `flutter analyze` reported three test-only generic-type errors in `vocabulary_quiz_progress_test.dart` at lines 491, 510 and 529: raw `Map`/ `List` values were passed to typed `.of` constructors. Flutter tests, SRS/Kanji wire checks and Web build were skipped after analyze failure and are not passes.
- Corrected the two answer-map copies to use checked `Map<String, Object>.from(...)` conversions and the choice-list copy to use `List<String>.from(...)`. The malformed-input assertions and production codec are unchanged; conversions still reject incompatible runtime values. No app runtime, content, Auth/provider, API/schema/RLS, default-save or CI gate changed.
- Changed paths: `apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart` and `docs/PROJECT_STATUS.md`. The cloud authoring runtime has no pinned Flutter/Dart SDK, so no local format/analyze/test/build is claimed.
- Next: require fresh exact-head CI for format, analyzer, full Flutter tests, SRS/Kanji wire checks, Web/Windows release builds and retained repo/database/AI jobs. Keep PR #43 Draft and Issue #13 open until durable captured-session persistence, server-authoritative progress/mastery/weak points and hosted learner acceptance are complete.


## Issue #13 — owner-derived server quiz attempt receipt — 2026-11-29T05:13Z

- Run core-20261129T0512Z-quiz-attempt-sql-ingress; branch automation/issue-13-n5-vocabulary-quiz; parent HEAD 218b94754a86328dae251e390d54f7d2e80b148c; base main 61604bc21da64a0dd94dbb97ba3c4b1d035430a6.
- Added additive migration 20261129051300_vocabulary_quiz_attempt_events.sql and public submit_vocabulary_quiz_attempt(p_request jsonb). The RPC derives owner from auth.uid(), requires the owned profile, validates the nd-quiz-attempt-1 request, current active same-level/content-version Kanji vocabulary and four distinct published readings, then derives per-answer correctness from database content. The append-only event receipt is owner/event unique; exact replay returns the original receipt before content revalidation, changed replay returns SYNC_CONFLICT. The response is integer correct_count/answer_count only; no SRS/MASTERED/study-credit/plan mutation.
- Authenticated callers have summary-column reads only; neither authenticated nor service_role has direct table write privileges. Raw request and answer-result JSON remain private. The default Flutter /quiz route and /progress screen are unchanged and no save-success/Auth activation was added.
- Added SQL role regressions and a native two-psql-session concurrency script for same-owner identical and changed retries; database CI now invokes both. Added Dart UTC 2000–2100 boundary validation to match the reviewed attempt rule.
- Paths: supabase/migrations/20261129051300_vocabulary_quiz_attempt_events.sql; supabase/tests/vocabulary_quiz_attempts.sql; scripts/test_vocabulary_quiz_attempt_concurrency.py; scripts/test_database.sh; apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz_progress.dart; apps/flutter_app/test/features/quiz/vocabulary_quiz_progress_test.dart; docs/QUIZ_ATTEMPTS.md; docs/QUIZ_PROGRESS_RULES.md; docs/API_CONTRACTS.md; docs/DATABASE_SCHEMA.md; docs/PROJECT_STATUS.md.
- Static authoring review and remote blob/tree checks are still required. Cloud runtime has no PostgreSQL, pinned Dart/Flutter SDK or native Windows host; local SQL/format/analyze/Flutter tests/build were not run. The new SQL role fixtures and native PostgreSQL races are not signed-JWT/hosted Supabase learner evidence. Exact-head GitHub Actions is the verification gate.
- Next: separately review the complete diff and inspect every latest-attempt database/Flutter/Web/Windows job and step on the new exact HEAD; fix only observed diagnostics. Keep PR #43 Draft and Issue #13 open until a captured-session durable adapter, owner-history/progress UI, hosted A/B and Personal Alpha release evidence are accepted.

## Issue #13 — refresh the public-table RLS baseline — 2026-11-29T08:07Z

- Run `core-20261129T0807Z-pr43-rls-baseline-count`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `1f688d4b5e1fd289dc29c89b63762ac9e9ad4cad`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Latest parent exact-head Actions [46229973645](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46229973645), attempt 1, matched `1f688d4b5e1fd289dc29c89b63762ac9e9ad4cad`. Repository sanity, AI boundary, Flutter and Windows jobs succeeded. The database job failed only at `supabase/tests/baseline.sql:61`: its fixed count of 22 RLS-enabled public ordinary tables became stale after the new `vocabulary_quiz_attempt_events` table was added with RLS enabled.
- Updated the baseline to require exactly 23 public ordinary tables and separately require that no public ordinary table has RLS disabled. This preserves a strict inventory assertion and explicitly catches any future unprotected public table; no RLS policy, grant, migration, RPC or role test was removed or relaxed.
- Changed paths: `supabase/tests/baseline.sql`, `docs/PROJECT_STATUS.md`. No Pro-owned N4 paths, Auth/provider strategy, production schema, hosted secret/dispatch, default save-success behavior, merge or deployment changed.
- The cloud authoring runtime has no PostgreSQL or pinned Flutter/Dart SDK; no local database/format/analyze/test/build is claimed. Fresh exact-head GitHub Actions is required for the revised SQL baseline and all other jobs.
- Next: inspect every latest-attempt job/step for the new exact HEAD. If all required checks pass, separately review the full PR and continue the captured-session durable quiz-attempt adapter; keep PR #43 Draft and Issue #13 open until owner-bound history, server-authoritative Progress/mastery and hosted learner evidence are accepted.


## Issue #13 — diagnose owner-visible quiz receipt failure — 2026-11-29T09:10Z

- Run `core-20261129T0910Z-pr43-quiz-rpc-test-diagnostic`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `d3da6c591ad34cfe319189a69eb8ee7601787e0f`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46241534379](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46241534379), attempt 1, matched the parent. Repo-sanity (13/13), AI boundary (12/12), Flutter (16/16, including strict format/analyze/tests/SRS+Kanji wire/Web release) and Windows (9/9) passed. Database failed at `supabase/tests/vocabulary_quiz_attempts.sql:145`: `A sees only one own immutable event`.
- The test previously inserted first/replay/invalid RPC responses but did not assert the first response was a success receipt before checking owner-visible rows. Added a test-only assertion that the Auth fixture resolves the expected User A identity, and that the first RPC response has the frozen success format. Failure text reports only the fixed response code/Vietnamese safe message and visible row count; it does not expose SQL internals or credentials.
- Changed paths: `supabase/tests/vocabulary_quiz_attempts.sql` and `docs/PROJECT_STATUS.md`. No production migration/RPC/policy/grant, RLS rule, Auth/provider, default save behavior or Pro-owned N4 content changed. Cloud authoring has no PostgreSQL/Flutter SDK; no local SQL/format/analyze/test/build is claimed.
- Next: inspect every latest-attempt job/step for the new exact HEAD. Use the new database assertion to distinguish RPC validation/error from RLS visibility; fix only the demonstrated root cause. Keep PR #43 Draft and Issue #13 open; no hosted learner acceptance is inferred from TEST ONLY SQL roles.



## Issue #13 — fix PostgreSQL 17 JSON object key counting — 2026-11-29T09:20Z

- Run `core-20261129T0920Z-pr43-pg17-json-key-count`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `900c349b89c08879db4c7a70593ea26b73f259bc`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46246752767](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46246752767) matched the parent. The diagnostic test proved the TEST ONLY Auth fixture resolves User A, but the first RPC returned safe `INTERNAL_ERROR`. The database failure is inside the RPC before receipt visibility; it is not yet evidence of an RLS isolation defect.
- Root cause from static SQL/API review: the migration called `jsonb_object_length` twice for strict top-level/per-answer field counts. PostgreSQL 17's JSON processing functions document `jsonb_object_keys` but not `jsonb_object_length`; the RPC's safe exception handler masked the undefined-function error as INTERNAL_ERROR. Reference: https://www.postgresql.org/docs/17/functions-json.html.
- Replaced both calls with scalar counts over `pg_catalog.jsonb_object_keys(...)`, preserving exact field cardinality and the fixed empty search path. Added a nested answer-object unknown-field regression alongside the existing top-level extra-field test. No error internals are returned to clients.
- Changed paths: `supabase/migrations/20261129051300_vocabulary_quiz_attempt_events.sql`, `supabase/tests/vocabulary_quiz_attempts.sql`, and `docs/PROJECT_STATUS.md`. RLS policies, column grants, RPC privileges, append-only behavior, owner derivation, replay/conflict semantics and no-SRS/no-study-credit boundaries remain unchanged. No local PostgreSQL/Flutter SDK is available; exact-head CI must execute the new SQL.
- Next: inspect every latest-attempt job/step for the new exact HEAD. Confirm the first receipt succeeds, owner A/B isolation and concurrency tests pass, then separately review the full PR. Keep PR #43 Draft and Issue #13 open until durable captured-session history, server-authoritative progress and hosted learner acceptance are complete.



## Issue #13 — owner-derived paginated quiz history RPC — 2026-11-29T12:12Z

- Run `core-20261129T1212Z-pr43-owner-history-read-rpc` resumed the stale ACTIVE checkpoint after the prior marker exceeded 90 minutes with no later worker heartbeat. Branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `6ca7a5a20f03821cedfac5ba586f6cc9ae827a51`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added append-only migration `20261129121200_vocabulary_quiz_attempt_history.sql` exposing read-only `get_vocabulary_quiz_attempt_history`. It derives owner from `auth.uid()`, requires the owned profile, accepts only N5/N4, bounds pages to 1–100, requires a paired cursor that resolves to an event owned by the caller/level, and orders by descending `(completed_at, client_event_id)`. It returns only event/level/time/counts and server-derived answer results with `has_more`/next cursor; no user ID, raw request, stored response or created metadata.
- SECURITY DEFINER uses empty `search_path`, fully qualified references and explicit owner predicates. EXECUTE is granted only to authenticated; no direct ledger column/table grants or RLS policy were broadened. Read-only history does not mutate receipts, SRS, MASTERED, study time or Daily Plan.
- Extended PostgreSQL 17 TEST ONLY SQL cases for stable tie ordering, two-page continuation, A/B same-event isolation, foreign/unknown/malformed cursor, invalid level/limit, missing auth/profile, empty level, raw-column denial and history after content retirement. Added the `quiz-history-rpc` automated baseline to `qa/matrix.json`; Personal Alpha `quiz-progress` remains pending because Flutter is not integrated.
- Paths: `supabase/migrations/20261129121200_vocabulary_quiz_attempt_history.sql`, `supabase/tests/vocabulary_quiz_attempts.sql`, `docs/API_CONTRACTS.md`, `docs/DATABASE_SCHEMA.md`, `docs/QUIZ_ATTEMPTS.md`, `docs/QUIZ_PROGRESS_RULES.md`, `supabase/README.md`, `qa/matrix.json`, `docs/QA_SECURITY_MATRIX.md`, and this status file.
- Cloud authoring has no PostgreSQL 17, Flutter/Dart SDK or native Windows runtime; no local SQL/format/analyze/Flutter/build result is claimed. The TEST ONLY SQL roles are not hosted signed-JWT/PostgREST or learner evidence. Fresh exact-head Actions is required.
- No N4/Pro-owned paths, Auth/provider strategy, token handling, default app Auth/save-success activation, destructive migration, RLS reduction, hosted secrets/dispatch, merge, deployment or release changed. PR #43 stays Draft and Issue #13 stays open.
- Next: inspect every latest-attempt CI job and step on the new exact HEAD, especially PostgreSQL 17 migration/role/pagination/retirement tests and Flutter/Web/Windows regressions. If all pass, separately review the full PR; then add the captured-ready-session repository and keep /progress in honest no-history state until its data source is integrated.


## Issue #13 — captured-session quiz RPC adapter — 2026-11-29T13:13Z

- Run `core-20261129T1313Z-pr43-captured-quiz-history-rpc-adapter`; branch `automation/issue-13-n5-vocabulary-quiz`; parent `4195e5e95e5e35eb1d41e0958b0315cfcfc892df`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Independent post-write diff review found escaped Dart interpolation in the cursor-cycle key and UUID test helper; this follow-up removes those escapes so both values are evaluated, not stored as literal text.
- Added a caller-owned ready-session RPC adapter for `submit_vocabulary_quiz_attempt` and `get_vocabulary_quiz_attempt_history`. It captures owner + generation once, checks that capture before/after every RPC, never sends owner IDs, uses fixed safe errors, validates immutable receipts/history pages, preserves the PostgreSQL microsecond cursor verbatim, and bounds history to 10,000 rows. Server correctness fields are preserved for current-version progress projection.
- New tests cover owner-free RPC parameters, receipt validation, redacted server/transport errors, late response after account switch, exact cursor continuation, owner binding, server-derived answer projection and malformed pages. `/quiz` and `/progress` remain unconnected; no default save-success behavior is enabled.
- Cloud authoring has no pinned Flutter/Dart SDK or PostgreSQL runtime; local Flutter format/analyze/test/build and native SQL are not claimed. Fresh exact-head GitHub Actions is required; the preceding base HEAD `4195e5e95e5e35eb1d41e0958b0315cfcfc892df` passed all five jobs / every returned step.
- No Pro-owned N4/content paths, migration/RLS/Auth strategy/provider, dependency, hosted secret/dispatch, merge or deployment change. Next: inspect every latest-attempt job/step for the new exact HEAD; after CI, separately wire the captured provider into quiz submission and data-backed Progress without enabling a default fake session.


## Issue #13 — exact pinned Dart formatting correction — 2026-11-29T15:18Z

- Run `core-20261129T1509Z-pr43-apply-exact-dart-format-remove-diagnostic` is RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`; source commit [`d137326aec462552fae5eee206adc18f8ce5049f`](https://github.com/collab-TTAM/nihongo_daily/commit/d137326aec462552fae5eee206adc18f8ce5049f); parent HEAD `b825349ca627b2cd3d76c57e25afd21cb3df5022`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Applied the exact formatter hunks emitted by pinned Dart 3.35.4 Actions to only `apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_attempt_repository.dart`, `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz_progress.dart`, and `apps/flutter_app/test/features/quiz/vocabulary_quiz_attempt_repository_test.dart`. The diff is formatting-only; no literals, assertions, quiz scoring, owner/generation guards or runtime behavior changed.
- Removed the temporary read-only formatter diagnostic step from `.github/workflows/ci.yml`; the original strict `dart format --output=none --set-exit-if-changed .` gate is retained unchanged.
- Parent exact-head Actions [46271712825](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46271712825) matched `b825349ca627b2cd3d76c57e25afd21cb3df5022`: repo-sanity 13/13, AI boundary 12/12, database 8/8 and Windows 9/9 SUCCESS; Flutter strict formatting failed and all downstream Flutter analyze/tests/wire/Web steps were skipped.
- New code-head Actions [46277668037](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46277668037) matches `d137326aec462552fae5eee206adc18f8ce5049f`. At 2026-11-29T15:18Z: repo-sanity 13/13 and AI boundary 12/12 SUCCESS; database migration/grants/RLS/replay/concurrency steps completed SUCCESS but job was still IN_PROGRESS during teardown; Flutter formatter was PENDING and Windows Flutter setup was IN_PROGRESS. No full CI pass is claimed.
- Cloud authoring has no pinned Dart/Flutter SDK; no local format/analyze/test/build result is claimed. A docs-only follow-up commit will trigger a fresh exact-head run.
- Next: inspect all latest-attempt jobs/steps on the final PR head. If all pass, separately review the full PR before wiring the captured-session repository into quiz submission and data-backed Progress. Keep PR #43 Draft and Issue #13 open; no default Auth/save-success, hosted learner proof, Pro-owned N4 content, Auth strategy, schema/RLS or release change.


## Issue #13 — remove accidental formatter output — 2026-11-29T16:09Z

- Run `core-20261129T1609Z-pr43-remove-formatter-output` is RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`; source fix commit `dd4825abd65c731123866705ec6fc5077d1ab2ee` (parent `a34789e0dcfcb9fa12b7aaec4f2d04aefad00390`); a subsequent docs-only commit records this checkpoint on the same branch; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Parent exact-head Actions [46277812360](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46277812360), attempt 1, matched `a34789e0dcfcb9fa12b7aaec4f2d04aefad00390`. Repo-sanity 13/13, AI boundary 12/12, database 8/8 and Windows 9/9 succeeded. Flutter failed at strict Dart formatting because three files had one accidental formatter-output line appended at EOF; analyze, tests, wire checks and Web build were skipped, not passed.
- Removed only those three trailing lines from `apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_attempt_repository.dart`, `apps/flutter_app/lib/features/quiz/domain/vocabulary_quiz_progress.dart`, and `apps/flutter_app/test/features/quiz/vocabulary_quiz_attempt_repository_test.dart`. No Dart logic, literals, assertions, owner/generation guards, score/progress rules, SQL or CI gates changed. Separate commit diff review confirmed exactly three one-line deletions; the remaining commit updates this status only.
- Full recursive parent/final source trees: 218 entries / 154 blobs / 64 trees, untruncated; identical path sets and mode/type pairs; exactly four intended blob paths changed and 150 unrelated blobs preserved. The source `create_tree` used exact parent `base_tree_sha=ab052e18136207faab212efe0f451df2d2ceb48d`; source tree `20ddcb4683f170cfd88144ad2c0e0943b7e07024`; one-parent commit. Source ref update used `expected_sha=a34789e0dcfcb9fa12b7aaec4f2d04aefad00390`, `force=false`. The docs-only successor used its exact parent tree and expected-head non-force update. Changed-blob readbacks and all 150 untouched blob SHAs were verified.
- Cloud authoring runtime has no Dart/Flutter executable; no local format/analyze/test/build result is claimed. Fresh exact-head Actions is required for the current PR #43 head; inspect every latest-attempt job/step. After green CI, separately review the captured-session quiz adapter and connect quiz submission/data-backed Progress. PR #43 stays Draft and Issue #13 stays open; no default save-success, hosted learner proof, Pro-owned N4 content, Auth/provider, RLS, merge or release change.

## Issue #13 — exact-head CI progress — 2026-11-29T16:18Z

- Current branch before this status-only update: automation/issue-13-n5-vocabulary-quiz, HEAD affb7fdacbc34b8e8d28f475a1629498e46febde. Exact-head Actions [46283171646](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46283171646), attempt 1, matches that SHA.
- Observed at 16:18Z: repo-sanity 13/13 and AI boundary 12/12 SUCCESS; database job IN_PROGRESS at migration/grants/RLS/replay/concurrency; Flutter strict format SUCCESS and analyze IN_PROGRESS, with full tests/wire/Web build pending; Windows pinned SDK setup IN_PROGRESS, with dependency resolution/release build/artifact pending. No full CI pass is claimed.
- This is the current-head CI observation only; the following status-only commit will require its own exact-head workflow verification. No additional source change is made. Next: inspect every latest-attempt job/step for the status successor; do not treat pending/skipped jobs as passing.

## Issue #13 — remove unused quiz-domain import — 2026-11-29T16:19Z

- Run core-20261129T1619Z-pr43-remove-unused-import; branch automation/issue-13-n5-vocabulary-quiz; parent HEAD 51cc5805ea55e5ffa6b3c4d4a779ed4b2bc8cc65; base main 61604bc21da64a0dd94dbb97ba3c4b1d035430a6.
- Exact-head Actions [46283171646](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46283171646), attempt 1, matched parent affb7fdacbc34b8e8d28f475a1629498e46febde. repo-sanity 13/13, AI boundary 12/12 and database 8/8 succeeded; Dart format succeeded. Flutter analyze failed on exactly one warning: unused import ../domain/vocabulary_quiz.dart in apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_attempt_repository.dart:1. Flutter tests/wire/Web build were skipped; Windows job was cancelled after the branch advanced.
- Removed only that unused import. No repository behavior, RPC parameters, owner/generation checks, tests/assertions, SQL, RLS or default app behavior changed.
- Full recursive parent tree: 218 entries / 154 blobs / 64 trees, untruncated. This follow-up changes only the source import and this status record; expected final tree retains all paths/modes/types and all other blobs. create_tree will use the exact parent tree; ref update will use expected_sha and force=false.
- Cloud authoring runtime has no Dart/Flutter executable; no local format/analyze/test/build result is claimed. Next: inspect every latest-attempt job/step on the new exact HEAD. No further source change while its CI is active. PR #43 remains Draft; Issue #13 remains open.


## Issue #13 — captured-session quiz submission UI — 2026-11-29T17:13Z

- Run `core-20261129T1713Z-pr43-captured-session-quiz-submit-ui`; branch `automation/issue-13-n5-vocabulary-quiz`; source commit [`8ae28953017c616d1c2e166512059cbfbaf9bbb0`](https://github.com/collab-TTAM/nihongo_daily/commit/8ae28953017c616d1c2e166512059cbfbaf9bbb0), parent `dbcb5e5b9e1e3f2840acf50b334d64ad16ab8f86`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- The completed N5 quiz round now creates one immutable owner-free attempt (secure UUIDv4 + canonical UTC time) and calls the existing `submit_vocabulary_quiz_attempt(p_request)` adapter only through a caller-injected `CapturedReadyQuizSession`. The default provider is null; no fake Auth, URL/key input, local save-success or client-supplied owner/score was added. Saved success requires a validated server receipt and a still-current captured generation.
- A retryable transport failure retains the same event ID and exact payload for explicit retry while the route remains mounted. Late responses after account/generation change are discarded; an unresolved attempt cannot be resent under another account or replaced by a new round. The pending attempt is not durable across route exit/process restart. `/progress` remains the honest no-history state and is the next independent quiz increment.
- Changed paths: `apps/flutter_app/lib/features/quiz/application/vocabulary_quiz_provider.dart`, `apps/flutter_app/lib/features/quiz/presentation/vocabulary_quiz_screen.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart`, `apps/flutter_app/README.md`, `docs/QUIZ_ATTEMPTS.md`, `docs/QUIZ_PROGRESS_RULES.md`, and this status record.
- Added widget coverage for default no-session/no-save behavior, one validated server receipt, exact-payload idempotent retry after a redacted transport failure, and late receipt rejection after generation change. Exact-head CI for the new source is pending; parent Actions [46283447178](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46283447178) passed all five jobs/every returned step on parent HEAD `dbcb5e5b9e1e3f2840acf50b334d64ad16ab8f86`, not this source commit.
- Cloud authoring has no Dart/Flutter SDK; no local format/analyze/test/build is claimed. No Pro-owned N4/content, Auth strategy/provider, SQL/RLS, frozen contract, main, merge, hosted dispatch, deployment or release changed. Next: verify every latest-attempt job/step on the final PR HEAD, fix only observed diagnostics, then wire captured history/projection into the data-backed Progress screen.


## Issue #13 — exact-head QA inventory correction — 2026-11-29T17:23Z

- Exact final-source Actions [46289283032](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46289283032), attempt 1, matched `2f397a6f789457d5aa9dc1196a9d241d52bc6caa` and completed FAILURE. Latest-attempt jobs: ai-boundary SUCCESS, database SUCCESS, repo-sanity FAILURE, Flutter SKIPPED and Windows SKIPPED because the repo-sanity dependency failed. The repo-sanity log reports exactly `QA check failed: missing test anchor: quiz-ui`; 34 contract tests and the bundled/canonical N5 byte comparison passed. No Flutter analyzer/test/build pass is claimed for this run.
- Root cause: the existing QA anchor still named the prior widget-test title after the test was clarified to assert the default no-session/no-save behavior; the newly added captured-session submit/retry/late-generation cases were not yet represented in the QA inventory.
- Corrective change: update the `quiz-ui` anchor/scope/limitation, add a distinct `quiz-submit-ui` automated-baseline case with three exact widget-test anchors and explicit fixture/hosted limitations, and update the QA/security matrix documentation count/table. No test, assertion, required CI gate, release gate or security control was weakened.
- Next: run the full exact-head CI after this inventory correction; inspect every latest-attempt job and step. If Flutter format/analyze/tests fail, fix only observed diagnostics. Keep PR #43 Draft and Issue #13 open; no hosted learner evidence or Personal Alpha claim.


## Issue #13 — exact-head Dart formatter diagnostic — 2026-11-29T17:25Z

- Exact-head Actions [46289403620](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46289403620), attempt 1, matched source HEAD `a62a4d0a3f5cf12f70e261d6a5cc3403e4f4fc38`: repo-sanity, AI boundary and database SUCCESS; Flutter FAILED at strict Dart format; Windows was still in progress at the first observation. Flutter log names only `lib/features/quiz/application/vocabulary_quiz_provider.dart` and `test/features/quiz/vocabulary_quiz_screen_test.dart` as formatter changes; analyze, tests and Web build were skipped. No Dart/Flutter result is claimed beyond the observed formatter output.
- Diagnostic commit [`06a455e023973b5f22c9b85d17d0f3e6156b78c8`](https://github.com/collab-TTAM/nihongo_daily/commit/06a455e023973b5f22c9b85d17d0f3e6156b78c8) temporarily extends the existing strict format step to print the exact pinned formatter diff only after a failure. It still exits nonzero and preserves the gate; no tests are skipped/softened by this change. At this checkpoint no Actions run was yet visible for the diagnostic head.
- Next: retrieve the diagnostic run's Flutter job log, apply only the formatter-produced hunks to the two reported Dart files, restore the original one-line strict format command, then verify a fresh exact-head full CI. PR #43 stays Draft; no hosted or Personal Alpha proof.


## Issue #13 — exact Dart formatter output applied — 2026-11-29T17:30Z

- Exact-head Actions [46289791668](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46289791668) on `237d35c80676aeef7f422e40148165bd287d6423`: repo-sanity, database and AI boundary SUCCESS; Flutter FAILED only at strict Dart format; Windows was still in progress at the last complete job snapshot. The failure-only diagnostic emitted the exact pinned formatter diff for `vocabulary_quiz_provider.dart` and `vocabulary_quiz_screen_test.dart`.
- The exact formatter hunks are now applied to those two files. The temporary diagnostic is removed by restoring the original `.github/workflows/ci.yml` blob from source HEAD `a62a4d0a3f5cf12f70e261d6a5cc3403e4f4fc38`; the original strict one-line `dart format --output=none --set-exit-if-changed .` gate is restored unchanged. No analyzer/test/build pass is inferred from the failed formatter run.
- Next: inspect a fresh full CI on the final post-format HEAD. If formatter passes, proceed to analyzer and widget tests; do not merge until all required exact-head jobs/steps succeed and separate review/acceptance is complete.


## Issue #13 — captured quiz session analyzer correction — 2026-11-29T18:08Z

- Core worker on `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `5ac570572f414da813965c4baf64dff041c6a13e`, base `main` `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Resumed PR #37 first; its exact-head CI [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) succeeded across all six jobs/every returned step.
- PR #43 exact-head Actions [46290102157](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46290102157) matched the parent and completed with repo-sanity, database, AI-boundary and Windows SUCCESS. Flutter format passed; Flutter analyze failed on three string-concatenation infos and three test type errors because `QuizSessionCurrentCheck` now requires captured owner ID and generation. Flutter tests and downstream browser/Web checks were skipped after analyze failure.
- Changed only `apps/flutter_app/lib/features/quiz/application/vocabulary_quiz_provider.dart` and `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart` plus this status. UUID formatting now uses interpolation; the three TEST ONLY captured-session callbacks assert the expected owner and generations 4/5/6, including the late-response switch guard. Existing test scenarios/assertions, request payload, persistence, Auth/default activation, SQL/RLS and Pro-owned N4 scope are unchanged.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; local format/analyze/test/build were not run. New exact-head CI is the verification gate; no test/build pass is claimed yet.
- Next: inspect every latest-attempt job and step for the new exact HEAD; fix only observed failures. Keep PR #43 Draft and Issue #13 open until durable retry/restart, Progress and hosted learner acceptance are complete.

## Issue #13 — strict Dart formatter correction — 2026-11-29T19:12Z

- Exact-head Actions [46293624517](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46293624517), attempt 1, matched `6a7f032f41cfd0948a14b534193ea7da34c05e69`. `repo-sanity` (13/13), `ai-boundary` (12/12), `database` (8/8) and `windows` (9/9) completed SUCCESS. Flutter failed only at the unchanged strict Dart formatter because it would change `test/features/quiz/vocabulary_quiz_screen_test.dart`; Flutter analyze, tests, wire checks and Web build were skipped. No full-CI pass is claimed.
- Corrected only the two continuation-indentation lines in the captured-session owner/generation test callbacks in that file, applying the pinned formatter's expected four-space continuation alignment. Test logic/assertions and all other source remain unchanged.
- Cloud authoring runtime has no pinned Dart/Flutter SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run is required. PR #43 remains Draft and Issue #13 remains open; durable restart retry, integrated Progress and hosted learner acceptance remain incomplete.
- Next: inspect every latest-attempt job and step for the new exact HEAD; fix only observed failures, then continue the durable quiz-history/Progress integration without touching Pro-owned N4 content.


## Issue #13 — durable quiz attempt journal — 2026-11-29T22:14Z

- Run `core-20261129T2214Z-pr43-durable-quiz-journal`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `b5bf95ac0ff77bb1db7e28c341681e7b422cbffd`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added versioned `nd-quiz-journal-1` owner-partitioned pending-attempt storage. Native Windows/macOS/iOS/Linux uses a process-shared file lock, flushed same-directory temporary file, recoverable backup rename and strict bounded state. Web uses IndexedDB read/modify/write inside one readwrite transaction. The journal stores immutable owner-free quiz request snapshots; owner ID is only the local partition key. No access/refresh token, URL, anon key, client score or server correctness is stored.
- `CapturedVocabularyQuizAttemptRepository.submit` now persists the exact event ID/payload before dispatch, retains it after uncertain transport or malformed receipt, and acknowledges it only after a strictly validated server receipt and a still-current captured owner/generation. A storage write failure prevents the RPC. `loadPendingAttempts` returns an owner/generation-bound snapshot for explicit recovery; account B cannot enumerate account A's pending records.
- Added native disk restart/owner isolation/exact replay/changed-input conflict/acknowledgement/corruption/storage failure/concurrent-instance and interrupted-backup-recovery tests; real Chromium IndexedDB close/reopen, owner/conflict and concurrent readwrite tests; and repository tests for write-before-dispatch, uncertain response retention, receipt-only acknowledgement, acknowledgement-failure replay and A/B late-response isolation. CI adds a Chrome IndexedDB test step and a Windows filesystem test step.
- Updated `docs/QUIZ_ATTEMPTS.md`, `docs/QUIZ_PROGRESS_RULES.md`, QA inventory and `docs/QA_SECURITY_MATRIX.md`. QA baseline count is 34; this is test inventory, not live integration evidence.
- Cloud authoring runtime has no pinned Dart/Flutter SDK; no local format/analyze/test/build pass is claimed. Exact-head GitHub Actions must run on the new commit and every latest-attempt job/step must be inspected. No hosted workflow was dispatched.
- Limitation: the pending-replay UI is not yet wired to `vocabularyQuizPendingAttemptsProvider`; process-restart persistence is available to the captured-session repository but is not yet visible to a learner. Default Auth/session provider remains null and no save-success is simulated. Hosted signed-JWT A/B, PostgREST/RLS, physical multi-device sync, Progress dashboard, Pro-owned N4, production deployment and Personal Alpha release remain outstanding.
- No SQL/migration/RLS/frozen API contract, Auth/provider strategy, default Auth activation, N4/content/manifest/README, AI spend, production data or release gate changed. Next: wire a manual pending-attempt recovery panel to the captured owner/generation snapshot, then connect validated history/projection to Progress.


## Durable quiz journal CI checkpoint — 2026-11-29T22:38Z

- Feature commit: `19ede2979cf41a34d236e6abe437c4e4d1ca44de`. Formatter-diagnostic workflow commit: `239b2f12329e6c986230671ac3350f52b0ce3ec8`. The diagnostic step runs only after the strict formatter gate fails; it does not continue the gate or make the job green.
- Exact-head Actions [46318033907](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46318033907) on `19ede297`: repository sanity, AI boundary and database jobs succeeded; Flutter strict Dart format failed; the subsequent Windows job was cancelled by the diagnostic follow-up push. Analyze, tests and builds were not accepted from this run.
- Exact-head Actions [46318197137](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46318197137) on `239b2f1`: repository sanity, AI boundary and database jobs succeeded. Flutter strict formatter failed on 11 Dart files; the failure-only diagnostic step completed and emitted exact formatted source for those 11 files. Flutter analyze, full tests, Chromium IndexedDB test, SRS/Kanji checks and Web build were skipped because the strict gate failed. Windows completed the newly added journal test step but failed to compile the test fixture: `VocabularyQuizAttempt` and `VocabularyQuizAttemptAnswer` were not imported from `vocabulary_quiz_progress.dart`; zero tests ran and the Windows release build was skipped. This is a test-source import failure, not a passing storage test.
- Applied the SDK-produced formatter output to the 11 reported Dart files, with no logic/assertion changes. The repository error mapping now treats a corrupt local journal as non-retryable rather than offering a retry that cannot repair corrupt state.
- Next exact-head Actions run must execute strict format, analyze, full tests, Chromium IndexedDB, SRS/Kanji checks, Web release build, Windows filesystem journal test and Windows release build. Do not merge until all required jobs and steps on the same latest HEAD succeed.

- Formatter output from run `46318197137` was applied in commit `339c14a1af43bbde667a9597f8804c7cc80395c7`. The next source commit adds the missing model imports to the native/browser journal tests and the screen test helper, then reruns the complete exact-head workflow.


## Durable quiz journal analyzer checkpoint — 2026-11-29T22:42Z

- Exact-head Actions [46318497106](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46318497106) on `e3aad31a364a1203bfee85de07877321400e43ba`: repository sanity, AI boundary and database jobs succeeded; Dart strict format passed (51 files, 0 changed). Flutter analyze failed on exactly two findings: unused `vocabulary_quiz.dart` import in the journal file and `prefer_function_declarations_over_variables` for the local repository factory in `vocabulary_quiz_screen_test.dart`. Full Flutter tests, Chromium IndexedDB, SRS/Kanji checks and Web build were skipped. Windows was still in Flutter setup when this correction was prepared; no Windows result is counted from this run.
- Prepared fixes remove the unused import and declare the local factory as a function. No behavior/assertion changes. The next commit includes these fixes and this checkpoint; exact-head CI must rerun all five jobs.


## Native journal same-process concurrency correction — 2026-11-29T22:46Z

- Exact-head run `46318497106` on `e3aad31a364a1203bfee85de07877321400e43ba` exposed that the OS file lock alone did not serialize two journal instances in the same process: the Windows test expected two pending attempts and read one.
- `FileQuizJournalTransactions` now takes a static per-path asynchronous mutex before the OS file lock. This serializes same-isolate instances and retains the OS lock for other processes. The existing concurrent-update test remains the acceptance check; no test was removed or weakened.
- Analyzer findings from the same run were corrected in `f8197cf15a50015a485ff23a908441afe56ffb8d`. The mutex and corresponding documentation are prepared for the next commit. No exact-head CI result exists yet for that mutex change.


## Durable quiz journal — Windows write-path failure diagnosis — 2026-11-29T23:20Z

- Exact-head Actions [46318824502](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46318824502), attempt 1, matches `d1e5cccb7da1e81ea96d1fa87d65fabf7e07dd17` and completed with two failed jobs. `repo-sanity` (13/13), `database` (8/8) and `ai-boundary` (12/12) succeeded.
- Flutter failed the strict Dart 3.35.4 formatter on exactly `lib/features/quiz/data/vocabulary_quiz_attempt_journal_io.dart` and `test/features/quiz/vocabulary_quiz_screen_test.dart`; Flutter analyze, full tests, Chromium IndexedDB, SRS/Kanji wire checks and Web release build were skipped.
- Windows ran the native journal test file: 2 expected-failure cases passed; 5 write-path cases failed with the safe wrapper `VocabularyQuizJournalFailure(unavailable)` at the transaction catch. The Windows release build was skipped. The current wrapper intentionally hides the underlying OS exception, so the exact filesystem cause is not yet known.
- Applied only the pinned formatter output to those two Dart files. Added debug-assert-only native write-stage diagnostics that report stage, exception type and numeric OS error code; they never print filesystem paths, journal payloads, Auth data or tokens and are absent from release builds. Existing safe user-facing error remains unchanged; all seven Windows journal assertions are retained.
- No Flutter/Windows SDK is available in the cloud authoring runtime; no local Dart/Flutter format/analyze/test/build result is claimed. Next: inspect the fresh exact-head CI's Windows diagnostic, fix the observed filesystem operation, then require all five jobs and all required steps to succeed before advancing the Quiz UI or merge.
- No Auth/provider strategy, SQL/RLS, N4/Pro content, default Auth/save-success behavior, hosted secrets/dispatch, production, merge or release changed.


## Post-write review correction — 2026-11-29T23:22Z

- Separate review of commit `5e43a696ee15841973bc0ffa3a1c6c70a2134c71` found that the replacement `_writeAtomic` method had been inserted while the previous method body remained orphaned below the new diagnostic helper. The intermediate commit has no CI result and is not accepted.
- Removed the orphaned duplicate body; the single `_writeAtomic` implementation now owns the staged debug-only error diagnostic. The pinned formatter changes to the two CI-reported Dart files are retained. No test/assertion was removed or weakened.
- Require fresh exact-head format/analyze/tests/Chromium/Web/Windows CI on the correction commit; do not count any intermediate or parent result.


## Durable quiz journal — transaction-stage diagnostics — 2026-11-30T00:14Z

- Exact-head Actions [46322744019](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46322744019), attempt 1, matches `7d7d84f5f062a49e4637724010b6f075800b70c6`. Repo-sanity (13/13), database (8/8) and AI boundary (12/12) succeeded. Flutter format/analyze succeeded but the full suite failed with 150 passed / 5 failed / 1 skipped; all five failures were native journal write paths surfaced as safe `unavailable`. Windows native journal test likewise had 2 passed / 5 failed. Chrome IndexedDB, SRS/Kanji wire checks and Web/Windows release builds were skipped after the failures.
- The previous diagnostic only ran inside `_writeAtomic`; no stage/type/OS-code output appeared in the CI log, so the failing filesystem operation is not yet identified. Added an optional diagnostic callback and stage tracking around directory creation, process lock, OS lock, backup recovery, state read, transaction callback and atomic replacement. The test helper prints only stage, exception type and numeric OS error code; it never prints paths, payloads, Auth data or tokens. Production construction leaves the callback unset and the public safe error is unchanged.
- Strengthened the existing filesystem-failure regression to assert that diagnostics report `create-directory:FileSystemException` without including the path. Existing restart, owner isolation, replay/conflict, same-process concurrency, interrupted-backup recovery, corruption and storage-failure assertions remain.
- No pinned Flutter/Dart SDK or Windows runtime is available in the cloud authoring environment; no local format/analyze/test/build pass is claimed. Next: inspect the fresh exact-head Windows diagnostic and full Flutter suite, fix only the identified operation, then require all five jobs and all steps to succeed before UI recovery/Progress work.
- No Auth/provider strategy, SQL/RLS, N4/Pro paths, hosted secrets/dispatch, default save-success activation, merge, deployment or release changed.


## Quiz journal empty-state correction — 2026-11-30T01:13Z

- Core run `core-20261130T0113Z-pr43-empty-journal-mutable-decode`; branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD `126798114891b3a3cfc72083863bf1922de32d66`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46328569304](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46328569304), attempt 1, completed FAILURE on this parent: repo-sanity, database and AI boundary passed; Flutter had 150 passed / 5 failed / 1 skipped; Windows journal test had 1 passed / 6 failed. Both platform logs report `UnsupportedError` at `apply-transaction` for enqueue/read-write paths; the filesystem regression expected the base `FileSystemException` type while Windows emitted the valid `PathExistsException` subtype.
- Root cause found in the native journal decoder: `_decode(null)` returned an immutable `const []`, but `enqueue` appends to the decoded record list. Change the empty state to a fresh mutable typed list. Make the diagnostic regression assert the stable `FileSystemException` superclass and retain the path-redaction assertion; add an empty-read-before-first-enqueue regression. No storage fallback, weakened atomicity, skipped assertion or success simulation.
- Intended paths: `apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_attempt_journal.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_attempt_journal_io_test.dart`, and this status document. Cloud runtime lacks the pinned Flutter/Dart SDK and Windows runtime; local format/analyze/test/build are not claimed. Fresh exact-head GitHub Actions is the required verification.
- This correction does not activate Auth/save-success, alter SQL/RLS/provider strategy, touch N4/Pro content, merge, deploy or claim Personal Alpha. Next inspect every latest-attempt job/step on the final commit; only after full CI and separate diff review continue the quiz recovery/Progress UI integration.


## Quiz journal diagnostic redaction — 2026-11-30T02:05Z

- Exact-head Actions [46334099030](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46334099030) matched `debe4fcb74336cff08d3bee1a56315bf90973ebb` and completed FAILURE. Repo-sanity (13/13), database (8/8) and AI boundary (12/12) succeeded. Flutter strict format/analyze succeeded but the full suite had 154 passed / 1 failed / 1 skipped; Windows native journal had 6 passed / 1 failed. Both failures were the same existing path-redaction regression: the optional diagnostic callback received the raw filesystem exception, whose string contained the absolute test journal path. Chromium/Web and Windows release builds were skipped after the failures.
- Fixed the diagnostic boundary: file-system errors are now converted to a path-free `FileSystemException` with a fixed message and preserved numeric OS error code; other diagnostic failures expose only their exception type. The callback remains optional, diagnostic exceptions remain non-fatal, and public journal failures stay mapped to the fixed `unavailable` code. No raw path, payload, Auth data or token is passed to the diagnostic callback.
- Strengthened the regression to assert a null diagnostic path, preserved OS error code and path-free string. Changed paths: `apps/flutter_app/lib/features/quiz/data/vocabulary_quiz_attempt_journal_io.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_attempt_journal_io_test.dart`, and this document.
- Cloud authoring runtime has no pinned Flutter/Dart SDK or Windows OS; no local format/analyze/test/build result is claimed. Fresh exact-head Actions must verify strict Dart format, analyze, all Flutter tests, Chromium IndexedDB, SRS/Kanji wire checks, Web release build, native Windows journal tests and Windows release build. Keep PR #43 Draft and #13 open until exact-head CI and separate review pass; then continue pending-recovery UI/Progress integration.
- No Auth/provider strategy, SQL/RLS, N4/Pro-owned content, hosted secrets/dispatch, default Auth/save-success activation, merge, deployment or release changed.


## Manual quiz pending-recovery panel — 2026-11-30T03:30Z — source CI passed

- Core run `core-20261130T0307Z-pr43-pending-recovery-panel`; PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; source commit `e37709e827272d470b8512b0a334d2b56f5fb8f4`, parent `7809f1c00d0584909b02c82dc6a1f8823edccfdd`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added a manual `/quiz` recovery panel backed by the existing owner-partitioned durable journal and `vocabularyQuizPendingAttemptsProvider`. It is absent without a current caller-owned ready session, and lists only the captured owner's pending attempts. Explicit retry reuses the exact immutable event ID/payload; the existing repository acknowledges only after a validated server receipt and current owner/generation check. Late session changes leave the record pending; errors are redacted. No automatic/background sync or default Auth/save-success behavior was added.
- Changed paths: `apps/flutter_app/lib/features/quiz/presentation/pending_attempts_panel.dart`, `apps/flutter_app/lib/features/quiz/presentation/vocabulary_quiz_screen.dart`, `apps/flutter_app/test/features/quiz/vocabulary_quiz_screen_test.dart`, `qa/matrix.json`, `docs/QA_SECURITY_MATRIX.md`, `docs/QUIZ_ATTEMPTS.md`.
- New widget coverage: A/B owner isolation and receipt acknowledgement; exact immutable retry after transient failure; late response after session change; redacted journal read failure/reload; 320px at 200% text. The existing no-session test also asserts that the panel is absent.
- Exact-source-head Actions [46346956942](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46346956942) completed SUCCESS on `e37709e827272d470b8512b0a334d2b56f5fb8f4`, attempt 1. All five jobs succeeded: repo-sanity 13/13, AI boundary 12/12, database 8/8, Flutter job SUCCESS and Windows job 10/10. Flutter strict format reported 52 files / 0 changed; analyze reported no issues; full Flutter suite reported 160 passed / 1 skipped (the browser-only IndexedDB test is exercised by the separate Chrome step, which passed); Chrome IndexedDB, SRS/Kanji wire checks and Web release build passed. Windows native journal verification and Windows release build passed. The only skipped step was the failure-only formatter diagnostic; no CI job was skipped.
- This is component/widget and same-device recovery evidence only. PR #43 remains Draft and Issue #13 remains open. `/progress` is still the explicit no-history screen; no hosted signed-JWT/PostgREST/RLS learner evidence, multi-device reconciliation or real learner journey is claimed. The app-default captured session remains null.
- PR #37 remains open/Draft on `automation/issue-22-atomic-review` at `03840d8badfed20a0feaa3ca656df1d270fe7c7c`; exact-head CI [46107014884](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46107014884) succeeded, but protected hosted A/B/JWT/PostgREST/RLS and real Windows Credential Manager process-restore acceptance have not been dispatched/observed. No staging secrets were read.
- Next: wire the existing captured-session `loadAllHistory(level)` and pure current-content projection into a real owner/generation-guarded `/progress` dashboard. Keep recall evidence distinct from certified mastery; do not grant SRS, study-minute or Daily Plan credit. Then complete the protected hosted A/B and Windows process-restore gates when the approved staging environment is ready.


## Captured-session quiz Progress dashboard — 2026-11-30T09:52Z

- Core run `core-20261130T0952Z-pr43-progress-dashboard`; branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD `9a8972f43d0c3107cbdcd3628bd6bb842efae327`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Source commits: `238b8c0b433db05c559c6e12513f706f481c1d48` (Progress provider/screen/tests/QA) and `81b5de424b6acb4e5baf5e5a894879a50eabd9a2` (unused import and stale handoff documentation correction).
- Connected `/progress` to `vocabularyQuizProgressProvider`, which requires the caller's current `CapturedReadyQuizSession`; the app-default provider remains null. The provider loads the selected current quiz source, builds every deterministic ten-question batch, calls the existing bounded read-only `loadAllHistory(level)` adapter, checks owner/generation identity, and projects only server-validated answers matching current item ID, content version, ordered choices and answer key.
- Added Vietnamese dashboard metrics for saved attempts, current-content answer/correct counts, practiced/unpracticed items, latest-answer review candidates and `nd-quiz-recall-1` evidence. Added explicit no-session, loading, retryable safe error, empty history, changed-session and unavailable-content states. N4 remains unavailable in the core bundled repository; no Pro-owned N4 files were touched.
- Added `apps/flutter_app/test/features/quiz/progress_screen_test.dart`: no-session/no-personal-history, matching an item in batch 2 of 12, N4-unavailable without N4 history RPC, redacted retry and late response after account change. Updated `qa/matrix.json`, `docs/QA_SECURITY_MATRIX.md`, `docs/QUIZ_PROGRESS_RULES.md` and `docs/QUIZ_ATTEMPTS.md`.
- Local Flutter/Dart SDK is not available in the cloud authoring runtime; no local format/analyze/test/build pass is claimed. Fresh exact-head GitHub Actions is required for strict format, analyze, full Flutter tests, Chrome IndexedDB, SRS/Kanji wire checks, Web release build, Windows journal tests and Windows release build. The source push triggered CI; inspect the complete latest attempt on the final PR HEAD before accepting this increment.
- This is component/widget integration only. No hosted signed-JWT/PostgREST/RLS learner proof, Windows hosted fresh-process restore, physical multi-device sync or complete learner journey is claimed. No Auth/provider strategy, SQL/migration/RLS, default Auth/save-success, N4/Pro content, AI spend, production data, merge, deployment or release changed. No staging secrets were read and no hosted workflow was dispatched.
- Next: inspect all exact-head Actions jobs/steps; fix any failure without weakening assertions; then complete protected hosted A/B + Windows process-restore acceptance and remaining #18 learner journey gates.


## Progress dashboard QA inventory correction — 2026-11-30T12:23Z

- Core run `core-20261130T1214Z-pr43-progress-widget-tests`; branch `automation/issue-13-n5-vocabulary-quiz`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Source/test correction commit `c5166e907a25285f0a7804826b7a45ebc4c8c3d8`; formatter-only follow-up `2e7a31f12b393ca888ed56bf8fd142eb0bf9599f`.
- Exact-head Actions [46417424307](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46417424307) on `c5166e9` and [46417587757](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46417587757) on `2e7a31f` both completed FAILURE at `repo-sanity`: `quiz-progress-empty-state` still referenced the two removed app-test names. `ai-boundary` and `database` succeeded on both attempts; `flutter` and `windows` were skipped, so neither run verifies the widget correction or builds.
- Corrected `qa/matrix.json` anchors to the current no-session app tests; clarified the pure projection limitation (fixture derivation is not hosted RPC/JWT/RLS evidence) and the empty-state scope. Updated `docs/QA_SECURITY_MATRIX.md` to describe these two automated baselines accurately. The five captured-session Progress widget cases remain in the pending integration case and retain their owner/generation and late-response assertions.
- The source diff review also caught and corrected Dart indentation and a long test declaration in formatter follow-up `2e7a31f`. No test was removed, no Auth/save-success default was enabled, and no SRS/mastery credit was introduced.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build pass is claimed. This commit triggers a fresh exact-head CI run. Inspect all latest-attempt jobs and steps before accepting; the earlier failures are not passes.
- No SQL/migration/RLS/Auth strategy/provider, hosted secret/dispatch, N4/Pro content, production, merge, deployment or release change. PR #43 remains Draft and Issue #13 remains open; PR #37 remains separate and N4 ownership remains with Pro.
- Next: verify exact-head repo-sanity, Flutter format/analyze/full tests, Chrome IndexedDB, SRS/Kanji wire checks, Web release build and Windows journal/release build. Then continue hosted A/B and full learner journey gates; do not claim Personal Alpha from component CI.


## Progress dashboard formatter syntax correction — 2026-11-30T12:25Z

- Core run `core-20261130T1225Z-pr43-progress-test-syntax`; branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD `61fd9340f061f01cede6b42c921ffe0d7bf19c09`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46417871805](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46417871805), attempt 1, matches the starting HEAD. Repo-sanity, database and AI boundary succeeded. Flutter strict format failed to parse `apps/flutter_app/test/app_test.dart`: the wrapped `testWidgets` callback had lost the opening parenthesis before `tester`; Flutter analyze/tests and downstream Chrome/wire/Web steps were skipped. Windows was still running at the last observation, so no all-job result is claimed.
- Corrected the callback to `(tester) async {` and the matching `},` closure in the existing no-session test. All no-session/no-history/no-CTA assertions remain; no test or gate was removed.
- No pinned Flutter/Dart SDK is available in the cloud authoring runtime. This is a source correction based on the exact CI parser diagnostic; no local format/analyze/test/build pass is claimed. Fresh exact-head CI is required for format, analyze, full tests, Chromium IndexedDB, SRS/Kanji wire checks and Web/Windows builds.
- No Auth/provider strategy, SQL/migration/RLS, hosted secrets/dispatch, N4/Pro content, default Auth/save-success, production, merge, deployment or release change. PR #43 remains Draft and Issue #13 remains open.
- Next: inspect all jobs and required steps on the corrected exact head; then resume the next sequential integration item only after CI and separate diff review.


## Headless Web preview launch smoke — 2026-11-30T23:13Z

- Core run `core-20261130T2313Z-pr43-web-release-smoke`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `fad2398c49cd31c29b1efbbcf917384f49c5e303`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added `scripts/smoke_flutter_web.py`: serves the exact Flutter Web build on loopback only, launches headless Chromium with a temporary isolated profile and bounded virtual time, then requires successful bootstrap/compiled-entrypoint responses and a mounted Flutter host. The static server resolves every request inside the build root and returns a not-found path for symlink escapes. No remote URL, learner configuration, secret, network dependency or new package is introduced.
- Added nine standard-library tests in `scripts/test_web_release_smoke.py` for artifact completeness, host/entrypoint validation, nonzero browser exit, loopback-only URL enforcement and symlink containment. The test imports `smoke_flutter_web` from its sibling script directory, matching the direct CI invocation. Repo-sanity executes the unit suite; the Flutter job runs the real smoke after `flutter build web --release` and before artifact upload.
- QA inventory now contains 36 cases and tracks both new CI steps. `browser-windows-smoke` remains a pending release gate; this baseline does not claim interactive navigation, responsive/manual browser coverage, Windows executable launch, hosted Auth or a learner journey.
- Prior exact-head CI [46418459820](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46418459820) completed all five jobs successfully on parent `fad2398`; all 61 required returned steps succeeded. One failure-only formatter diagnostic step was conditionally skipped. New-source Python/Chromium execution and all Flutter/Web/Windows checks remain pending the new exact-head Actions run; cloud authoring has no pinned Flutter SDK and no local Flutter result is claimed.
- Paths: `.github/workflows/ci.yml`, `scripts/smoke_flutter_web.py`, `scripts/test_web_release_smoke.py`, `qa/matrix.json`, `docs/QA_SECURITY_MATRIX.md`, `docs/PROJECT_STATUS.md`. No N4/Pro content, Auth/provider, schema/RLS, secrets/hosted dispatch, dependency, production, merge or release change.
- Next: inspect every job and step on the final exact HEAD; correct any observed Chromium/Flutter failure without weakening the assertions. Then continue the protected hosted A/B/Windows restore and physical two-device gates.


## N5 grammar recognition quiz — 2026-12-01T08:10Z

- Core run `core-20261201T0810Z-pr43-n5-grammar-quiz`; branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD `fda8bd4b21aa52fdacec499b8174e1904ef718c8`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Added the `/grammar` N5 recognition exercise. The app asset `apps/flutter_app/assets/curriculum/n5/grammar.json` is an exact copy of canonical `data/n5/grammar.json` (10 active rows, 10 distinct patterns and 10 distinct Vietnamese meanings); the canonical content file is unchanged.
- Added a bounded strict decoder for known fields, UUIDs, versions, difficulty, related IDs, text lists and examples. The deterministic builder preserves source order, rotates the correct slot, uses only three other active same-level source patterns as distractors, and fails closed on duplicate active patterns/meanings or fewer than four eligible rows. Each answer is accepted once and advancement requires an answer.
- The UI presents Vietnamese meaning, Japanese pattern choices, source explanation, usage notes, common mistakes and original examples. N4 is explicitly unavailable; there is no N5 fallback. This route is local-only and does not persist grammar attempts, claim mastery, modify SRS, or grant study/plan minutes. The app default Auth provider and vocabulary save behavior are unchanged.
- Added domain, decoder, asset-provenance and widget tests in `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`; QA inventory increases to 37 with the new `grammar-quiz` anchor. Added `docs/GRAMMAR_QUIZ.md` and updated the Flutter/QA handoff.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run is required. No Pro-owned N4/data/manifest/content tests/docs, API/schema/RLS, Auth/provider, secrets, production, merge, deployment or release changed.
- Next: inspect every latest-attempt job and step on the final PR #43 HEAD; fix only observed diagnostics while preserving assertions. Keep PR #43 Draft and #13 open pending grammar linguistic review, durable/server-backed grammar attempts if required, hosted learner evidence and remaining Personal Alpha gates.


## N5 grammar quiz formatter repair — 2026-12-01T08:24Z

- Core run `core-20261201T0810Z-pr43-n5-grammar-quiz`; branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `976624538d984b1c4c317a8c6d6c2096fa0fbbb6`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46606534559](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46606534559), attempt 1: repo-sanity, AI boundary and database succeeded; Flutter strict formatting failed and printed exact `dart format` output for four new Dart files; Windows remained in progress. Analyze/tests/wire/Web were not reached after the format failure. No full CI pass is claimed.
- Applied only the formatter output to `grammar_quiz_repository.dart`, `grammar_quiz.dart`, `grammar_quiz_screen.dart` and `grammar_quiz_test.dart`. No assertion, test case, production behavior or CI gate changed. No local Flutter SDK is available in the cloud authoring runtime.
- Parent recursive tree was 238 entries / 174 blobs, untruncated. The follow-up commit changes only those four existing Dart blobs; no path/mode/type changes, no N4/Pro content or other blob changes. The exact new commit SHA and full tree audit are recorded in PR #43.
- Next: inspect every job and required step on the fresh exact-head CI after this formatting-only commit. Keep PR #43 Draft and #13 open.


## N5 grammar widget test harness correction — 2026-12-01T09:11Z

- Exact-head Actions [46606856371](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46606856371) matched PR #43 HEAD `8db72cba0bb2b212b6efa50c29961ac1197d84f9` and completed FAILURE: repo-sanity, AI boundary, database and Windows succeeded; Flutter format/analyze succeeded, but five grammar widget tests failed. The remaining Flutter tests, Chromium IndexedDB, wire checks, Web build and browser smoke were skipped after the test failure.
- Inspected the failed Flutter job log. The test harness mounted `GrammarQuizScreen` directly under `MaterialApp` without the `Scaffold`/Material ancestor provided by the real `AppShell`; the `DropdownButton` raised “No Material widget found”. Scrollable-page controls were also tapped without first scrolling them into view, causing off-viewport hit tests and cascading missing-feedback assertions.
- Corrected only `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`: mount the screen under a test `Scaffold` and route all test taps through `_tapVisible`, which calls `ensureVisible` before tapping. Existing domain, N4-unavailable, feedback, retry, completion/restart and 320px assertions remain; production code is unchanged. The real router was reviewed and already supplies `AppShell`'s `Scaffold`.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. Fresh exact-head Actions is required before accepting this correction.
- No N4/Pro content, Auth/provider, API/schema/RLS, secrets, hosted workflow dispatch, production, merge, deployment or release changed.
- Next: inspect every latest-attempt job and required step on the corrected exact HEAD; fix only new observed failures. Keep PR #43 Draft and Issue #13 open for the remaining user-owned history/mastery/weak-point acceptance and Personal Alpha evidence.


## N4 unavailable grammar fixture correction — 2026-12-01T09:19Z

- Follow-up exact-head Actions [46614809123](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46614809123) on parent `3c3ea5db906138e3be3a47358ccbe8718906e356`: repo-sanity, AI boundary and database succeeded; Flutter format/analyze succeeded and 176 tests passed, with one grammar N4-unavailable widget test failing. The earlier Scaffold/scroll harness correction resolved the other four failures. Flutter downstream Chromium/wire/Web steps were skipped after this remaining test failure; Windows was still running at the last observation.
- The remaining test injected a memory repository that returned N5 entries for every requested level, so the UI correctly reported a generic source/level mismatch rather than the dedicated N4-unavailable state. Corrected only that TEST ONLY fixture to throw `GrammarQuizContentUnavailable('N4')` for N4 and return N5 entries only for N5. The existing assertion that only N4 was requested remains unchanged; no N5 fallback is introduced.
- Full tree at the parent: 238 entries / 174 blobs, untruncated. No production, data, Pro-owned N4, Auth, API/schema/RLS, or CI changes.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. Next: inspect all jobs and steps on the fresh exact-head Actions run; preserve the N4-unavailable boundary and all assertions.


  
## Targeted weak-point review — 2026-12-01 UTC

- PR [#43](https://github.com/collab-TTAM/nihongo_daily/pull/43), branch
  `automation/issue-13-n5-vocabulary-quiz`, parent
  `7dc286f4301f51c4a44fff01676fff5211aef0f2`.
- Added a one-item review action to each current-content weak-point card. The
  action carries a typed owner/generation-bound GoRouter capability in memory;
  it does not expose an owner or target ID in a URL. The quiz rechecks the
  captured session before loading, submit and receipt acceptance.
- The builder resolves the exact active item in the current selected source and
  creates one deterministic question with four original readings. Missing,
  inactive or retired items show an explicit unavailable state, never a
  substitute question or JLPT level.
- A targeted completion is a normal one-answer immutable attempt using the
  existing write-before-dispatch journal and captured RPC receipt. No SRS,
  mastery, study-minute or Daily Plan credit is added.
- Regression coverage added for deterministic target selection, inactive/
  missing target rejection, malformed target rejection, one-answer receipt
  submission, Progress navigation and account change before navigation.
- Paths: quiz domain/provider/screens/router, three quiz/progress test files,
  `docs/QUIZ_PROGRESS_RULES.md`, `docs/VOCABULARY_QUIZ.md`,
  `docs/QUIZ_ATTEMPTS.md`, `docs/QA_SECURITY_MATRIX.md`,
  `qa/matrix.json`, and this status handoff.
- Cloud authoring runtime has Python/Git but no Flutter or Dart executable.
  No local format/analyze/test/build is claimed; exact-head GitHub Actions is
  the executable verification gate. Hosted JWT/PostgREST learner acceptance,
  multi-device sync and independent linguistic review remain outstanding.


## Exact formatter repair — 2026-12-01 11:05 UTC

- Resumed PR [#43](https://github.com/collab-TTAM/nihongo_daily/pull/43), branch `automation/issue-13-n5-vocabulary-quiz`, parent HEAD `4acf50872ad8611a5b7ab9dea82e6c287eb8bd40`, based on current main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46627737776](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46627737776) completed FAILURE only at `dart format --output=none --set-exit-if-changed .`. Pinned Dart 3.35.4 reported six files: vocabulary quiz provider/domain/screen and three quiz/progress tests. Analyzer, Flutter tests, Chromium IndexedDB, wire checks and Web build were skipped after the formatter failure; Windows, repo-sanity, database and AI boundary succeeded.
- Applied the exact `dart format --output=show` content captured from that CI job to those six files. No logic, assertions, content, schema, RLS, Auth or CI gates were intentionally changed. QA inventory remains 38 cases.
- Cloud authoring runtime has no pinned Dart/Flutter SDK, so no local formatter/analyzer/test/build is claimed. A fresh exact-head Actions run is required for the full Flutter suite, IndexedDB, wire validation, Web and Windows builds.
- Pro-owned N4/content scope remains untouched. PR stays Draft; hosted signed-JWT learner A/B, physical two-device sync and full Personal Alpha journey remain unverified.
- Next: inspect every latest-attempt job and step on the new exact HEAD; fix only observed diagnostics, then separately review the feature diff.


## Progress weak-point navigation viewport regression — 2026-12-01 UTC

- Resumed PR [#43](https://github.com/collab-TTAM/nihongo_daily/pull/43), branch `automation/issue-13-n5-vocabulary-quiz`, parent HEAD `9d93df6bb4c72bdc45e1315870f169b3a57ed8e6`, based on main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46633927821](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46633927821), attempt 1, targets this parent and completed FAILURE. Repo-sanity (14 steps), database (8), AI boundary (12) and Windows (10) all succeeded. Flutter strict format and analyze succeeded; its full suite reported 184 passed, 1 failed, 1 skipped. The only failure was the account-change-before-navigation Progress widget test: its review button was below the 800x600 viewport, so the tap never reached the widget; the expected safe stale-session page was consequently absent. Chromium IndexedDB, wire validation and Web build were skipped after the test failure.
- Fixed only the test interaction by scrolling the already-found weak-point action into view and settling before invalidating the captured session and tapping it. The production session/generation guard and all assertions remain unchanged; no test was removed or weakened.
- Changed paths: `apps/flutter_app/test/features/quiz/progress_screen_test.dart` and this status file. Pro-owned N4/content, production code, Auth/provider, API, schema/RLS and CI gates are unchanged.
- Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. Require a fresh exact-head Actions run to pass strict format, analyze, full tests, Chromium IndexedDB, SRS/Kanji wire checks, Web smoke/build and Windows build before further acceptance.
- Next: inspect every latest-attempt job and step on the new exact HEAD; retain PR #43 Draft and Issue #13 open until durable learner history, reviewed mastery/weak-point rules and Personal Alpha release gates are complete.


## Grammar quiz attempt receipt increment — 2026-12-02 UTC

- Core writer run `core-20261202T0309Z-pr43-grammar-attempt-rpc` on branch
  `automation/issue-13-n5-vocabulary-quiz`, based on main
  `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Source implementation commit:
  `6c8841692cbf6820b47ac55e0a02d27e6f6168a2`.
- Added strict immutable `nd-grammar-quiz-attempt-1` owner-free Dart snapshots,
  including exact ordered choice IDs/versions and completed-round validation.
  The current grammar screen remains local-only; no save-success UI was enabled.
- Added additive `grammar_quiz_attempt_events` and
  `submit_grammar_quiz_attempt(jsonb)`: verified `auth.uid()` + profile,
  active same-level target/distractor/version checks, distinct original patterns
  and meanings, server-derived correctness, append-only owner-scoped receipts,
  exact replay and changed-payload conflict. No SRS, MASTERED, study-minute or
  Daily Plan writes; frozen v0.1 contracts and Pro-owned N4 files are untouched.
- Native SQL tests cover A/B isolation, missing identity/profile, malformed and
  stale content, duplicate choices/items, direct-write/raw-column denial,
  replay/conflict and unchanged SRS counters. A two-session test observes actual
  advisory-lock contention for identical and changed concurrent requests.
- Added the `grammar-quiz-submit-rpc` QA case (39 total) and wired both SQL and
  concurrency tests into `scripts/test_database.sh`. The full recursive tree
  preserved all 238 original entries and added exactly three intended paths;
  seven original file blobs changed and 167 original blobs remained byte-identical.
  Local PostgreSQL and Flutter SDK are unavailable in this authoring runtime,
  so no local SQL/Dart execution is claimed.
- Exact-head GitHub Actions is required for migration/role/concurrency, Dart
  format/analyze/full Flutter tests and Web/Windows builds. This increment does
  not wire the grammar screen to Auth/RPC/history and is not hosted JWT/PostgREST
  learner proof. Next: inspect every exact-head CI job/step, fix only observed
  failures, then add the captured-session grammar submit/history adapter without
  enabling default Auth or saved-success simulation.


## Grammar quiz exact-head CI repair — 2026-12-02 UTC

- The first run on grammar receipt source/status head
  `f4a6d8532808bf39f3f05526bd25368641c9ca8b` was
  [Actions 46802387527](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46802387527),
  attempt 1. Repo-sanity and AI boundary completed SUCCESS. Database failed at
  `supabase/tests/baseline.sql:73`: the baseline expected 23 public tables,
  while the additive RLS-protected grammar receipt table makes 24. The new
  grammar SQL tests had not yet run. Flutter strict format failed on exactly
  `grammar_quiz.dart` and `grammar_quiz_test.dart`; analyze, tests, Chromium,
  wire checks and Web build were skipped after the formatter gate. Windows was
  still in progress at the observation time.
- Repair commit `4b543b719b9467a868d63283fa0b687e6fd438e6` changes only the
  baseline table-count expectation/label from 23 to 24 and applies the exact
  formatter output captured from the pinned CI job to the two reported Dart
  files. No test was removed, weakened or skipped.
- The recursive tree retained all 241 entries; exactly three existing blobs
  changed in this repair commit, with no additions/removals. A fresh exact-head
  Actions run is required; this repair is not yet marked passed. Next: inspect
  the database SQL tests, Dart analyze/full suite, Web and Windows results on
  the final status head.


## Grammar quiz CI validation follow-up — 2026-12-02 UTC

- Exact-head run [46802740221](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46802740221)
  targeted `ce23f34b5f5870fdf14317c44fd9f19986d5fab1`. Repo-sanity and AI
  boundary completed SUCCESS; Dart format completed SUCCESS. Database migrations,
  RLS baseline and earlier SQL checks ran, then the grammar test failed because
  one assertion used a scalar subquery over eleven invalid-input rows. Flutter
  analyze reported two `curly_braces_in_flow_control_structures` infos in the
  new codec; the Windows job was still in progress at the observation time.
- Fix commit `7adaa849dd118b3fc58450401709b7c509cb00bd` changes the SQL assertion
  to verify exactly eleven rows with `bool_and(code = VALIDATION_FAILURE)` and
  adds the two required Dart braces. It preserves every negative case and does
  not weaken the analyzer or SQL checks.
- A new exact-head run is required on the fix/status head. No successful database,
  analyze, full Flutter test, Web build or Windows build is claimed from run
  46802740221.


## Grammar quiz captured-session adapter formatter correction — 2026-12-02T10:07Z

- PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD `7af829387e168b36670f33739173612af1bf3954`; core run `core-20261202T1007Z-pr43-fix-grammar-adapter-format`.
- Exact-head Actions [46824177705](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46824177705), attempt 1, completed FAILURE only at strict Dart format. The pinned Flutter/Dart 3.35.4 formatter identified exactly `apps/flutter_app/lib/features/quiz/data/grammar_quiz_attempt_repository.dart` and `apps/flutter_app/test/features/quiz/grammar_quiz_attempt_repository_test.dart`. Database 8/8, AI boundary 12/12, repo-sanity 14/14 and Windows 9/9 succeeded. Flutter analyze, tests, Chromium, wire validators and Web build were skipped after the format gate; they are not passes.
- Applied only the exact formatter output from that CI job to the two reported files. Separate source comparison confirmed identical string-literal sequences and identical normalized code tokens after formatter-only whitespace/trailing-comma normalization; no assertions, behavior, receipt contract, session guard or security rule changed.
- Paths changed in this increment: the two formatter-reported Dart files and this status file. The branch's full recursive parent tree is 243 entries (179 blobs, 64 trees), untruncated; no Pro-owned N4/content path is in scope.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. A new exact-head Actions run is required for format, analyze, full tests, Chrome IndexedDB, wire checks and Web/Windows builds.
- Next: inspect every latest-attempt job and required step on the new exact HEAD. If all pass, continue the separately scoped grammar-screen captured-session submission with durable retry/recovery. Keep PR #43 Draft and Issue #13 open; no default Auth/save-success activation, N4/Pro content changes, hosted dispatch, migration deployment or release.


## Grammar quiz journal analyzer cleanup — 2026-12-02T12:08Z

- Resumed PR #43 after the prior core checkpoint was RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`, parent HEAD `35feff008531a342a947a28cc4a19ad4e0227d28`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46870987315](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46870987315), attempt 1, reports the same HEAD and completed FAILURE only in Flutter analyze. Strict Dart 3.35.4 formatting passed (63 files, 0 changed). Analyzer reported eight `prefer_interpolation_to_compose_strings` infos across three files: `grammar_quiz_attempt_journal.dart` (2), `grammar_quiz_attempt_journal_io_test.dart` (3), and `vocabulary_quiz_attempt_journal_web_test_impl.dart` (3). The Flutter test, Chromium IndexedDB, SRS/Kanji wire, Web build and browser smoke steps were skipped after analyze; they are not passes. Repo-sanity, AI boundary, database/RLS and Windows completed SUCCESS.
- Applied only equivalent string-interpolation rewrites to those eight expressions. The interpolated values and separators are unchanged; no assertions, storage format, owner partition, transaction semantics, RPC receipt, product behavior or CI gate changed. This is analyzer cleanup, not a behavior change.
- Changed implementation paths are exactly the three files above; this status handoff records the observed failure and correction. No Pro-owned N4/data/content, Auth strategy, migration, RPC/schema/RLS, hosted secrets/dispatch, production, merge or release changed.
- Cloud authoring has no pinned Flutter/Dart SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run must pass strict format, analyze, full Flutter suite, Chrome IndexedDB, SRS/Kanji wire validation, Web release and Windows release before this increment is accepted.
- Next: inspect every latest-attempt job and required step on the new exact HEAD. If green, wire the grammar screen to the captured-session journal with explicit pending/retry UI and receipt-only success. Keep PR #43 Draft and Issue #13 open; hosted learner A/B, independent linguistic review, mastery/weak-point and full Personal Alpha journey remain pending.


## Grammar quiz captured-session submission and pending recovery — 2026-12-02T16:09Z

- PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; starting HEAD
  `93b4ea424c80b568ea7635d28d15e982567ae09e`; base main
  `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Connected the N5 `/grammar` completion flow to the existing
  `CapturedGrammarQuizAttemptRepository`. The default captured-session
  provider remains null; no fake Auth or save-success path is enabled.
- A completed round creates one immutable owner-free attempt using the existing
  secure UUIDv4 generator and UTC clock. The repository writes the exact payload
  to the grammar journal before RPC and acknowledges only after the strict
  receipt/current-generation checks. The local score is labelled provisional.
- Added a manual owner-bound pending panel for same-device recovery. It displays
  only level, completion time and answer count; retry uses the original event ID
  and payload. Account/generation changes suppress stale success. No owner ID is
  added to RPC parameters; raw errors remain redacted.
- Paths: `apps/flutter_app/lib/features/quiz/presentation/grammar_quiz_screen.dart`,
  new `pending_grammar_quiz_attempts_panel.dart`,
  `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`,
  `docs/GRAMMAR_QUIZ.md`, `docs/QUIZ_ATTEMPTS.md`, `qa/matrix.json`,
  `docs/QA_SECURITY_MATRIX.md`, and this status file.
- New widget cases cover null-default local completion, captured-session
  receipt success, exact immutable retry, pending-record recovery and a late
  response after session invalidation. Existing repository/journal tests remain
  in the full Flutter suite.
- The authoring runtime has no pinned Flutter/Dart SDK; no local format,
  analyze, widget test or release build is claimed. The parent exact-head CI
  [46879162439](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46879162439)
  passed all five jobs, but it predates this change. A new exact-head Actions
  run is required before this increment can be accepted.
- Limits: no grammar history projection, hosted signed-JWT/PostgREST learner
  proof, multi-device reconciliation, independent linguistic review, mastery,
  SRS or study-minute credit. PR #43 remains Draft and Issue #13 remains open.
- Next: inspect every latest-attempt job and step on the new exact HEAD; fix
  only observed diagnostics. Then integrate grammar history/progress without
  promoting quiz recall to certified mastery.


## Grammar quiz captured-session history adapter — 2026-12-02T17:10Z

- PR #43 branch automation/issue-13-n5-vocabulary-quiz; parent HEAD fb825df4ab1c8e9d119b47d0b3a3de7f08e700a8; base main 61604bc21da64a0dd94dbb97ba3c4b1d035430a6.
- Added CapturedGrammarQuizHistoryRepository and grammarQuizHistoryProvider for the additive owner-derived get_grammar_quiz_attempt_history RPC. The adapter captures one ready-session capability for the whole bounded read, sends only level/cursor/limit, preserves exact six-digit UTC cursor text and checks the captured owner/generation before returning.
- Strict parsing covers response/record/answer fields, four unique choice IDs and versions, target-version agreement, selected/correct membership, correctness agreement, totals, stable descending timestamp/event order, cross-page order, duplicate event IDs/cursors and the 100-page / 10,000-record ceiling. Server/transport errors are fixed and redacted. No URL/key/owner/token input, default Auth, mastery, SRS or study-minute write was added.
- New tests cover two-page same-timestamp UUID tie ordering, exact cursor replay, N4 history independent of bundled content, missing session, unsupported level, malformed answer/version/count, cursor mismatch, duplicate cross-page event, redacted server/transport failures and late generation change.
- Updated docs/GRAMMAR_QUIZ.md, docs/QA_SECURITY_MATRIX.md and qa/matrix.json; QA inventory now records 44 cases. No N4/Pro content, content manifest, canonical curriculum, SQL/RLS, frozen contracts, Auth/provider strategy or production configuration changed.
- Local pinned Flutter/Dart SDK is not available in this cloud authoring runtime; no local formatter/analyzer/test/build pass is claimed. The previous branch run is on an older SHA and is not evidence for this increment. Exact-head GitHub Actions must verify the new source.
- Next: inspect every latest-attempt job and step on the final PR HEAD. If green, wire the history provider into /progress with independent loading/error/empty states and a transparent grammar recall summary; do not call recall mastery or SRS. Keep PR #43 Draft and #13 open pending hosted signed-JWT/PostgREST A/B, content review, multi-device and Personal Alpha evidence.


## Grammar history API/database documentation reconciliation — 2026-12-02T17:36Z

- Source/test commit: 9a55b4a4687caad8f875d6ecb9719c66f71fdc95 on branch automation/issue-13-n5-vocabulary-quiz; base main 61604bc21da64a0dd94dbb97ba3c4b1d035430a6.
- Reconciled docs/API_CONTRACTS.md, docs/DATABASE_SCHEMA.md, docs/QUIZ_ATTEMPTS.md, docs/QUIZ_PROGRESS_RULES.md and docs/GRAMMAR_QUIZ.md with the already-added grammar submit/history RPC and the new captured-session read-only history adapter. Clarified that the /progress UI still does not project grammar history; N4 history reads do not require or modify Pro-owned N4 content.
- No code, SQL/RLS, contract schema, Auth/default-provider, production setting or curriculum content changed in this documentation follow-up. QA case 44 remains anchored to the adapter tests in qa/matrix.json.
- Local Flutter/Dart format/analyze/test/build remain unrun because the cloud authoring runtime has no pinned Flutter/Dart SDK. No Actions run exists for exact source/test HEAD 9a55b4a4687caad8f875d6ecb9719c66f71fdc95; latest branch run 46879162439 is on older 93b4ea424c80b568ea7635d28d15e982567ae09e and cannot verify this increment.
- Next: inspect a complete latest-attempt Actions run on the final PR HEAD before changing more source. If green, implement the /progress grammar history loading/error/empty states and transparent recall summary; otherwise fix only observed diagnostics or hand off pending CI. PR #43 stays Draft and #13 stays open pending hosted signed-JWT/PostgREST A/B, multi-device, content review and Personal Alpha evidence.


## Captured-session grammar progress dashboard — 2026-12-02T18:24:27.909Z

- Branch: automation/issue-13-n5-vocabulary-quiz. Implementation source/test commit: 3f2024e23774aae007c1ae847c4c4a18f5f64f1f (parent 029657eaf42f745bc900e9983775b9226473c92e); PR #43 remains Draft. This status checkpoint also includes the late-session widget assertion correction.
- Added pure grammar progress projection for unique server receipts, exact current item/content version/ordered option ID+version/answer-key matching, deterministic latest-wrong weak points and the existing nd-quiz-recall-1 spaced recall evidence. It keeps server totals separate from current-content matches and rejects duplicate/malformed event snapshots.
- The /progress screen now renders independent vocabulary and grammar sections with separate loading/error/retry/empty states and captured owner/generation fencing. N5 uses all deterministic bundled grammar batches; N4 may show only server-confirmed aggregate attempt/answer/correct totals because core N4 grammar content is unavailable. No Pro-owned N4 curriculum or manifest files were changed.
- Paths: apps/flutter_app/lib/features/quiz/domain/grammar_quiz_progress.dart (new); apps/flutter_app/lib/features/quiz/application/grammar_quiz_provider.dart; apps/flutter_app/lib/features/quiz/presentation/progress_screen.dart; apps/flutter_app/test/features/quiz/grammar_quiz_progress_test.dart (new); apps/flutter_app/test/features/quiz/progress_screen_test.dart; docs/GRAMMAR_QUIZ.md; docs/QUIZ_PROGRESS_RULES.md; docs/QA_SECURITY_MATRIX.md; qa/matrix.json; and this status file.
- Six pure domain cases cover spaced recall, wrong-answer reset, changed version/order, N4 aggregate-only history, duplicate events and inconsistent totals. Four widget cases cover N5 current-content weak points, N4 aggregate-only behavior, redacted retry and late session invalidation. QA inventory remains 44 cases with eight quiz-progress anchors.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build pass is claimed. The exact-head GitHub Actions run for the final branch HEAD is required and was not yet observed at this checkpoint. Parent CI on 029657e is not evidence for this change.
- Limits: app-default captured session remains null; no fake Auth/save success, no N4 content, no mastery/SRS/study-minute/Daily Plan credit. No hosted signed-JWT/PostgREST/RLS learner A/B, Windows fresh-process restore, physical multi-device sync, independent linguistic review or Personal Alpha learner-journey evidence.
- Next: inspect the latest Actions attempt for the final exact PR HEAD and every job/step; fix only observed formatter/analyzer/test/build failures without weakening assertions. Keep Issue #13 and PR #43 open/Draft until hosted, content-review and release gates are satisfied.


## Review of latest stale branch CI diagnostics — 2026-12-02T18:27:37.544Z

- Latest branch workflow observed: [46929860113](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46929860113), attempt 1, head fb825df4ab1c8e9d119b47d0b3a3de7f08e700a8. This is not the current branch HEAD 8530e3106781d4c507cc672de5e32054bbd61e04 and cannot verify the grammar progress increment.
- All five jobs/attempt summaries were inspected. ai-boundary, repo-sanity and Windows passed. Database failed in supabase/tests/grammar_quiz_attempts.sql because the generic invalid-input response insert also selected second-a/second-b, then inserted second-a again; the primary key rejected duplicate label second-a. Flutter failed the strict Dart format step for pending_grammar_quiz_attempts_panel.dart; analyze, test, Web IndexedDB, wire, Web build and preview steps were skipped.
- The current branch still contained the exact SQL/panel source SHAs used by that stale run. The corrective checkpoint excludes second-a/second-b from the generic invalid-input response insert while retaining the explicit owner-A and owner-B valid submissions, and applies the exact Dart formatter output from the job log. No SQL assertion, RLS grant, production policy or feature behavior is weakened.
- Current exact HEAD 8530e3106781d4c507cc672de5e32054bbd61e04 has no pull_request/push workflow run and no commit statuses. No format/analyze/test/build pass is claimed for that SHA. Next: persist these observed-diagnostic fixes with expected-head protection, then inspect a complete exact-head Actions attempt if one is created.


## Grammar progress diagnostic-fix checkpoint — 2026-12-02T18:28:41.566Z

- Branch automation/issue-13-n5-vocabulary-quiz. Grammar history/progress implementation: 3f2024e23774aae007c1ae847c4c4a18f5f64f1f. Corrective CI-fixture/format commit: 518e7b3fbab915a9701dfa9d094fce30937d0e71. The current status checkpoint is a documentation-only follow-up on the same branch; PR #43 remains Draft.
- Re-reviewed stale Actions run 46929860113 on fb825df4ab1c8e9d119b47d0b3a3de7f08e700a8. The database failure was a duplicate response label: the generic invalid-input insert included second-a/second-b even though those valid owner-A/owner-B submissions are inserted separately. The SQL fixture now excludes both labels from the generic insert, preserving the expected four owner-isolated receipts. The Flutter failure was strict dart format on pending_grammar_quiz_attempts_panel.dart; the source now matches the exact formatter output captured from that job. No assertions or security controls were relaxed.
- Latest branch run 46929860113 had five jobs: ai-boundary, repo-sanity and Windows passed; database and Flutter failed. Flutter analyze/test/IndexedDB/wire/Web build/preview steps were skipped after the formatter failure. This run is on a stale SHA and is not evidence for either current implementation or corrective commits.
- Exact current source head before this documentation checkpoint: 518e7b3fbab915a9701dfa9d094fce30937d0e71. It has no pull_request/push workflow run and no commit statuses. The GitHub-connected cloud authoring runtime has no pinned Flutter/Dart SDK; no local format/analyze/test/build pass is claimed.
- Next: inspect a complete latest-attempt workflow on the final exact PR head if one is created; otherwise retain the exact-head CI blocker and do not report pass. Keep PR #43 Draft and Issue #13 open pending hosted signed-JWT/PostgREST/RLS A/B, independent linguistic review, multi-device and Personal Alpha learner evidence.


## Grammar quiz analyzer repair — 2026-12-03T05:15Z

- PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `f3a01688346baad81e2a5c56e6a99bfd5852cced`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46974203453](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46974203453) completed with repo-sanity, database/RLS, AI boundary and Windows successful. Flutter format passed, then analyze failed at `test/features/quiz/grammar_quiz_test.dart:158`: `putIfAbsent(ownerId, () {})` returned void where a `Map<String, GrammarQuizAttempt>` was required; all Flutter tests and downstream Web/wire checks were skipped.
- Corrected only the test journal initializer to return an explicitly typed empty map. No production behavior, assertion, SQL/RLS, N4/Pro content or CI gate changed. Cloud authoring has no Flutter/Dart SDK; exact-head CI must verify format/analyze/full suite/build.
- Full recursive tree read was untruncated: 252 entries. Next inspect every job/step on the new exact HEAD; keep PR #43 Draft and Issue #13 open.


## Grammar quiz fixture initializer follow-up — 2026-12-02T23:13Z

- PR #43 branch `automation/issue-13-n5-vocabulary-quiz`; parent HEAD `66d0d6d02bf739a30aa3dc714f9be6f73b2f766f`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46981686139](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46981686139) completed with repo-sanity, database/RLS, AI boundary and Windows all successful. Flutter strict format succeeded; analyzer failed in the test-only in-memory journal initializer at `grammar_quiz_test.dart:158`, so Flutter tests, IndexedDB, wire checks, Web build and smoke were skipped.
- Replaced the ambiguous nested `putIfAbsent` callback with explicit map lookup, initialization, owner-map assignment and event insertion in `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`. This preserves the same per-owner in-memory fixture behavior; no assertion, production code, SQL/RLS, Auth, N4/Pro content or CI gate changed.
- Full recursive tree at parent was read untruncated: 252 entries / 188 blobs, tree `cfc68b4f44e18eb68359ce76a7071dbfb5cae9b0`. New commit must preserve every unchanged path/mode/type/blob. Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build pass is claimed.
- Next: inspect every job/step on the new exact-head Actions attempt; keep PR #43 Draft and Issue #13 open until full CI plus hosted learner acceptance are evidenced.


## Core worker checkpoint — RELEASED / exact-head CI queued — 2026-12-03T02:10Z

- Run `core-20261203T0208Z-pr43-dart-format-repair` is RELEASED. Branch `automation/issue-13-n5-vocabulary-quiz`; source commit and current head `27385b9b149496927fd04e8c0d8455da15bddb58`; parent `ea6438f1fb43fcfd3fd6dfc9828be37b5db6cc01`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Applied the exact Dart 3.35.4 formatter output from failed exact-head Actions [46992715351](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46992715351) to `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`. No assertions or behavior changed.
- Full recursive parent tree was read untruncated (252 entries / 188 blobs); exact parent tree SHA `2a8f39a999f1516e26aa46dccf5ce285cbd30a06`. Tree creation used this exact base tree and replaced only the existing test blob; all other 251 entries, paths, modes, types and blob SHAs were retained. One-parent commit; update_ref(expected_sha=ea6438f1fb43fcfd3fd6dfc9828be37b5db6cc01, force=false) succeeded. Separate diff review: one file changed, no added/deleted paths.
- No local Flutter/Dart SDK; no local format/analyze/test/build pass claimed. New exact-head Actions required. Previous run remains FAILURE because strict formatter failed; downstream Flutter analyze/tests/IndexedDB/wire/Web build/Chromium were skipped.
- No Auth/provider, SQL/RLS, N4/Pro content, hosted secrets, production, merge or release changed. PR #43 remains Draft; Issue #13 remains open.
- Next: inspect every latest-attempt job/step for exact head `27385b9b149496927fd04e8c0d8455da15bddb58`; if green, continue the next unblocked Personal Alpha module after a separate review.


## Core worker checkpoint — ACTIVE — 2026-12-03T11:13Z — PR #43

- Run `core-20261203T1113Z-pr43-formatter-followup`; branch `automation/issue-13-n5-vocabulary-quiz`; expected HEAD `5e3e83278f32c7226f1546b4e293f0f64125ed84`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [47017527290](https://github.com/collab-TTAM/nihongo_daily/actions/runs/47017527290), attempt 2: repo-sanity, AI boundary, database/RLS and Windows SUCCESS. Flutter strict Dart 3.35.4 format FAILED in `apps/flutter_app/test/features/quiz/grammar_quiz_test.dart`; analyze, tests, IndexedDB, SRS/Kanji wire, Web build and Chromium smoke SKIPPED.
- Applying only the exact formatter output emitted by the failed job. Assertions, product behavior, SQL/RLS, Auth, N4/Pro scope and CI gates unchanged. No local Flutter/Dart SDK; local format/analyze/test/build not claimed.
- GitHub recursive tree was untruncated: 252 entries. Parent tree `647a8dfae2b0150a6eddbf19edf1126f497ec1ad`. Full tree will be preserved; only formatter test file and this status document are intended to change.
- Next: run full CI on final PR head, inspect every latest-attempt job/step. PR remains Draft; Issue #13 remains open.

## 2026-12-14 · #13 / PR #43 · Tiếp tục sau rà soát M1

- Trên nhánh automation/issue-13-n5-vocabulary-quiz, [CI 47033903912](https://github.com/collab-TTAM/nihongo_daily/actions/runs/47033903912) tại d269c35 báo 33 mục info cùng quy tắc prefer_interpolation_to_compose_strings. Đã thay phép nối chuỗi bằng nội suy trong ba tệp triển khai và bốn tệp kiểm thử. Giữ nguyên khóa phân trang, khóa widget, nội dung hiển thị, dữ liệu mẫu và điều kiện kiểm thử.
- Dart 3.9.2 kiểm tra định dạng 68 tệp, không cần sửa thêm. scripts/verify_qa.py xác nhận danh mục 44 trường hợp. Chưa chạy Flutter cục bộ.
- Tiếp theo kiểm tra CI của commit mới, xử lý các lỗi còn lại trước khi đánh giá #13. PR vẫn ở trạng thái nháp. Chưa xác nhận luồng học trên Supabase thật hoặc đồng bộ đa thiết bị.

### Kiểm thử màn hình Tiến độ · #13

[CI 49320771474](https://github.com/collab-TTAM/nihongo_daily/actions/runs/49320771474) tại 80ee4dc7 đã qua định dạng và flutter analyze. Hai kiểm thử widget thất bại. Truy vấn chung "mastery" khớp cả từ vựng lẫn ngữ pháp, còn nút thử lại nằm dưới khung nhìn 800 × 600. Đã giới hạn truy vấn vào thông báo ngữ pháp và cuộn tới nút trước khi nhấn. Vẫn yêu cầu đúng hai lần đọc và trạng thái trống sau thử lại. Tiếp tục kiểm tra toàn bộ CI trên commit mới.
