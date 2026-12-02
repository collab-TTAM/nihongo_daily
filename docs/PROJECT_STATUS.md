# PROJECT STATUS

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
| Daily Plan / study sessions | Draft PR #40; typed `/plan` screen and captured-session Supabase SDK gateway; owner factory/default provider still pending | #11 / #20 / #15 / #18 pending |

## Formatter diagnostic condition repair — 2026-12-02T05:11Z

- PR #40 / branch `automation/issue-11-daily-plan`; parent exact head `00ae620fa73bba2ebe45abe0514fb7466e32012d`; main base `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46809958830](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46809958830) completed FAILURE only at strict Dart formatting. The formatter reported exactly four files: `lib/features/daily_plan/application/daily_plan_session_feature.dart`, `lib/features/daily_plan/domain/profile_local_plan_date.dart`, `test/features/daily_plan/daily_plan_session_feature_test.dart`, and `test/features/daily_plan/profile_local_plan_date_test.dart`. `flutter pub get --enforce-lockfile`, repo-sanity, database/RLS, AI boundary and Windows release succeeded; analyzer, Flutter tests, wire checks and Web build were skipped after the formatter failure.
- The intended failure-only diagnostic was also skipped: its `if` expression lacked `failure()`, so GitHub's implicit success condition suppressed it. This increment changes only the step id/condition to `failure() && steps.dart_format.outcome == 'failure'`; the strict formatter gate is unchanged.
- Next: use the diagnostic's canonical Dart 3.35.4 diff to format only those four files, remove the temporary diagnostic step in the same source commit, then require complete exact-head CI. Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build is claimed.
- No Auth/provider, API/schema/RLS, default runtime, content/N4/Pro-owned path, merge, hosted dispatch, deployment or release changed. PR #40 remains Draft; #11 remains open and Personal Alpha gates remain pending.

## Latest handoff — 2026-12-01 — PR #40 captured-session gateway

- Branch `automation/issue-11-daily-plan`; implementation commit `d3f9b12dac820d7b980d3e5ba731d56ec570cb2c`; test-correction commit `dce35ab8d9667cb2e06a2da136596c74796d26a0`; parent for this increment `4a8d62ccdd374b199da3a7143ddecfa4e383ee67`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Changed paths: `apps/flutter_app/lib/features/daily_plan/data/supabase_daily_plan_session_gateway.dart`, `apps/flutter_app/test/features/daily_plan/supabase_daily_plan_session_gateway_test.dart`, `docs/STUDY_SESSION_API.md`, `qa/matrix.json`. QA inventory is now 29 cases.
- The gateway binds only the caller-owned SDK client to a captured verified user/session/access-token/expiry plus caller generation. It exposes only `get_daily_plan` and `submit_study_session`, rejects owner/arbitrary RPC fields and service-role keys, uses captured Bearer auth, bounded same-origin/no-redirect transport and safe typed errors. It does not own or close the SDK client.
- Eleven pinned-SDK/Auth/HTTP fixture tests were authored for captured requests, owner-free payloads, refresh rotation, A/B replacement, generation and late-response revocation, timeout/status redaction, redirects, borrowed-client ownership and service-key rejection. These fixtures do not prove signature verification, hosted RLS, Windows vault restore or real learner behavior.
- No Flutter/Dart SDK is available in the cloud authoring runtime. Exact-head Actions lookup for `dce35ab8d9667cb2e06a2da136596c74796d26a0` returned no run at observation; parent `4a8d62c` previously had all five CI jobs/steps SUCCESS, but that is not evidence for these new files. Do not claim the new tests/build pass until the exact-head latest attempt is complete.
- Not yet composed by `PersistentSupabaseRuntime`: PR #37 keeps its SDK private. Next: verify exact-head CI, then add an owner-only factory that creates this gateway only after Windows vault restore and own-profile readiness, binds the current session generation and installs it in the Daily Plan provider. Durable pending-session restart/offline recovery and hosted learner A/B remain open. Default providers remain null; no fake Auth/save success, Auth strategy/provider, migration/RLS, N4/manifest/content, hosted deployment or production action changed.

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

## Daily Plan server snapshot — core-20261019T1454-daily-plan

- Independent main-based branch automation/issue-11-daily-plan from78a44faf, after reader/search PR #39 57acb70 passed CI39272055003 latest attempt all5 jobs/110 Flutter tests/Web+Windows. #37/#39 source and Pro #14/#38/N4 untouched; single core marker in #37.
- Additive public.get_daily_plan(p_request jsonb) uses existing Supabase auth.uid identity, strict frozen date request, qualified definer boundary/empty search_path, provisioned profile and existing user/date uniqueness. No client owner/target/readiness/progress input or new table/RLS grants. Existing plans are never rewritten. Largest-remainder nd-plan-1 preserves seven positive blocks and exact120-minute default for targets7..1440. Profile-local exclusive midnight determines due candidates; unsupported resources/services stay BLOCKED.
- Native SQL role tests authored for every target/default/min/max, A/B isolation, strict bad requests, private/anon grants, Vietnam/DST/DateStyle/leap dates, preserving started145-minute/changed-settings/content snapshots and row identity/time, malformed storage and rollback/redacted errors. Python validates7 actual SQL successes/1 error against frozen contracts and races two native connections plus a fresh-connection retry. All existing SQL/RLS/AI/Flutter/contract/security gates retained; database job installs existing pinned jsonschema for new actual-wire validation.
- Local Python compilation, bash syntax, git diff --check, QA inventory27 and all17 QA regression tests passed. Production migration/security and test/CI diffs reviewed separately. Runtime lacks native PostgreSQL and importable jsonschema; no SQL/role/wire/concurrency or new-source full CI pass claimed locally. Exact-head native CI is mandatory.
- Policy/security review and reproduction/limits are in docs/DAILY_PLAN.md. No deployment, Auth-provider/strategy, collection/spend change or security reduction. No secrets supplied/requested. Trusted fixture progress is not real session ingestion/aggregation. Main UI stays labeled preview.
- Keep #11 open/draft: validated idempotent session events/aggregation, typed account-scoped app adapter, offline/restart/UI and hosted learner evidence remain. All14 live Personal Alpha groups pending. Next invocation must read actual head/marker/latest-attempt required checks and fix failures preserving assertions; only CI pending means persist/release without duplicate work.

## Daily Plan fixture baseline correction — core-20261019T1506-plan-fixtures

- Fresh GitHub worktree matches #40 source595f2917c39037169e10f7a96e24d2b0f59b70aa/tree924f1d92b2b6d38ac59c20e78ce16657357b4bbe. Prior worker released; one core writer, Pro #14/#38/N4 reserved.
- Exact CI39274376359 attempt1 completed with ai-boundary/repo-sanity/flutter/windows passing. Database applied migrations and actually passed all1434 target allocations/default, RPC/private/anonymous ACLs, missing Auth/profile, twelve invalid requests and denied client progress update. It then failed the first Vietnam/content-count assertion; no subsequent SQL/wire/concurrency pass claimed.
- The existing native review race intentionally commits active N5 vocabulary92000000-0000-4000-8000-000000000001. The new SQL test incorrectly expected only its3 N5 rows. The test now captures preexisting active N5/N4 vocabulary and N5 grammar counts before seeding, and requires exact baseline+3/+1 totals. Own SRS2 and midnight/level/owner/status/progress assertions are retained. No prior fixture removed/retired or production function changed. Failure diagnostics include the fixed test response so any further cause is visible.
- Test progress/identity and rollback probes now explicitly scope to this suite's own user/date, preserving unrelated committed test rows. Changed only supabase/tests/daily_plan.sql, docs/DAILY_PLAN.md and this handoff; no migration/RPC/ACL/RLS/CI/app/content/dependency source change. Separate diff review and git diff --check passed; native PostgreSQL is absent locally, so exact-new-head CI is required and no native result is claimed.
- Next: inspect actual head/latest-attempt required checks first and fix any remaining failure preserving assertions. Keep #40 draft/#11 open; valid session ingestion/aggregation, typed account-scoped app/UI and hosted learner proof remain missing. All14 live Personal Alpha groups pending; no #37/#39/Pro #38 source, merge/deployment/schedule/security/provider/spend change.

## Typed Daily Plan client boundary — core-20261019T1513-plan-client

- Resumed #40 from verified fdd585855ba7d911516fc6ac40e004c8909d82b4 on automation/issue-11-daily-plan. Exact CI39275287778 completed successfully: all five jobs/every required step, native SQL allocations/ACL/date/isolation/snapshot tests, seven actual SQL wire successes/one error, concurrent first-create/retry/new connection, Flutter/analyze and Web/Windows artifacts. Previous fixture failure is resolved. No hosted acceptance inferred.
- Added two pure Dart files: immutable strict frozen Daily Plan date/block/response projections and read-only captured-session repository. Validate real dates, exact fields, seven unique areas/positive allocation totals, statuses/nonnegative exact numbers and returned date. Preserve over-target progress. RPC parameters contain only p_request/date; no user ID/client derived-state writes. No cache/automatic retries. Fence dispatch and late success/failure on revoked session generation; fixed safe Vietnamese errors discard raw server/transport text and constrain retry advice to network/provider/limits.
- Sixteen authored unit cases cover the canonical fixture/strict decoder/calendar/precision/immutability, exact dispatch/fresh reload, revoked session, account switch and late completion/failure, named error variants/redaction and explicit offline retry. Production/test diffs reviewed separately. Local Dart formatter/pure-source analysis, actual-fixture standalone Dart smoke, QA inventory27 and all17 QA regressions passed. Full Flutter analyze/tests/build unrun locally because Flutter startup/dependency setup did not complete; new-head Actions must verify them. Historical fdd5858 CI is not evidence for the increment.
- This supplies an adapter interface, not real Supabase dispatch or installed UI. Gateway must be bound to the owned verified Auth session/generation with bounded transport; #37 composition and all hosted A/B/restart/multi-device proof remain. No default fake success, migration/API/schema/RLS/dependency/CI change or Pro #14/#38/N4/#37/#39 source edit. No deployment/merge/schedule/provider/spend change. #40 remains draft/#11 open; all14 live release gates pending.
- Next: inspect actual new head/latest-attempt CI and fix failures preserving tests. Then implement valid idempotent session events/aggregation and/or compose this boundary with the owned runtime and typed UI; do not claim learner readiness before actual configuration and evidence. Only pending CI means durable handoff/release, not duplicate code or long polling.

## Daily Plan strict test inference correction — core-20261019T1846-plan-analyze

- Fresh clone/head784502e8b04d9636c9091294249a152b44a2fb68; prior core worker released. CI39304221710 completed: database, repo-sanity, ai-boundary and Windows succeeded. Flutter format passed; analyze reported one inference_failure_on_collection_literal at daily_plan_test.dart:151 (untyped empty malformed-input list). Flutter tests and downstream Web/wire steps were skipped, so the16 cases are not yet execution-verified.
- Added explicit Object? element type to that intentionally empty malformed-input fixture. All16 test cases, assertions, production source, lint strictness, CI/security/RLS/contracts and Pro #14/#38/N4 remain unchanged. Reviewed the one-line test diff independently; Dart formatter and git diff --check pass. Full Flutter analyze/test/build require new-head CI; historical Windows/database success does not verify this successor.
- Keep #40 draft/#11 open/all14 hosted release groups pending. No merge/deployment/schedule/provider/security change. Next invocation checks actual head/latest-attempt required steps and fixes any remaining failures; after green prioritize session-event aggregation and integration of the owned Auth/Daily Plan/study path. Persist/release while only CI is pending.

## Trusted completed-session progress — core-20261019T1851-study-sessions

- Started from fresh #40 head911eb781fa85f0c7c707a74e1cf2a7681b97f24c after exact CI39305465372 passed allfive jobs/every required step, all16 Daily Plan cases, format/analyze and Web/Windows. One core writer with marker in #37; Pro #14/#38/N4 and #37/#39 source unchanged.
- Additive private.record_study_session(p_owner,p_request) is a narrow service-only definer/empty search_path and immutable private receipt ledger with RLS/no direct client or service table grants. No public API or frozen schema/endpoint change. Future trusted backend must verify JWT/activity/owner; this helper does not establish learner authentication or active studying and is not installed in Flutter. No hosted migration/deployment.
- Strict five-field event/time/date validation, existing plan/snapshot availability, per-snapshot timezone/level/allocated minutes; derive floor(elapsed seconds/60), reject sub-minute/future/out-of-day/overlapping intervals. Native23/25-hour DST policy max1500 minutes per interval; cross-midnight requires separately validated day events in future runtime. Owner profile lock serializes receipts/plan writes. Exact replay returns original frozen plan response; changed event conflicts. Add uncapped derived progress once, update only area's IN_PROGRESS/DONE and preserve prior DONE/other snapshot fields. Session/ledger/plan changes roll back together on any failure. Unreceipted legacy rows do not inflate totals.
- Authored native role/strict-request/A-B/derived-field/replay/overlap/settings/boundary/DST/IN_PROGRESS-DONE/corruption/late-failure rollback tests. Python validates11 actual SQL success responses/one error against frozen definitions and uses native uncommitted duplicate/distinct-adjacent races, changed replay/overlap, fresh connection/read and exact3-session/receipt checks. Existing database runner adds this suite after all prior gates; no test/security gate removed.
- Local Python compilation, shell syntax, separate production/security and test/runner diff review, git diff --check, QA inventory27/all17 QA regressions passed. Runtime lacks PostgreSQL/jsonschema, so native migration/roles/wire/races and whole new-source CI remain unverified until exact-head Actions. Historical911eb7 pass is not evidence for this increment.
- Boundary/policy and remaining authenticated runtime contract decision are documented in STUDY_SESSIONS.md, DAILY_PLAN.md and supabase/README.md. Client mutation gateway/owner verification/activity validation/typed session transport, durable event queue/recovery, UI integration and hosted learner proof remain. Keep #11/#40 open/draft/all14 live Personal Alpha gates pending. No merge/schedule/provider/spend/Auth-strategy/security reduction.
- Next: inspect new actual head/latest-attempt required CI and fix any failure preserving assertions. Only CI pending means persist/release without duplicate implementation/long polling. After green compose owned Auth/Daily Plan/study with a separately reviewed end-user mutation contract; never expose service credentials or caller-controlled owner to learners.

## Authenticated study-report boundary — core-20261019T1904-study-submit

- Fresh #40 source02e9ee00aa2304731f5eb2436e03a547700a611b verified at CI39307231511 allfive jobs/every required step. Native helper actually passed roles/strict commands/calendar/overlap/replay/settings/DST/late rollback,11 frozen success payloads/one error and uncommitted duplicate/distinct-adjacent races with45 minutes and fresh read/replay. Web/Windows and all16 client tests passed. Single core marker #37; Pro #14/#38/N4/#37/#39 source unchanged.
- Scoped interface/security/compatibility review in STUDY_SESSION_API.md defines a separately versioned contracts/study/v1 addition; no frozen v0.1 file edit. Strict five-string UTC request has no owner or derived minutes. New authenticated-only public.submit_study_session derives owner from existing gateway-verified auth.uid and calls the unchanged atomic private ledger; narrow definer/empty search_path, anonymous/service wrapper denied, private/table grants and all existing RLS retained. Auth strategy/providers and collected fields unchanged. Explicit policy: authenticated self-reported duration, not proof of attention or mastery; no score/SRS outcome writes or paid calls.
- Added immutable canonical UTC CompletedStudySession and optional same-lease DailyPlanStudySessionGateway/typed repository submit. Shared strict request/response/date/error fencing remains on reads and writes. No local completion/cache/automatic retry; missing capability fails explicitly, late revoked-owner success/failure discarded. Ambiguous responses require retaining original event; receipt replay can hold older progress so dashboard must load latest plan separately. Durable queue, owned SDK transport and actual UI remain missing; no fake save is installed.
- Authored five separate Python contract cases, eight Dart submit/model cases and native Auth-role tests for ACL/missing identity/profile/derived A-B owner/override/private denial/UTC/replay/RLS/latest read. Python validates four actual versioned request/response pairs against new request and frozen output definitions. All prior16 read cases and SQL/race/QA/build/security gates retained. Database runner appends wrapper tests after all prior gates; existing contract discovery picks up new suite.
- Local pinned-Dart format/pure-source analyze, actual fixture/exact nested submit/authoritative response/revoked late-write standalone smoke, Python compilation, JSON syntax/UTC-regex fixture spot-check, shell syntax, separate production/security and test diff review, whitespace and all17 QA regressions passed. PostgreSQL/jsonschema/full Flutter dependencies absent locally; native/schema/full tests/new-source build need exact-head Actions. Prior source green CI is historical, not current evidence.
- Keep #11/#40 open/draft/all14 hosted release groups pending. No migration/deployment/merge/schedule/Auth strategy/provider/spend/security reduction. Next: inspect actual new head/latest-attempt CI, fix failures preserving assertions, then bind owned captured Auth RPC transport, durable session queue and learning/plan UI. Do not expose service authority or claim restart/two-device/learner proof without actual evidence.


## Core worker checkpoint — Issue #11 Daily Plan screen — 2026-11-30

- Branch `automation/issue-11-daily-plan`; mainline reconciliation commit
  `91e05979d5a30ba5b2911e18e2e8d1edb4eae12e` has parents PR40 head
  `b03bf105f74caf7032ec136c13eddb752d103dab` and current main
  `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Full untruncated recursive
  tree union: 216 paths, no missing/unexpected entries, all original blobs
  preserved; main's hosted Supabase workflow, acceptance docs, handoff and
  package-lock update retained, with the PR's PostgreSQL wire-validator step
  merged into current CI.
- Added a read-only `/plan` route/navigation destination, typed Riverpod
  providers whose default repository/profile date are null, and a seven-block
  accessible screen. Missing account/date makes no RPC; server BLOCKED/empty
  states stay explicit; over-target minutes remain visible; raw transport/server
  text is not displayed. The screen does not invoke study submission or claim
  timer/session credit.
- Changed paths for this increment: `apps/flutter_app/lib/app/navigation.dart`,
  `apps/flutter_app/lib/app/router.dart`,
  `apps/flutter_app/lib/features/daily_plan/application/daily_plan_provider.dart`,
  `apps/flutter_app/lib/features/daily_plan/presentation/daily_plan_screen.dart`,
  `apps/flutter_app/test/app_test.dart`,
  `apps/flutter_app/test/features/daily_plan/daily_plan_screen_test.dart`,
  `docs/DAILY_PLAN.md`, `docs/PROJECT_STATUS.md`, `qa/matrix.json`.
- Tests authored for no-session/no-fetch, no device-date fallback, loading,
  seven blocks, over-target preservation, BLOCKED states, not-found, offline
  redaction/manual retry, late response after session replacement and
  320px/200% text. No local Flutter SDK/native runtime was available to execute
  format/analyze/tests/build; exact-head GitHub Actions is the required evidence.
- No N4/Pro-owned path, curriculum manifest, Auth/provider strategy, production
  deployment, destructive migration, RLS reduction or AI spend change. PR #40
  remains Draft. Next: inspect every exact-head CI job/step, fix only observed
  failures, then compose the screen with the caller-owned Auth/profile-date and
  validated session recorder when their live gates are available. Hosted
  learner A/B, PostgREST/RLS, crash/restart and two-device proof remain open.


## Formatter repair handoff — 2026-11-30

- Exact-head run `46453085053` failed only at `dart format --output=none --set-exit-if-changed .`; the log named the two new Daily Plan Dart files and skipped downstream Flutter steps.
- Diagnostic-only run `46453544112` printed the canonical Dart 3.35.4 formatter output for those two files. The output is being applied verbatim and the temporary `if: failure()` workflow diagnostic is removed in the same follow-up commit. This diagnostic run is not a green build: the Flutter job intentionally failed at the unchanged format gate; repo-sanity and AI-boundary passed, database migration/wire checks passed, and other job completion is not used as Personal Alpha evidence.
- Next exact-head CI must run format, analyze, tests, SRS/Kanji wire validation, web release build and Windows release build without skipped downstream jobs.


## Analyze repair — 2026-11-30

- Exact-head CI `46453928951` confirmed the formatter correction (format PASS),
  repository sanity, disposable database/RLS and AI-boundary checks. Flutter
  analyze then found one conditional type-inference error in the new Daily Plan
  error-state widget: the conditional expression retained `Object?` instead
  of narrowing to `DailyPlanFailure?`.
- Replaced that expression with explicit local type narrowing. No runtime
  behavior, retry policy, tests, contracts or security gates were weakened.
  The next exact-head CI must run analyze, all Flutter tests, SRS/Kanji wire
  validation, Web build and Windows build; the prior analyze failure caused
  downstream Flutter steps to be skipped.


## Daily Plan typed-error promotion repair — core-20261130T1809Z-pr40-fix-screen-error-promotion

- Resumed the released Issue #11 branch `automation/issue-11-daily-plan` from exact HEAD `70ae8ef17ccbc216b2825e899b1660c1d94444c6`; base main remains `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. The prior heartbeat was over 90 minutes old and no newer active writer evidence existed.
- Exact-head Actions [46454250788](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46454250788) matched `70ae8ef17ccbc216b2825e899b1660c1d94444c6`: repository sanity, AI boundary and disposable database/RLS all passed. Flutter analyze failed at `daily_plan_screen.dart:81` because Dart cannot promote the public instance field read `error`; Windows release compilation failed on the same error. Flutter tests, SRS/Kanji wire validation, Web build and Windows artifact upload were skipped after the compile failure.
- Captured the widget's `error` property into a final local before the `DailyPlanFailure` type test, then assign only the promoted local. Added a widget regression for a permanent `VALIDATION_FAILURE`: it must show the fixed Vietnamese message, hide raw server text and offer no retry.
- Changed paths in this repair: `apps/flutter_app/lib/features/daily_plan/presentation/daily_plan_screen.dart`, `apps/flutter_app/test/features/daily_plan/daily_plan_screen_test.dart`, and this status document. Existing error, offline-retry, not-found and late-session tests remain intact. No local Flutter/Dart SDK is available in this cloud runtime; the new exact-head Actions run is the required formatter/analyze/test/Web/Windows verification and is not yet claimed as passed.
- No Auth/provider strategy, credential handling, API wire contract, migration/RLS, CI gate, QA threshold, Pro-owned N4 content, merge, deployment or release changed. PR #40 remains Draft and #11 remains open. Next: inspect every job and step on the new exact HEAD; only after full CI passes, continue caller-owned session integration and hosted learner evidence.


## Caller-owned Daily Plan session recorder — PR #40 — 2026-11-30 UTC

- Resumed the released Issue #11 branch automation/issue-11-daily-plan from
  parent 9845710f7ac41189e3a8d3afaa1076f6ae51914d. The implementation source
  commit is f6df755473e239181a66cf3d974347d68cf74fbe; a follow-up checkpoint
  also normalizes the new widget-test callback and records this status.
- Added a single explicit recorder to /plan. It is available only when the
  caller-supplied DailyPlanRepository exposes a current
  DailyPlanStudySessionGateway; default providers remain null and read-only
  gateways cannot start or submit. Only non-BLOCKED plan areas are selectable,
  with one active timer at a time.
- The monotonic stopwatch is display-only; the immutable study-submit-v1 event
  carries the profile-supplied plan date, area, UTC start/end and a secure
  UUIDv4. The UI requires 60 seconds, rejects more than 25 hours and fails
  closed when wall-clock duration drifts by more than ten seconds from the
  monotonic clock. The server remains authoritative for owner, plan-day,
  availability, overlap, replay and whole-minute credit.
- Saved success appears only after DailyPlanRepository validates the server
  response. The UI then reloads get_daily_plan rather than displaying a possibly
  stale replay snapshot. Uncertain/nonterminal failures retain the exact same
  event ID/timestamps for explicit manual retry; no automatic retry is added.
- Added widget regressions for read-only/no-save behavior, waiting for server
  confirmation, exact five-field event encoding, same-event retry, minimum
  duration, session replacement before dispatch, BLOCKED-only plans, wall-clock
  jump rejection and 320px/200% text. QA matrix daily-plan-screen anchors now
  include the successful submit and same-event retry tests.
- Paths: apps/flutter_app/lib/features/daily_plan/presentation/daily_plan_screen.dart;
  apps/flutter_app/lib/features/daily_plan/data/daily_plan_repository.dart;
  apps/flutter_app/lib/features/daily_plan/presentation/study_session_recorder.dart;
  apps/flutter_app/test/features/daily_plan/study_session_recorder_test.dart;
  qa/matrix.json; docs/DAILY_PLAN.md; docs/STUDY_SESSION_API.md; this status note.
  The source checkpoint compare review showed only these intended seven feature/
  QA/doc paths; the follow-up adds this status note and the test callback cleanup.
- Local Flutter/Dart SDK is unavailable in this cloud runtime, so local format,
  analyze, widget tests and builds were not run or claimed. The final exact-head
  GitHub Actions run must verify repo sanity, Flutter format/analyze/full tests,
  SRS/Kanji wire checks, Web release and Windows build before any pass claim.
- Limits: the active timer and pending retry are in-memory only and are lost on
  route/process close; no durable study-session journal, concrete Supabase SDK
  gateway, hosted signed-JWT learner proof, restart recovery or two-device sync
  is established. Time is authenticated self-report, not attention/mastery.
- Next: inspect every latest-attempt job/step on the final PR HEAD, fix only
  observed diagnostics, then implement durable study-session pending recovery
  and the caller-owned Supabase gateway without enabling default Auth/save
  simulation. PR #40 remains Draft; Issue #11 and all Personal Alpha gates stay
  open.


## Daily Plan recorder formatter correction — 2026-11-30 UTC

- Resumed the released #40 checkpoint after exact-head CI [46504440598](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46504440598) exposed only the strict Dart 3.35.4 formatter gate on `study_session_recorder.dart` and `study_session_recorder_test.dart`.
- A temporary failure-only diagnostic printed the canonical unified diffs. Applied those exact formatting changes to both files and removed the diagnostic step from `.github/workflows/ci.yml`; the strict formatter/analyzer/test/wire/Web/Windows gates remain unchanged.
- Diagnostic run: repo-sanity and AI boundary succeeded; Flutter format failed as expected and the diagnostic succeeded; Flutter analyze/tests/SRS+Kanji wire/Web were skipped by fail-fast. Database and Windows were still running at the last observation. This is not a full CI pass.
- Changed paths in the formatter repair: `apps/flutter_app/lib/features/daily_plan/presentation/study_session_recorder.dart`, `apps/flutter_app/test/features/daily_plan/study_session_recorder_test.dart`, `.github/workflows/ci.yml`, and this status file. No behavior, assertion, API, migration, Auth strategy, RLS, secret or Pro-owned N4 file changed.
- Next: verify the full latest-attempt CI on the formatter-repair HEAD. Cloud authoring runtime has no Flutter/Dart SDK; no local format/analyze/test/build is claimed.


## Daily Plan analyzer repair — 2026-11-30 UTC

- Exact-head Actions [46504851625](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46504851625) confirmed the formatter repair: `dart format --output=none --set-exit-if-changed .` passed with 0 changed files. Flutter analyze then reported exactly three diagnostics: two unnecessary non-null assertions on values already promoted by the outer conditional in `daily_plan_screen.dart`, and the missing `@override` annotation on the fake clock's `elapsed` member in its widget test.
- Removed only the redundant `!` operators and added the interface override annotation. No runtime guard, test assertion, retry rule, wire payload, migration, Auth or RLS behavior changed. The analyze failure caused Flutter tests and downstream wire/Web steps to be skipped; repo-sanity/database/AI succeeded and Windows was still running at the last observation. This is not a full pass.
- Next: inspect all jobs on the exact analyzer-repair HEAD, including Flutter tests, SRS/Kanji wire validation, Web and Windows build.


## Daily Plan recorder responsive-test correction — 2026-12-01 UTC

- Re-read exact PR #40 HEAD `ae4e4638bacc7a378d4f86192cb2210da4949d82` and latest-attempt Actions [46505228969](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46505228969). Repository sanity, AI boundary, database/RLS and Windows release all succeeded; Flutter strict format and analyze succeeded. The full Flutter suite reported 131 passed / 2 failed, so SRS/Kanji wire validation and Web release build were skipped.
- First failure was a test-finder mismatch at `study_session_recorder_test.dart:230`: the icon button is represented by a ButtonStyleButton subtype, while the test queried the concrete FilledButton type. The regression now locates the ButtonStyleButton ancestor by subtype and asserts its `onPressed` is null at 59 seconds; it still asserts no RPC dispatch.
- Second failure was a 730px vertical overflow in the 320px/200%-text test. The test mounted the recorder directly as a bounded Scaffold body, unlike the actual `/plan` composition, where `DailyPlanScreen` places it inside the shared `PageBody` vertical scroll view. The test helper now uses that exact PageBody parent and verifies the scroll view can bring the start action into view. No production overflow suppression or test assertion removal was made.
- Changed paths for this correction: `apps/flutter_app/test/features/daily_plan/study_session_recorder_test.dart` and this status document. No Auth/vault/provider, API, migration/RLS, QA gate, Pro-owned N4 content, secret, merge, deployment or release changed.
- Cloud authoring runtime has no pinned Flutter/Dart SDK; local format/analyze/test/build were not run. A fresh exact-head Actions run must complete all five jobs and every required step, including Flutter tests, SRS/Kanji wire validation, Web release and Windows release, before CI is considered green.
- Next: inspect all latest-attempt jobs on the new exact HEAD. Only after full CI passes, continue the durable pending-session journal and caller-owned Supabase gateway; the current recorder's pending event remains in-memory and is not restart-safe.


## Daily Plan formatter CI handoff — 2026-12-01 UTC

- PR #40 branch `automation/issue-11-daily-plan`, source HEAD `31525d25427e1184e276e7c33457582edf0cc2ff`; exact-head Actions [46545222078](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46545222078), attempt 1, completed FAILURE. `repo-sanity`, `database`, `ai-boundary` and `windows` succeeded. Flutter failed only at pinned Dart 3.35.4 strict formatting: exactly `lib/features/daily_plan/data/supabase_daily_plan_session_gateway.dart` and `test/features/daily_plan/supabase_daily_plan_session_gateway_test.dart` were changed by the formatter. Flutter analyze, tests, SRS/Kanji wire checks and Web build were skipped; they are not passes.
- Added a temporary failure-only diagnostic immediately after the unchanged strict format gate. It formats copies of those two files and prints only unified diffs; it does not modify source, skip or soften the gate. This diagnostic must be removed in the same commit that applies the canonical formatter hunks.
- No local Flutter/Dart SDK is available in the cloud authoring runtime. No local format/analyze/test/build pass is claimed. No Auth/provider, migration/RLS, N4/Pro content, hosted secrets, merge, deployment or release changed.
- Next: inspect the diagnostic step on its exact HEAD, apply only the emitted Dart 3.35.4 formatting to the two files, remove the temporary step, then require complete exact-head CI.


## Daily Plan gateway formatter repair — 2026-12-01 UTC

- PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`; source formatter repair commit [`cae8a0077bbbed45eeeb8682c6726b94c9af2640`](https://github.com/collab-TTAM/nihongo_daily/commit/cae8a0077bbbed45eeeb8682c6726b94c9af2640), parent `52eeb0ec7ea675f8052ea22bad287c4e8d64a80a`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact parent Actions [46552251274](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46552251274), attempt 1, completed FAILURE on strict Dart 3.35.4 formatting only. `repo-sanity`, `ai-boundary`, `database` and `windows` succeeded. Flutter analyze, full tests, SRS/Kanji wire checks and Web release were skipped after the formatter failure; none is counted as passing for that run.
- The failure-only diagnostic printed the canonical formatter hunks for exactly `apps/flutter_app/lib/features/daily_plan/data/supabase_daily_plan_session_gateway.dart` and `apps/flutter_app/test/features/daily_plan/supabase_daily_plan_session_gateway_test.dart`. Applied those hunks verbatim and removed the temporary diagnostic step from `.github/workflows/ci.yml`. The repository-wide strict format gate, analyzer, tests, wire validation, Web build and Windows build are unchanged.
- Full recursive tree review on the source repair: 225 entries before and after, untruncated; identical path/mode/type sets; exactly three blob paths changed (the two Dart files and CI workflow); no path was added/removed and no unrelated blob was altered. The commit uses the exact parent tree, one parent and a non-force expected-head ref update.
- Cloud authoring runtime has no Flutter/Dart SDK. No local format/analyze/test/build is claimed; a fresh complete exact-head Actions run on the final PR head is required.
- Scope/limits: no Auth strategy/provider, vault format, frozen API, migration/RLS, secrets, Pro-owned N4 content, merge or deployment changed. PR #40 remains Draft and Issue #11 remains open. The default Daily Plan providers remain unconfigured; hosted A/B, deployed PostgREST/RLS, restart-safe pending-session recovery and the full learner journey remain unproven.
- Next: inspect every latest-attempt job and required step on the final PR HEAD. If all required checks pass, separately review caller-owned runtime composition only after the Windows vault restore and own-profile readiness barrier; preserve null defaults and explicit manual retry. Keep hosted learner evidence pending until the protected non-production A/B and Windows fresh-process workflow actually succeeds.


## Daily Plan pinned SDK dependency repair — 2026-12-01 UTC

- Re-read PR #40 exact source HEAD `7d0f1ac378b6c4848bb149637722d0addfb07327` and its complete recursive tree (225 entries / 162 blobs, untruncated). Exact-head Actions [46559673367](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46559673367) completed FAILURE: Dart format passed; Flutter analyze reported unresolved `package:http` and `package:supabase` imports in the caller-owned Daily Plan gateway and its tests. Flutter tests, SRS/Kanji wire checks and Web release were skipped by fail-fast; they are not passes.
- Added the pinned direct dependencies already used by the reviewed PR #37 runtime: `supabase: 2.16.5`, `http: 1.6.0`, and `logging: 1.3.0`. Reused the matching PR #37 `pubspec.lock`: all 35 previously locked packages retain the exact same versions; the lock adds only the 19 packages required by the Supabase SDK dependency graph. No unrelated dependency upgrade.
- Changed paths: `apps/flutter_app/pubspec.yaml`, `apps/flutter_app/pubspec.lock`, and this status document. No Auth strategy/provider, credential format, default Auth/save behavior, API, migration/RLS, Pro-owned N4/content, hosted secrets, deployment or release changed.
- Cloud authoring runtime has no Flutter/Dart SDK; local format/analyze/test/build were not run. A fresh exact-head GitHub Actions run must verify dependency resolution, analyzer, full Flutter tests, wire checks and Web/Windows builds before this increment is considered green.
- Next: inspect every job and required step on the new exact HEAD. Keep PR #40 Draft; only then continue caller-owned runtime composition after the Windows vault restore and own-profile readiness barrier. Hosted signed-JWT A/B, Windows fresh-process learner restore, durable study-session restart recovery and two-device reconciliation remain unproven.


## Daily Plan gateway analyzer lint repair — 2026-12-01 UTC

- Exact-head Actions [46567827201](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46567827201) matched `952a0b1f2a853cd7dab1395c8ad4c31212be4419`. Dependency resolution and strict Dart format passed. Flutter analyze then failed with exactly three `prefer_interpolation_to_compose_strings` infos in the gateway fixture at lines 42 and 148; Flutter tests, SRS/Kanji wire checks and Web build were skipped. Repo-sanity, AI boundary and database passed; Windows remained in progress at the last observation.
- Applied only the requested string-interpolation cleanup in `apps/flutter_app/test/features/daily_plan/supabase_daily_plan_session_gateway_test.dart`: construct the TEST ONLY signature once, interpolate the three JWT segments, and interpolate the expected Bearer header. No assertions, fixtures, runtime code or gates changed.
- Changed paths: that one test file and this status document. The pinned `supabase 2.16.5`, `http 1.6.0`, `logging 1.3.0` dependency/lock repair is retained.
- Cloud authoring runtime has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run must complete analyzer, full Flutter tests, wire checks, Web and Windows release builds.
- Next: inspect every job/step on the new exact HEAD; if all required jobs pass, continue the caller-owned runtime composition behind the PR #37 vault/profile barrier. PR #40 remains Draft; hosted A/B, Windows fresh-process restore, durable restart recovery and physical two-device evidence remain outstanding.


## Daily Plan ready-session composition — core-20261201T1806Z

- PR #40 branch `automation/issue-11-daily-plan`; source commit [`679360f8870d4b6656c79c9ade401ecc0b87f72a`](https://github.com/collab-TTAM/nihongo_daily/commit/679360f8870d4b6656c79c9ade401ecc0b87f72a), parent `de1e99c5f0d8db4358ed3d14ab10a1596d316e3f`; follow-up fixture correction [`10b8de85233b477d661fc0a5ba608b539dd4ea41`](https://github.com/collab-TTAM/nihongo_daily/commit/10b8de85233b477d661fc0a5ba608b539dd4ea41).
- Added `DailyPlanSessionFeature.fromReadySession`: it constructs the fixed Supabase gateway only through the generic ready-session factory supplied by PR #37's `PersistentAccountStartup.createReadySessionAdapter`. It installs repository + verified profile-local date only inside an explicit Riverpod subtree; both global/default providers remain null. Feature disposal revokes the gateway only and does not sign out or dispose the borrowed SDK/HTTP client.
- Added TEST ONLY composition coverage for early owner-gate rejection, exact profile-date/RPC provider installation, account A-to-B revocation, logout revocation and borrowed SDK ownership. Updated `docs/DAILY_PLAN.md` with the cross-PR composition/teardown contract. The first post-write review caught the non-const `DailyPlanDate` factory in the test fixture; this was corrected in the follow-up commit before final CI.
- Source tree audit: base tree `70ac77bda74f36479338ea1897e8fede244b858c` had 225 entries, untruncated. Source tree `798fa49439dd4fc7c3fee31f71c3d033e344550d` has 227 entries, untruncated: exactly two new Dart files, no removals, and only `docs/DAILY_PLAN.md` modified. Follow-up tree `14fb9d0248af3d481b4edf76087a2698e1dcd05b` retains the same 227 entries and changes only the test fixture blob. The source-commit compare from the original head reports exactly the three intended feature paths; the status-only successor adds only `docs/PROJECT_STATUS.md`. No unrelated paths or modes changed.
- The cloud authoring runtime has no Flutter/Dart SDK. No local format/analyze/test/build is claimed. Final exact-head Actions is required for the new Dart source/tests and Web/Windows build. Parent PR #40 CI [46568170102](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46568170102) passed all five jobs/every returned step on its own head; it does not verify this increment.
- PR #37 remains Draft. Its current source HEAD `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c` passed exact-head Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013), all six jobs/every returned step. This is CI/component/local-disposable-stack evidence only, not protected hosted learner Auth/RLS/Windows restore or physical two-device proof.
- No default Auth/save-success activation, Auth strategy/provider, schema/migration/RLS, hosted secret/dispatch, N4/Pro-owned paths, merge, deployment or release changed. Pending: exact final-head CI; explicit host composition after both draft branches are integrated; hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable pending-session restart and physical two-device reconciliation.
- Next: inspect all latest-attempt jobs/steps on the final PR #40 head. Fix only observed diagnostics; keep PR #40 Draft and #11 open until the complete issue/release acceptance is evidenced.


## Daily Plan composition formatter repair — 2026-12-01 UTC

- Re-read PR #40 at exact parent HEAD `2c737da35268af9a258fb0df00e700263501fbb1` on `automation/issue-11-daily-plan`; its complete recursive Git tree was untruncated at 227 entries / 164 blobs. PR #37 was checked first at `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c`; exact-head Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013) completed SUCCESS across all six jobs and every returned step. This is component/local-disposable-stack evidence, not hosted learner A/B or physical two-device proof.
- PR #40 exact-head Actions [46712851421](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46712851421) completed FAILURE on `2c737da35268af9a258fb0df00e700263501fbb1`. Repo-sanity, AI boundary, database and Windows all succeeded with every returned step; Flutter failed only the strict Dart 3.35.4 formatter. Its analyze, full tests, wire checks and Web build were skipped and are not counted as passes.
- The failure-only diagnostic emitted canonical formatting-only hunks for `apps/flutter_app/lib/features/daily_plan/application/daily_plan_session_feature.dart` and `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart`. Applied only those hunks. Removed the temporary formatter diagnostic from `.github/workflows/ci.yml`; retained the repository-wide strict formatter gate and the database job's frozen Daily Plan wire-validator installation. No assertions, behavior, API, database, RLS or Auth code changed.
- Changed exactly four existing paths: those two Dart files, `.github/workflows/ci.yml`, and this status document. No path/mode/type changes, no N4/Pro-owned content changes. A fresh exact-head Actions run is required for analyzer, full tests, wire validation, Web/Windows builds and the complete CI result. The cloud authoring runtime has no Flutter/Dart SDK, so no local Flutter checks are claimed.
- No default Auth/save-success activation, Auth strategy/provider, migration/RLS, hosted secrets/dispatch, production, merge or release changed. PR #40 remains Draft; Issue #11 remains open. Hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process Credential Manager learner restore/expiry, durable pending-session restart and physical two-device reconciliation remain unproven.
- Next: inspect every latest-attempt job and step on the new final PR #40 HEAD; fix only observed diagnostics. Keep PR #40 Draft until its acceptance and Personal Alpha gates are evidenced.


## Daily Plan widget fake-async deadlock repair — 2026-12-02 UTC

- Resume preflight first verified PR #37 remains open/Draft on `automation/issue-22-atomic-review` at `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c`; exact-head Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013) completed SUCCESS across all six jobs and every returned step. Hosted learner A/B and physical two-device acceptance remain separate pending gates.
- PR #40 exact-head Actions [46724294580](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46724294580) matched `71567e1ed1d6e280bbbe333a300d385553dd713d`. Repo sanity, AI boundary, database/RLS and Windows release succeeded; Flutter format and analyzer succeeded, then 147 tests passed and one widget test timed out after ten minutes. The SRS/Kanji wire and Web build steps were skipped after that failure.
- Root cause from the exact source and failure: the TEST ONLY `login()` helper in `daily_plan_session_feature_test.dart` awaited `Future.delayed(Duration.zero)` inside `testWidgets` before the first `tester.pump`. That schedules a fake-async timer which cannot advance until the test pumps, so the helper deadlocks before mounting the screen. Removed only that unnecessary timer wait; `signInWithPassword` has already completed and the test reads the SDK's current session directly. No production code, assertions, Auth behavior or CI gate changed.
- Changed paths in this repair: `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart` and this status document. Full recursive tree audit and exact-head CI are required below; cloud authoring has no Flutter/Dart SDK, so no local Flutter format/analyze/test/build is claimed.
- Next: inspect every latest-attempt job and required step on the new exact PR #40 HEAD. Keep PR #40 Draft and Issue #11 open; continue hosted signed-JWT A/B, Windows learner restore, durable restart recovery and two-device reconciliation only with the required non-production configuration.


## Daily Plan owner-composition widget async repair — 2026-12-02 UTC

- Re-read PR #40 branch `automation/issue-11-daily-plan` at exact HEAD `1c5e856d90382a458875aebee25dc2548f63242f`. Latest exact-head Actions [46735343513](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46735343513), attempt 1, matched this SHA. Repo-sanity, AI boundary, database/RLS and Windows release completed SUCCESS; Flutter format and analyze passed, then 147 tests passed and one widget test failed after `pumpAndSettle` timed out in `ready owner installs the profile date and captured gateway into its subtree`. SRS/Kanji wire validation and Web release were skipped after the Flutter test failure; no full CI pass is claimed.
- The widget test was using animation settling as a proxy for completion of its asynchronous TEST ONLY MockClient RPC. While the loading state remains visible, its indeterminate progress indicator continuously schedules frames. The test now waits for the explicit MockClient response signal with a bounded timeout, then pumps a bounded number of frames for Riverpod to publish the returned plan. The captured bearer, exact RPC path/body, one-request count, profile date, account replacement/logout revocation and borrowed-client ownership assertions remain intact.
- Changed paths: `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart` and this status document only. No production code, Auth behavior, API/schema, migrations/RLS, CI gates, Pro-owned N4/content or default provider behavior changed.
- Cloud authoring has no Flutter/Dart SDK; local format/analyze/test/build were not run or claimed. A fresh exact-head Actions run must complete every job/step, including the full Flutter suite, SRS/Kanji wire checks, Web and Windows release builds.
- Next: inspect the complete latest-attempt CI for the new exact HEAD. Keep PR #40 Draft and Issue #11 open; hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable pending-session restart and physical two-device reconciliation remain unproven.


## Daily Plan widget result barrier — 2026-12-02 UTC

- PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`; parent HEAD `57cf2270bdc9fccc4b404f29612147954f2db44c`. Exact-head Actions [46748027962](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46748027962), attempt 1, completed FAILURE on this exact SHA.
- Observed CI: repo-sanity, AI boundary, database/RLS and Windows release jobs completed SUCCESS with all returned steps. Flutter format and analyze passed; 147 tests passed and one widget test failed at `daily_plan_session_feature_test.dart:220` because the expected rendered progress text was absent. The SRS/Kanji wire validators and Web release build were skipped after the test failure. This is not a full CI pass.
- The failing widget test waited for a TEST ONLY MockClient response completer, which proves only that the HTTP mock returned a response; it did not await the actual Riverpod FutureProvider/repository result before checking rendered UI. Replaced that transport-level signal and bounded frame polling with a bounded wait on the same ProviderContainer's `dailyPlanProvider.future`, captured from a Builder inside `feature.wrap`. The test now awaits strict decoding/repository completion before one render pump. Removed the obsolete response completer.
- Changed paths: `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart` and `docs/PROJECT_STATUS.md` only. Existing assertions remain: one RPC, fixed path, captured Bearer token, profile-local date body, account replacement/logout revocation and borrowed Supabase SDK ownership. No production code, Auth, API/schema, migration/RLS, CI gate, default provider or Pro-owned N4 content changed.
- Cloud authoring has no Flutter/Dart SDK; no local formatter/analyzer/test/build is claimed. A fresh exact-head Actions run must verify Dart 3.35.4 formatting, analyzer, the full Flutter suite, SRS/Kanji wire validators, Web and Windows release.
- Next: inspect every latest-attempt job/step on the new exact HEAD. If the awaited provider future fails, use that surfaced typed failure to diagnose rather than weakening the UI assertion. Keep PR #40 Draft and Issue #11 open; hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable pending-session restart and physical two-device reconciliation remain unproven.


## Daily Plan widget formatter diagnostic — 2026-12-02 UTC

- Resume preflight: PR #37 remains open/Draft at `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c`; exact-head Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013) completed successfully across all six jobs and every returned step. This is component/disposable-stack CI evidence, not hosted learner A/B or physical two-device acceptance.
- PR #40 branch `automation/issue-11-daily-plan`, parent HEAD `2f086cde96a8f0bd2a2d37c172433b1833a5839e`. Exact-head Actions [46757349761](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46757349761), attempt 1, completed FAILURE: repo-sanity, AI boundary, database/RLS and Windows release succeeded; Flutter failed only strict Dart 3.35.4 formatting in `test/features/daily_plan/daily_plan_session_feature_test.dart`. Flutter analyze, full tests, SRS/Kanji wire checks and Web build were skipped and are not passes.
- Added a temporary diagnostic that runs only when the named strict formatter step fails. It prints the canonical Dart 3.35.4 output as a unified diff for that single TEST ONLY file; it does not edit the checkout, bypass or weaken the format gate, or change assertions/production code.
- Changed paths in this diagnostic checkpoint: `.github/workflows/ci.yml` and `docs/PROJECT_STATUS.md`. The full PR tree was re-read (227 entries, 164 blobs, untruncated) before creating the tree from its exact base tree. No product, Auth/provider, migration/RLS, default Auth/save, Pro-owned #14/#38/N4, hosted secret, merge, deployment or release change.
- Cloud authoring has no Flutter/Dart SDK; no local formatter/analyzer/test/build is claimed. Next: inspect the diagnostic output on the exact new HEAD, apply only the emitted formatting to the test file, remove this temporary workflow step in the same source commit, then require full exact-head CI including format, analyze, tests, SRS/Kanji wire validation and Web/Windows release builds.


## Daily Plan widget formatter repair — 2026-12-02 UTC

- Exact diagnostic HEAD `fad77ea148ccae5b9d276aa01f5c3e4569d319ec`, Actions [46768259437](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46768259437), attempt 1: repo-sanity, AI boundary and database/RLS completed SUCCESS; Flutter strict format failed only in `test/features/daily_plan/daily_plan_session_feature_test.dart`. The failure-only diagnostic succeeded and emitted exactly two canonical Dart 3.35.4 changes: collapse the constant MaterialApp/Scaffold return to one line and add the missing final newline. Flutter analyzer/tests/SRS+Kanji wire/Web were skipped; Windows release was still in progress at last observation, so no full diagnostic-run pass is claimed.
- Applied only those formatter hunks to the TEST ONLY widget test and removed the temporary diagnostic/id from `.github/workflows/ci.yml`, restoring the original strict repository-wide formatter step. No assertions, production behavior, dependencies, security checks or test gates changed.
- Changed paths in this repair: `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart`, `.github/workflows/ci.yml`, and `docs/PROJECT_STATUS.md`. A new exact-head CI is required for format, analyzer, full Flutter suite, SRS/Kanji wire checks, Web and Windows release builds. Cloud authoring has no Flutter/Dart SDK; no local Flutter checks are claimed.
- PR #37 remains open/Draft at `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c`; exact-head Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013) completed all six jobs/every returned step successfully. This remains component/disposable-stack evidence, not hosted learner A/B or physical two-device acceptance.
- No Auth/provider strategy, migration/RLS, default Auth/save, hosted secret/dispatch, Pro-owned N4, merge, deployment or release changed. PR #40 remains Draft; Issue #11 remains open. Next: inspect every latest-attempt job/step on the repaired exact HEAD; only after full CI succeeds continue the user-facing Daily Plan/Study/Progress host integration.


## Daily Plan analyzer cleanup — 2026-12-02 UTC

- Resumed PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`, after the previous core worker marker was RELEASED. Main remains `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`; pre-write PR and branch HEAD both matched `a958448eb8fc5a0f10a16005ba58f2c89fd0afe4`.
- Exact-head Actions [46768516812](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46768516812), attempt 1, completed FAILURE on the Flutter analyzer. Its full job log reports one INFO diagnostic: unnecessary `dart:async` import at `test/features/daily_plan/daily_plan_session_feature_test.dart:2`; pinned formatter passed. Flutter tests, SRS/Kanji wire validators and Web build were skipped after analyzer failure. Repo-sanity, AI boundary, database/RLS and Windows release jobs completed SUCCESS with every returned step.
- Removed only that redundant import from the TEST ONLY widget file. No assertion, fixture, production source, dependency, Auth behavior, migration/RLS, CI gate or Pro-owned N4 content changed.
- This cloud authoring runtime has no Flutter/Dart SDK; no local formatter/analyzer/test/build is claimed. The new exact-head Actions run must complete all six jobs and every step before this increment is considered verified.
- Full recursive tree audit before writing: 227 entries / 164 blobs / 63 trees, `truncated=false`. No path/mode/type changes are planned; only the test file and this status document are new blob updates. The tree will be created from the exact parent tree SHA and the branch ref updated with expected HEAD and force=false.
- Next: inspect the latest-attempt jobs/steps on the new exact PR #40 HEAD. Keep PR #40 Draft and Issue #11 open; hosted signed-JWT learner A/B, deployed PostgREST/RLS, Windows fresh-process learner restore/expiry, durable pending-session restart and physical two-device reconciliation remain unproven.


## Daily Plan fake-async provider completion repair — 2026-12-02 UTC

- Resumed PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`, from main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Parent was `8f4929205fd8b4ca51b9e090976d7866eddf3ec1`; source commit is `c5b874beba4190c7092adf0531ee9e2c199efdb1`.
- Exact parent Actions [46777507340](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46777507340), attempt 1, matched the parent SHA and completed FAILURE. Repo-sanity (12 steps), AI boundary (12), database/RLS (9) and Windows release (9) succeeded. Flutter format and analyzer succeeded; 147 tests passed and one failed: `ready owner installs the profile date and captured gateway into its subtree` timed out while awaiting `dailyPlanProvider.future` through `tester.runAsync`. SRS/Kanji wire validation and Web release build were skipped after the test failure.
- Test-only repair in `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart`: replaced the fake-async-incompatible `runAsync` future wait with at most 50 × 10 ms widget pumps, observing the provider's terminal `AsyncValue`. Existing UI, captured Bearer token, fixed RPC path/body, profile date, account-replacement, logout and borrowed-Supabase-owner assertions remain unchanged. Separate commit diff review shows only this test hunk; no production logic changed.
- Exact source-head Actions [46785845233](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46785845233) reached the Flutter test on `c5b874beba4190c7092adf0531ee9e2c199efdb1` and was then cancelled by the following status-only commit. Before cancellation, Flutter reported 147 passed / 1 failed: the bounded-pump attempt still observed `planState.hasValue == false`; this was not a timeout. No SRS/Kanji wire or Web build pass was obtained on that source head.
- Full recursive tree audit before the source commit: 227 entries, `truncated=false`; same paths/modes/types, no additions/removals; only the intended test blob changed and 163 other blobs were preserved. The source tree used exact base tree `6c3e2fea7dd07ed8a0d39c1778da4ae81c27cf84`; ref update used expected parent `8f4929205fd8b4ca51b9e090976d7866eddf3ec1`, `force=false`.
- Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. No Auth strategy/provider, migration/RLS, default Auth/save behavior, hosted secrets/dispatch, Pro-owned N4/content, merge, deployment or release changed. PR #40 remains Draft; Issue #11 remains open.
- Next: inspect every latest-attempt job/step on the new status HEAD. If the provider test still fails, diagnose the actual request/provider state without weakening assertions. Hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process learner restore/expiry, durable study restart and physical two-device reconciliation remain unproven.


## Daily Plan provider test separation — 2026-12-02 UTC

- PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`; main remains `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Source commit `9ef99d3e2080c8b3f8a3f57a7e078ec0e8736b93` follows status head `fb16ad66a544b7557028951e9cbc8cc39dd726fa`.
- The previous bounded-pump test attempt failed at the terminal-state assertion; the provider did not reach data state while the combined widget/network test ran in fake-async. The exact log from Actions [46785845233](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46785845233) shows 147 passed / 1 failed at `planState.hasValue`, not a timeout. That run was cancelled/superseded after the test failure; no downstream wire/Web pass is claimed.
- Reworked only TEST files: `daily_plan_session_feature_test.dart` now separates a widget-only check of `feature.wrap` repository/profile-date overrides from a plain async `ProviderContainer` test that awaits the actual captured-session RPC. `daily_plan_screen_test.dart` adds an explicit zero-minute progress rendering case, preserving the removed `0 / 120` UI assertion. The RPC test retains fixed path, captured Bearer, request body, decoded plan/date, account replacement, logout and borrowed SDK-owner checks.
- Separate source diff review: exactly two test files, no production/runtime, Auth, migration/RLS, contract or CI changes. Full recursive tree audit: 227 entries, `truncated=false`; identical paths and mode/type pairs; exactly the two intended test blobs changed; 161 other blobs preserved. Source tree used exact base tree `ae9654439a83947a480f7e95a9e36f1de8c7bb86`; one-parent commit and expected-head non-force ref update verified from `fb16ad66a544b7557028951e9cbc8cc39dd726fa`.
- No workflow run was returned yet for source commit `9ef99d3e2080c8b3f8a3f57a7e078ec0e8736b93` at the time of this checkpoint; the status-only commit will trigger a fresh exact-head run. No current-head format/analyze/test/wire/Web/Windows pass is claimed. Cloud authoring has no Flutter/Dart SDK; no local Flutter commands were run.
- No hosted secrets/dispatch, Auth strategy/provider, production, merge/release, Pro-owned N4/content or default Auth/save behavior changed. PR #40 remains Draft and Issue #11 remains open. Next: inspect every latest-attempt job/step on the status HEAD; fix any observed failure without weakening assertions or gates. Hosted A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable restart and physical two-device reconciliation remain unproven.


## Daily Plan analyzer regression repair — 2026-12-02 UTC

- Resumed PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`, from released checkpoint at parent `3b287851af73c6adcffbd96ef63a17d0f3287f8f`; main remains `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46786483810](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46786483810), attempt 1, reports the same parent SHA and completed FAILURE only at Flutter analyze. The full Flutter log identifies one diagnostic: unused `daily_plan_screen.dart` import in `test/features/daily_plan/daily_plan_session_feature_test.dart:13`. Dart format passed; Flutter tests and SRS/Kanji wire/Web steps were skipped. Repo-sanity (12/12), AI boundary (12/12), database/RLS (9/9) and Windows release (9/9) succeeded.
- Removed only that unused import from the TEST ONLY session-feature test. No test assertion, fixture, production source, dependency, Auth/session behavior, schema/RLS, CI gate or Pro-owned N4 file changed. Source commit: `8319b9f01889c2c5db742660a3df92f6a1480e67` (parent `3b287851af73c6adcffbd96ef63a17d0f3287f8f`).
- Full parent/source recursive trees were untruncated at 227 entries each (164 blobs / 63 trees). No path added/removed and no mode/type changed; exactly one blob path changed (`apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart`), with all other blobs preserved.
- Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. A fresh exact-head Actions run is required for formatter, analyzer, full Flutter suite, SRS/Kanji wire checks and Web/Windows release builds. PR #40 remains Draft and Issue #11 remains open.
- PR #37 was independently rechecked at `c9dca4f9c700a431e9a6959dc2f5086ba7fe658c`; Actions [46700099013](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46700099013) passed all six jobs and every returned step. This is component/disposable-stack evidence only; hosted signed-JWT learner A/B, deployed PostgREST/RLS, hosted Windows fresh-process restore/expiry, durable restart, physical two-device sync and complete learner journey remain unproven. No PR #37 source was changed.
- No hosted secrets/dispatch, Auth strategy/provider, migration/RLS, default Auth/save activation, Pro-owned #14/#38/N4, merge, deployment or release changed. Next: inspect every latest-attempt job/step on the final PR #40 HEAD; fix only observed failures, then continue the user-facing Daily Plan/study/progress integration without claiming hosted learner acceptance.


### Exact-head CI handoff — Daily Plan analyzer repair — 2026-12-02 UTC

- Source fix `8319b9f01889c2c5db742660a3df92f6a1480e67` removes only the unused TEST ONLY `daily_plan_screen.dart` import. Final source+status handoff head at this checkpoint is `908ac34e46df4310f4a7f376f619f61e6c29f5df`.
- Exact-head Actions [46793115771](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46793115771), attempt 1, reports `head_sha=908ac34e46df4310f4a7f376f619f61e6c29f5df`. At the latest observation repo-sanity completed SUCCESS (12/12); database was IN_PROGRESS at container initialization; AI boundary, Flutter and Windows were QUEUED. No analyzer, Flutter suite, wire, Web or Windows build pass is claimed on this head.
- The complete parent/source tree review found 227 entries / 164 blobs / 63 trees, untruncated; no path or mode/type changes and exactly one source blob changed. The source+status diff from parent is limited to the TEST ONLY import removal and this handoff section.
- Cloud runtime has no Flutter/Dart SDK. Core worker is RELEASED after persisting the bounded repair; next worker must inspect every latest-attempt job/step on the new exact PR head and fix only observed failures. Keep PR #40 Draft / Issue #11 open; no hosted learner, merge or release claim.


## Profile-local Daily Plan date resolver — 2026-12-02 UTC

- PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`. Source commit `9356878ceeb80d72ebcc9891495c8e85bc241a94` follows parent `8928e0085a3ed9a441053caf68d143e9948b48a1`.
- Added `ProfileLocalPlanDate.resolve` and `DailyPlanSessionFeature.fromReadyProfile`. The profile-timezone callback is evaluated inside the caller-owned ready-session builder, after the owner checks vault rotation and own-profile readiness. The resolver uses IANA rules, maps legacy `Asia/Saigon` to `Asia/Ho_Chi_Minh`, rejects unknown zones without device-timezone fallback, and never mutates the process-local timezone. The callback must read the verified own profile, not learner input.
- Added focused tests for Vietnam local midnight, the same instant in Vietnam/Japan, New York DST gap/fold, the legacy alias, invalid zones and the readiness callback. Added the corresponding `qa/matrix.json` anchors. Pinned `timezone 0.10.1` because the current Flutter/Dart 3.9 toolchain cannot use the newer 0.11 line; this bundled IANA database is 2025b.
- Changed paths in the source commit: `apps/flutter_app/lib/features/daily_plan/application/daily_plan_session_feature.dart`, `apps/flutter_app/lib/features/daily_plan/domain/profile_local_plan_date.dart`, `apps/flutter_app/test/features/daily_plan/daily_plan_session_feature_test.dart`, `apps/flutter_app/test/features/daily_plan/profile_local_plan_date_test.dart`, `apps/flutter_app/pubspec.yaml`, `apps/flutter_app/pubspec.lock`, `docs/DAILY_PLAN.md`, and `qa/matrix.json`.
- Separate diff review against the parent found exactly those eight paths. Parent recursive tree: 227 entries (164 blobs / 63 trees), untruncated; source tree: 229 entries (166 blobs / 63 trees), untruncated. The source tree was created with exact `base_tree_sha=cfba33a4a50eb0777bb1da40f4c3a9b09611a178`; the one-parent ref update used `expected_sha=8928e0085a3ed9a441053caf68d143e9948b48a1`, `force=false`, and read back at the new head.
- The cloud authoring runtime has no Flutter/Dart SDK, so no local format/analyze/test/build is claimed. Parent exact-head Actions [46793219746](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46793219746) passed all five jobs and every returned step; a fresh exact-head run is required for this source change.
- Limitations: the profile host must recreate/reload the feature on app resume and profile-local day rollover; no midnight timer is installed. Hosted learner A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable pending-study restart and physical two-device reconciliation remain unproven. PR #40 stays Draft; Issue #11 stays open. No Auth/provider strategy, migration/RLS, default preview provider, hosted secret, Pro-owned N4, merge, deployment or release changed.
- Next: inspect every latest-attempt job/step on the final status head; continue only from the exact result. Then re-evaluate #15's prerequisites before adding durable study-session recovery.


## Profile-local plan date formatter diagnostic — 2026-12-02 UTC

- PR #40 exact final status head `1edae6f67dddbfe06d5a91507b3c260c91f5e288` triggered Actions [46809760406](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46809760406), attempt 1. Repo-sanity (12/12), database/RLS (9/9) and AI-boundary (12/12) completed SUCCESS. Flutter `pub get --enforce-lockfile` passed, then strict `dart format --output=none --set-exit-if-changed .` failed and listed exactly four Daily Plan Dart files; analyze/tests/SRS+Kanji wire/Web were skipped. Windows was still running at the last observation. No full CI pass is claimed.
- Added a temporary CI-only step that runs only when the strict formatter step fails and emits `diff -u` against `dart format --output=show` for those four files. The original formatter remains a required failure gate; no tests or checks are weakened.
- Changed paths in this diagnostic commit: `.github/workflows/ci.yml` and `docs/PROJECT_STATUS.md`. No product logic, dependency, API/schema, Auth/provider, migration/RLS, default provider or Pro-owned N4/content change.
- Cloud authoring has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. The diagnostic must be removed in the same source commit that applies only its canonical formatter output. PR #40 remains Draft; Issue #11 remains open.

## Daily Plan formatter repair — 2026-12-02 UTC

- Resumed PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40) after its prior worker released. Branch `automation/issue-11-daily-plan`; base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`; starting HEAD `b65c30b116a535ed88d82b12dda3d44619e4eb85`.
- Exact-head Actions [46815763953](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46815763953), attempt 1, matched the starting HEAD and failed only the pinned Dart 3.35.4 formatter gate. Repo-sanity (12/12), AI boundary (12/12), database/RLS (9/9) and Windows (8/8) succeeded. The failure-only diagnostic succeeded and showed exactly four formatter-only files; Flutter analyze, full tests, wire validation and Web build were skipped. No full CI pass is claimed for that parent.
- Applied only the observed canonical formatter output to `daily_plan_session_feature.dart`, `profile_local_plan_date.dart`, `daily_plan_session_feature_test.dart` and `profile_local_plan_date_test.dart`; removed the temporary failure-only formatter diagnostic from `.github/workflows/ci.yml`. Assertions, behavior, strict formatter/analyzer/test/build gates and all other workflow steps remain unchanged.
- Source commit [`35a8032394d79c3134e2eb6dbc030475734ab5a2`](https://github.com/collab-TTAM/nihongo_daily/commit/35a8032394d79c3134e2eb6dbc030475734ab5a2), parent `b65c30b116a535ed88d82b12dda3d44619e4eb85`. Changed paths: the four Dart files above plus `.github/workflows/ci.yml`. Full recursive tree remained 229 entries / 166 blobs / 63 trees; no path/mode/type additions or removals; exactly those five blobs changed and 161 unchanged blobs were preserved. `create_tree` used exact `base_tree_sha=2316f8842ee64da9dfa291eddb473bf1be99feb0`; one-parent commit and `update_ref(expected_sha=b65c30b116a535ed88d82b12dda3d44619e4eb85, force=false)` were read back successfully.
- Cloud authoring has no Flutter/Dart SDK, so no local format/analyze/test/build is claimed. A fresh exact-head Actions run is required for `35a8032394d79c3134e2eb6dbc030475734ab5a2`; no new-head pass is claimed. PR #40 remains Draft and Issue #11 remains open. Hosted learner A/B, deployed PostgREST/RLS, Windows fresh-process restore/expiry, durable restart and physical two-device reconciliation remain separate release gates.
- Next: inspect every latest-attempt job and step on the final status-updated PR head; fix only observed failures, preserving all assertions and gates.


## Daily Plan revoked-session rendering guard — 2026-12-02 UTC

- Resumed Draft PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40) on `automation/issue-11-daily-plan`, base main `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`, starting HEAD `f61991754911a012f89c5922b568256f2f7d32ae`. The exact-head Actions [46831225958](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46831225958) completed SUCCESS on this starting SHA: repo-sanity, AI boundary, database/RLS, Flutter (format/analyze/full tests/SRS+Kanji wire/Web release) and Windows release; every returned step succeeded.
- Added a fail-closed screen state before reading the cached `dailyPlanProvider` when the captured repository lease is no longer current. This prevents a rebuilt screen from rendering a prior account's cached plan after logout/session replacement. Added a widget regression that first loads server progress, revokes the same repository lease, rebuilds the subtree, and asserts the old progress is hidden with no second RPC.
- Changed paths: `apps/flutter_app/lib/features/daily_plan/presentation/daily_plan_screen.dart`, `apps/flutter_app/test/features/daily_plan/daily_plan_screen_test.dart`, and this status file. No Auth/provider strategy, default provider, migration/RLS, server state, assertions outside the new regression, or Pro-owned N4/content changed.
- The cloud authoring runtime has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. New exact-head Actions is the required formatter/analyzer/full-test/Web/Windows verification; no result is claimed until all latest-attempt jobs and steps complete.
- Scope limit: the screen rechecks the lease on rebuild; the authenticated host must still unmount/rebuild its subtree when the owner runtime reports logout/account replacement. This is not hosted learner A/B/RLS or physical multi-device evidence. Keep #11/#15/#18 open and PR #40 Draft pending integration/release acceptance.


## Daily Plan revoked-session widget regression correction — 2026-12-02 UTC

- Resumed Draft PR [#40](https://github.com/collab-TTAM/nihongo_daily/pull/40), branch `automation/issue-11-daily-plan`, from exact HEAD `b9dfaf3ab1932bfa5fdcabed36a623535abc76cc`; base main remains `61604bc21da64a0dd94dbb97ba3c4b1d035430a6`.
- Exact-head Actions [46840089857](https://github.com/collab-TTAM/nihongo_daily/actions/runs/46840089857), attempt 1, matched this SHA and completed FAILURE. Repo-sanity (12/12), database/RLS (9/9), AI boundary (12/12), Windows release (9/9), Flutter format and Flutter analyze all succeeded. Flutter tests failed only in two new revoked-session widget cases; SRS/Kanji wire validation and Web release were skipped after the test failure.
- The full Flutter job log showed:
  1. `late response after session replacement is rejected` expected `Vui lòng đăng nhập lại.`, but the screen deliberately checks the captured repository lease before consuming provider state and displays `Phiên đăng nhập đã thay đổi`. Corrected the test expectation to the fixed fail-closed UI state.
  2. `revoked repository hides previously loaded progress on rebuild` returned the same `const DailyPlanScreen()` instance from `StatefulBuilder`, so Flutter short-circuited the child update and never exercised its build-time lease check. The test now creates a fresh `DailyPlanScreen()` instance for the requested rebuild. The stale progress and no-extra-RPC assertions remain.
- Changed paths: `apps/flutter_app/test/features/daily_plan/daily_plan_screen_test.dart` and this status file only. No production widget, Auth/session runtime, API, schema/RLS, workflow gate, default provider or Pro-owned N4/content was changed.
- The cloud authoring runtime has no Flutter/Dart SDK; no local format/analyze/test/build is claimed. A new exact-head Actions run must verify the unchanged strict formatter, analyzer, complete Flutter suite, wire checks, Web and Windows builds. PR #40 remains Draft and Issue #11 remains open.
- Next: inspect every latest-attempt job and step for the new exact HEAD. Do not treat skipped wire/Web steps as passes. Hosted signed-JWT A/B, deployed PostgREST/RLS, Windows fresh-process learner restore/expiry, durable pending-session restart and physical two-device reconciliation remain separate release gates.
