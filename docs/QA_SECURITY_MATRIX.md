# QA/security regression matrix — Issue #8

Personal Alpha is **IN_PROGRESS**. `qa/matrix.json` is the maintained source for 196 assurance cases, their exact test-file anchors, reproduction steps, issue owners,
scope limits and ranked findings. `automated-baseline` means an executable test
exists; it does **not** mean it passed on the current head or proves live integration.
`pending-integration` means the specified scenario has not been observed. No
synthetic evidence or fixture may be promoted to real integration evidence.

## Observed session cancellation and SDK recovery — 2026-10-29 UTC

Saved qa/evidence/20261029-session-cancellation-39b9657.json contains the unmodified
workflow run and COMPLETE latestattempt1 jobs fetched from GitHub for exact
39b96576fab842585b00d5ef9505dde2043a923f, CI40928842980. All5 jobs/EVERY returned
step SUCCESS/no skips. Raw Flutter123642555655 shows all6 direct cancellation
cases and both actual pinned-SDK stalled/oversized login recovery tests passing.
Windows123641690643 required persistent vault/sameSDK/profile/receipt rotation
and persistent runtime cross-process markers observed. Web/Windows builds pass.
This completes verification of the recent HTTP cancellation increment, not issue20
or Personal Alpha acceptance. No new runtime code or duplicate test is introduced.

One QA inventory case anchors the existing eight tests: held/rejected cleanup,
late response, bounded byte/redirect/scope/ownership, failed login fences vault+
profile, same-owner explicit login recovers and logout clears readiness. All154
prior case objects, findings and release groups remain unchanged. Inventory155
is not155 executed tests. Snapshot verifier/QA suite/whitespace checks recorded
in PR. Source39b9657 evidence is historical for later heads, not new-head CI.

```bash
python3 scripts/verify_qa.py --head 39b96576fab842585b00d5ef9505dde2043a923f --evidence qa/evidence/20261029-session-cancellation-39b9657.json
```

HTTP/OS/unsigned JWT are TEST ONLY, SDK/journal/native probes are actual
components; no hosted learner/Auth/RLS/provider/cross-device acceptance or physical
Windows cancellation proof. Existing retry policy unchanged, no whole-SDK deadline
or cleanup completion guarantee. All14 hosted groups remain pending and --release
must fail. PR41 draft/issue18+20 open. No Pro/content/Authstrategy/API/RLS/default/
retention/merge/deploy/release/schedule changes. Next verify new exact head CI;
then continue independent app/quiz work while hosted prerequisites remain open.

## Step resource correlation — 2026-10-29

The CI verifier now requires each returned step number to be a positive JSON
integer (excluding booleans/floats/strings), strictly increasing within its job.
Duplicate or reversed step resources cannot pass behind unchanged successful
names/statuses. Gaps and repeated numbers across different jobs remain valid;
GitHub numbers jobs independently and post-action steps can leave gaps. All prior
head/run/attempt/job/step-name/completeness/status/release checks remain required.
This is metadata consistency, not authenticity or hosted learner proof.

Four added regression groups cover invalid numeric aliases in every job,
duplicate/reversed sequences, valid independent gapped sequences, and duplicated
resources in all five slots of the saved native attempt2 snapshot. Before the
fix, the three rejection groups exposed50 missed rejections. After the fix55 QA
tests pass. All original test methods retain identical ASTs; synthetic metadata
only gains API-shaped step numbers. Saved native/quiz evidence is unchanged and
both remain accepted. Fresh actual f4aa294 CI40864496130/latestattempt1 also
validates with all five jobs/every required step successful; Windows123415788312
persistent SDK/profile/receipt rotation +protected original-mismatch markers
observed. TEST ONLY native components are not hosted integration acceptance.
Inventory153 is valid, not153executed; --release still rejects all14 pending groups.
No app/default/Auth/RLS/workflow/content/retention policy or release gate changes.


## Job resource correlation — 2026-10-29

The CI evidence verifier now requires unique positive integer job IDs, strict
integer run/attempt fields, the exact repository/run API run_url and the exact
repository/run/job browser html_url. A green job whose resource link points at
another repository, run or job cannot count as correlated evidence. All previous
head, latest-attempt, completeness, job, step and pending release checks remain.
These are consistency checks, not cryptographic authentication: a fabricated
self-consistent document is still not observed GitHub evidence. Continue fetching
fresh workflow metadata and all latest-attempt jobs from the connected service.

Four regression groups exercise invalid/duplicate IDs, resource link substitution,
numeric aliases and each of five swapped job links in the actual saved native
attempt2 snapshot. That last regression reproduced five missed rejections before
the change and passes after it. All original test methods are unchanged; the
synthetic fixture adds API-shaped resource fields only. Both saved native and
quiz-history snapshots still pass their exact-head baseline checks. --release
still fails with all14 integration groups pending. QA51 pass locally; inventory153
is not153 executed integration cases. No application/runtime/CI/security policy
or live learner acceptance change follows.

## Observed quiz history component evidence — 2026-10-29

Saved `qa/evidence/20261029-quiz-history-c0039dd.json` contains the unmodified
workflow-run and complete latest-attempt jobs fetched from GitHub for exact
`c0039dd94cd23b7685c16036b7a11ae95af719b8`, run40805010560/attempt1.
All5 jobs and every returned step completed successfully. Flutter123222297423
logs show clean analysis,1491 tests (including the extended actual-journal filter
journey) and five Chrome tests; Web/Windows builds and retained native/SQL/Edge
gates passed. Windows123221810794 logs show both post-decrypt native markers.
The new matrix case anchors level/errors filtering,20-row boundaries and the
actual journal/SDK mounted-history A/B/A continuation. Inventory is152, not152
executed tests. This is observed source/component evidence, not release evidence.

```bash
python3 scripts/verify_qa.py --head c0039dd94cd23b7685c16036b7a11ae95af719b8 --evidence qa/evidence/20261029-quiz-history-c0039dd.json
```

The snapshot belongs only to that exact parent source. It does not prove CI for
a later documentation/QA commit. The verifier checks metadata correlation and
completeness, not cryptographic origin or live functionality. Adding `--release`
must still fail because all14 integration gates remain pending. HTTP/unsigned JWT/
vault are TEST ONLY, and graceful same-process reopen is not hosted JWT/RLS,
physical Windows startup, hardware loss or multi-device learner acceptance.
No production data, credentials, deploy or release activation is included.

## Baseline inventory and reproducible runs

Run from the repository root unless a working directory is stated. Use Python 3.11+
(the verifier uses pathlib containment), Node 24 and Flutter 3.35.4 / Dart 3.9.2.
Create `apps/flutter_app/build` before the two Dart wire verifiers. Never run the
SQL bootstrap on a hosted, production or existing database; use a new empty
**disposable PostgreSQL 17** database as documented in `supabase/README.md`.
The matrix's reproduction strings are instructions; the checker never executes them.

```bash
python3 -m pip install -r contracts/requirements.txt
python3 scripts/verify_qa.py
python3 -m unittest discover -s qa -p 'test_*.py' -v
python3 contracts/validate.py
python3 -m contracts.validate_content
python3 -m unittest discover -s contracts -p 'test_*.py' -v
```

Database: `bash scripts/test_database.sh` with the supported disposable
`TEST_DATABASE_URL`; it applies migrations, real SQL `SET ROLE`/RLS tests and two
native concurrency tests. Setting an auth fixture's user ID does not validate a JWT.

In `backend/ai`: `npm ci --ignore-scripts --no-audit --no-fund`,
`npm audit --omit=dev --audit-level=moderate`, `npm run format:check`,
`npm run check`, `npm test`. From root regenerate `wire.ts`, format in backend/ai,
and inspect `git diff --exit-code -- src/wire.ts` there as CI does. All provider,
Auth, limiter, context and memory-store ports in these tests are fixtures.

In `apps/flutter_app`: enforce the lock with `flutter pub get --enforce-lockfile`,
run `dart format --output=none --set-exit-if-changed .`, `flutter analyze`,
`flutter test`, both `tool/verify_srs.dart` and `tool/verify_kanji.dart`; validate
actual output using `contracts.validate_srs_wire` / `contracts.validate_kanji_wire`
from root. Build web release; build Windows release on VS 2022/Windows-compatible
runner. Build artifacts do not prove an interactive app launch or live learner flow.

| Baseline case | CI job | Scope and limit |
| --- | --- | --- |
| `wire-validation` | repo-sanity | Unknown owner/fields, rating correctness, finite numbers, dates and bounded outputs. Schema tests do not verify JWT or RLS. |
| `content-integrity` | repo-sanity | Counts, unique IDs/text, references, Japanese readings and absent assets. Small original N5 seed only; no N4/audio/reference stroke corpus or independent teacher review. |
| `rls-isolation` | database | Actual SQL roles A/B, parent message reads, forbidden writes, private functions. Native SQL fixture auth.uid() is not verified GoTrue/JWT/PostgREST integration. |
| `review-storage` | database | Immutable original result replay, changed-input conflict and native two-session uniqueness. Storage helper race is not an atomic submit_review endpoint or updated scheduler counters. |
| `review-transaction` | database | Authenticated SQL RPC validation/replay/rollback, 26 SQL/Dart cases and five native races. SQL auth fixtures do not establish JWT/PostgREST/Flutter/UI integration. |
| `ai-sql-receipts` | database | Private token ownership, scoped claim/completion, privileges and rollback. Helpers do not persist conversation messages/session in a real adapter transaction. |
| `ai-claim-race` | database | Two native sessions grant exactly one dispatch owner. SQL claims do not prove upstream delivery, recovery or two distinct session events. |
| `srs-policy` | flutter | Versioned 26 policy pairs, offsets, stale events and actual Dart wire output. Pure scheduler; no authenticated persistence, queue or integrated review UI. |
| `kanji-capture` | flutter | Bounded capture/time/multiple pointers, undo/clear and synthetic scoring. Synthetic fixtures never establish canonical stroke order, recognition or learner grades. |
| `preview-ui` | flutter | Navigation, recovery, loading/error/retry/empty and large text layouts. Widget tests exercise a labeled demo; no interactive web/Windows or account/study flow evidence. |
| `ai-boundary-faults` | ai-boundary | Missing/expired/forged identity, limits, provider malformed output/timeout and safe errors. Auth/limiter/provider ports are test fixtures, not JWT verification or distributed rate limiting. |
| `ai-retry-recovery` | ai-boundary | Duplicate concurrent requests, changed input, pending recovery, commit failure and immutable results. Memory test store and lookup fixture are not durable process restart or provider reconciliation. |
| `dependency-audit` | ai-boundary | Pinned patched Ajv, production audit and unchanged generated schema projections. Production npm audit snapshot alone does not establish security of Flutter/native/dev dependencies or application. |
| `qa-evidence` | repo-sanity | Reject missing/skipped/pending/stale-head/mixed-attempt CI evidence. Checks saved Actions metadata, not test execution/authenticity or integration completion. |

## Observed evidence and current-head merge check

Prior main `98397e72bee41924840ed87f998d40f1b8e2c7fe` has observed successful
[CI run 38453557158](https://github.com/collab-TTAM/nihongo_daily/actions/runs/38453557158)
with all five jobs. PR #32's separately reviewed head `e3200bc6` passed 38 Node
and 91 Flutter tests, original 34 Python tests, 28 added SQL assertions and native
claim/review races; see PROJECT_STATUS for exact links/limits. These historical
results do not certify the new #8 head. Current-head PR CI is still required.

`verify_qa.py --evidence evidence.json --head FULL_40_CHARACTER_SHA` verifies a
saved GitHub workflow-run object and the complete latest-attempt jobs response.
It requires the repository/workflow/trigger, explicit head, run ID/attempt, all six
jobs and critical steps to match and finish successfully. Missing/paginated,
duplicate, skipped, cancelled, failed, queued or mixed-attempt data fails closed.
Unreviewed additional jobs also require updating the inventory. Preview producers
only upload their bundles; the separate `preview-artifacts` job depends on both
completed producer jobs, downloads each stable artifact name, then verifies the
source/checkout/run/attempt provenance and complete byte inventory. This avoids
asking a still-running producer job to discover and download its own artifact.
The verifier checks correlation/completeness, **not authenticity**, elapsed testing
or semantic test coverage. Retrieve the evidence freshly from the connected GitHub tools or GitHub
API, inspect the source URLs, and review diff/acceptance separately before merging.
Do not synthesize or rewrite metadata to pass. Unit-test fixtures are TEST ONLY.

Example using an already authenticated GitHub CLI, without requesting secrets:

```bash
gh api repos/collab-TTAM/nihongo_daily/actions/runs/RUN_ID > /tmp/qa-run.json
gh api 'repos/collab-TTAM/nihongo_daily/actions/runs/RUN_ID/jobs?filter=latest&per_page=100' > /tmp/qa-jobs.json
python3 - <<'PYDATA'
import json
from pathlib import Path
Path('/tmp/qa-evidence.json').write_text(json.dumps({
    'run': json.loads(Path('/tmp/qa-run.json').read_text()),
    'jobs': json.loads(Path('/tmp/qa-jobs.json').read_text()),
}))
PYDATA
python3 scripts/verify_qa.py --evidence /tmp/qa-evidence.json --head FULL_40_CHARACTER_SHA
```

Inspect pagination: an incomplete jobs response is rejected. Do not concatenate
old attempts. No logs, tokens or transcript contents are needed. A rerun changes
run_attempt, so fetch the run and latest jobs again rather than mixing snapshots.
CI runs the inventory/test regressions; the external evidence check is performed
**after** all jobs complete, avoiding a job trying to certify its own success.

## Ranked findings

Severity ranks impact **if the missing boundary were activated without evidence**;
coverage gaps are not claims of an observed exploit. No unremediated vulnerability
is asserted solely from a missing test. A clean production npm audit is not a full
application security review. No runtime activation or security weakening is included.

| ID | Severity / kind | Finding and action |
| --- | --- | --- |
| SEC-01 | high / coverage-gap | Real identity verification, session lifecycle and cross-account cache isolation remain unverified. This is missing release assurance, not a proven exploit. Complete #20/#15; run actual A/B, expiry/restart/sign-out cases before enabling personal data flows. |
| SEC-02 | high / coverage-gap | Distributed limits, trusted message/session transactions and upstream reconciliation are not bound in the runtime. Fixture success cannot authorize real provider calls. Complete #31/#17 with durable commit-before-dispatch and correlated lookup-only recovery; retain safe pending state. |
| SEC-03 | high / coverage-gap | Local atomic SQL RPC is tested, but real identity/transport, integrated review UI and durable retry queue remain unverified. SQL fixture success alone does not establish an end-to-end review flow. Complete #22 then #15; test two native clients, rollback/counters/parity/conflicts. |
| SEC-04 | medium / coverage-gap | Audio contract, permissions and retention assurance is missing. No audio collection should be inferred from text schemas. Review #17 audio design and applicable user gates before activation; test denial/disconnect/retention. |
| SEC-05 | medium / coverage-gap | No observed interactive browser/native launch evidence; CI builds and widget tests do not cover artifact launch failures. Run exact artifact smoke on supported browser/Windows in #18 and preserve redacted environment/assertions. |
| DEP-01 | medium / remediated-dependency | PR #32 remediated Ajv GHSA-2g4f-4pwh-qvx6 with 8.20.0 and disabled $data; production audit passed at reviewed head e3200bc6. Retain moderate production audit and monitor new findings; do not disable tests or generalize this snapshot to overall security. |

## Personal Alpha release gate checklist

Every row below is unchecked; all require observed integrated evidence. Run
`python3 scripts/verify_qa.py --evidence ... --head ... --release` to obtain a
nonzero result while these cases are pending, even if baseline CI is green.
The v1 inventory intentionally does not accept a free-form `passed` status for
live cases. When implementation/evidence arrives, review a versioned extension
with commit/environment/command/source evidence rather than silently changing a
status label. #18 owns that integrated release decision; #8 closes only inventory.

| Gate | Owner issues | Required evidence |
| --- | --- | --- |
| [ ] `auth-live` | [#20](https://github.com/collab-TTAM/nihongo_daily/issues/20), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Non-production Supabase: login A/B, verify issuer/signature/expiry, provision profiles from trusted identity, restart/restore, sign out/switch and inspect caches. Record exact commit/environment and redacted assertions. |
| [ ] `review-rpc` | [#22](https://github.com/collab-TTAM/nihongo_daily/issues/22), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Execute real submit_review under A/B: duplicate/changed/concurrent payloads, stale new event, future skew, inactive/wrong-type curriculum, forced rollback and Dart/SQL parity; observe counters/original responses. |
| [ ] `daily-plan` | [#11](https://github.com/collab-TTAM/nihongo_daily/issues/11), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | At local midnight and timezone changes: generate/retry existing plan, record duplicate sessions, exceed target, restart; verify progress preserved and unavailable AI BLOCKED. |
| [ ] `study-flows` | [#12](https://github.com/collab-TTAM/nihongo_daily/issues/12), [#34](https://github.com/collab-TTAM/nihongo_daily/issues/34), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Select actual N5/N4 items, display readings/examples/meaning, load/error/empty/offline, complete validated study session; verify no simulated audio/completion. |
| [ ] `n5-coverage` | [#26](https://github.com/collab-TTAM/nihongo_daily/issues/26), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Check reviewed count/topic/grammar-skill target against versioned exports and real study/quiz/listening flows; record linguistic review and asset gaps. |
| [ ] `n4-coverage` | [#14](https://github.com/collab-TTAM/nihongo_daily/issues/14), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Validate N4 exports/references/version/counts, review Japanese/Vietnamese examples and exercise actual N4 study screens. |
| [ ] `kanji-real` | [#16](https://github.com/collab-TTAM/nihongo_daily/issues/16), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Reproduce pinned licensed import, validate counts/lookup/order/coordinates; draw correct/wrong/missing references, verify honest feedback, record persisted attempt through trusted service. |
| [ ] `ai-runtime` | [#31](https://github.com/collab-TTAM/nihongo_daily/issues/31), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | On verified runtime with A/B: two distinct and same session events, sequence/ownership, crash before/after dispatch/commit, pending reconciliation; verify JWT and global limiter. |
| [ ] `ai-live` | [#17](https://github.com/collab-TTAM/nihongo_daily/issues/17), [#31](https://github.com/collab-TTAM/nihongo_daily/issues/31), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Call approved backend provider through verified user session; validate outputs, rate/size/deadline failures, original retry result and provider correlation without duplicate billing. |
| [ ] `voice-live` | [#17](https://github.com/collab-TTAM/nihongo_daily/issues/17), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Review audio contract/retention/permissions; record/upload or stream and play a real conversation on supported devices; test denial/disconnect and approved retention. |
| [ ] `offline-sync` | [#15](https://github.com/collab-TTAM/nihongo_daily/issues/15), [#20](https://github.com/collab-TTAM/nihongo_daily/issues/20), [#22](https://github.com/collab-TTAM/nihongo_daily/issues/22), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Run two clients A/B, go offline, queue immutable event IDs/times, restart, reconnect/resend, provoke stale/two-device conflict and account switch; inspect retained authoritative state. |
| [ ] `quiz-progress` | [#13](https://github.com/collab-TTAM/nihongo_daily/issues/13), [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Submit correct/wrong/repeated/duplicate attempts; verify owner history/counters, empty state and recommendations referencing curriculum; inspect dashboard. |
| [ ] `browser-windows-smoke` | [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Serve exact web artifact; launch exe with DLL/data directory on Windows 2022-compatible toolchain; inspect 320/375/desktop/200% text, navigation, refresh/deep-link and console; record OS/browser/build SHA. |
| [ ] `learner-journey` | [#18](https://github.com/collab-TTAM/nihongo_daily/issues/18) | Exact tested commit: login -> plan -> study -> review -> quiz -> Kanji -> conversation/voice -> progress; restart/two-device sync, no critical defects; preserve rollback/recovery and evidence. |

For #18, store exact code SHA, OS/runtime/browser, commands/scenarios, observed
assertions, CI/artifact URLs, redacted integration results, unresolved findings
and recovery/rollback instructions. Do not infer evidence from issue closure,
static mocks, SQL bootstrap identities or a successful executable build.

QA identified the unassigned Listening/Reading module and created #34; preserve
its audio availability/valid-session acceptance. No secrets are requested in chat.
Human gates in AUTOMATION.md remain unchanged: destructive migrations, production
or App Store release, auth strategy, expanded collection, material AI spend,
production deletion and security reduction. No deployment/release is performed.
Next sequential implementation priority: #22 atomic authoritative review path;
#31 runtime binding and #11 plan/session integration remain queued independently.

## Native lossless compaction baseline

`native-journal-compaction` adds actual-file/subprocess replacement/reopen,
legacy preservation, immutable replay/conflict, write-failure and full-cap
checks. See JOURNAL_COMPACTION.md. CLI is mandatory on Linux/Windows. QA now
has 37 groups with all 14 release integrations pending; no hosted acceptance.

## Browser transactional review baseline

`browser-transactional-review` requires pure ledger checks, actual Chrome
IndexedDB connection contention/reopen and compiled-Dart real page refresh/
second-tab preservation. See BROWSER_REVIEW_STORE.md. QA38 groups, all 14
release gates pending. Fixture Auth/RPC, modeled quota/rollback and a localhost
probe do not prove configured live learning or eviction/power-loss survival.

## Receipt-cache retention baseline

`receipt-cache-retention` covers explicit successful-receipt trimming, preserving
all pending/rejected/other-owner records, original server-fixture replay, 600
reviews, failure rollback and native process reopen/actual IndexedDB contention.
QA39 groups, all 14 releases pending; see RECEIPT_CACHE_RETENTION.md. Default
policy disabled. Hosted receipt retention and signed-in learner proof outstanding.

## Own-profile bootstrap baseline

`own-profile-bootstrap` tracks narrow caller-derived bootstrap, preserved
settings, rollback/A-B isolation/observed native concurrency, same-run native
SQL-to-Dart projection and two captured SDK/HTTP fixture cases. See
OWN_PROFILE_BOOTSTRAP.md. QA40 groups, all 14 release cases pending; no actual
login, JWT signature verification, secure token restore or hosted acceptance.

## Account/profile readiness baseline

`account-profile-readiness` tracks ten pure scenarios, five widgets and two SDK
HTTP cases, including synchronous logout fencing and late-response rejection.
See ACCOUNT_READINESS.md. QA41 groups; all 14 live release integrations remain
pending. Default account runtime null; configured assembly is not hosted login
or secure token restoration evidence. All previous CI gates remain required.

## Windows session-vault baseline

`windows-session-vault` adds twelve pure input/order/error cases, four mocked
platform-channel cases and actual Windows Credential Manager process-reopen,
project-isolation/corruption/bounds/clear checks. Native bridge compiles in the
Windows app. See WINDOWS_SESSION_VAULT.md. QA42 groups, all 14 live integrations
pending. Explicit component only; no SDK persistence/rotation/restoration or
interactive bridge-to-OS/hosted Auth claim. Other platforms fail unavailable.

Owned persistent SDK/vault lifecycle is an additional fixture baseline in
PERSISTENT_SESSION_LIFECYCLE.md. It retains all live release gaps and existing gates.

## Windows process restoration evidence — 2026-10-14

Source e39d6fee CI38590916038 executed actual Flutter runner vault/runtime
probes with production Credential Manager/native journal across separate
processes, including rotation-before-profile and original pending-event retention.
312 Flutter/five Chrome and all retained five-job gates passed; raw exact-head
metadata checked. QA baseline anchors now include these probes. Auth HTTP/JWT
signatures remain simulated; all 14 hosted release integrations remain pending.
No release status/security gate is relaxed.

## Configured startup host baseline — 2026-10-14

Source 9388b581 CI38593010698 passed 324 Flutter/five Chrome and every retained
five-job baseline gate. Added eight controller/four startup widget cases and
`account-startup-host` QA anchors. Fixtures prove loading/error/login/retry/close
behavior, including 320px/200% and late owner cleanup; no hosted identity or
UI-to-OS learner acceptance. All 14 live release groups stay pending.

## Opt-in refresh scheduler baseline — 2026-10-14

Source c65528fb CI38596070841 passed 339 Flutter/five Chrome and all retained
five-job gates. Twelve scheduler/two pinned-SDK/one foreground widget cases
cover identity/expiry/rotation/failure/disposal guards. `owned-session-refresh`
tracks fixture scope; all 14 live groups remain pending. Hosted expiry/rotation,
background/OS suspension and two-device acceptance are not inferred from CI.

## Safe account notice baseline — 2026-10-14

Source bb6be63d CI38599504856 passed 347 Flutter/five Chrome and all retained
five-job gates. Seven notice/provider/widget plus one pinned-SDK case prove fixed
messages, credential clearing, no authorization from display, source ownership
and explicit login recovery. The configured-host no-fields assertion is retained
with source/state propagation checks before rendering. `account-session-notice`
tracks fixture scope; all 14 live release integrations remain pending.

## Explicit Windows staging assembly baseline — 2026-10-14 UTC

Source 5be34663 CI38605205617 passed 356 Flutter/five Chrome and every five-job
gate, including configured Windows main build, real LocalAppData project-scope
marker and empty-vault factory/start/close/journal lease reopening. Normal preview
rebuilt before upload. windows-staging-bootstrap tracks fixture/native/build scope;
no hosted login/JWT/learner/full configured GUI proof. All 14 live groups pending.

## Cancelable Windows close baseline

Source `2aa94639e99dc38c9af9f5734eba7b47c52a3469` passed all five jobs in https://github.com/collab-TTAM/nihongo_daily/actions/runs/38611061291 .
Observed 360 Flutter/five real Chrome tests and retained native/SQL/wire/security
gates. Four widget exit cases assert delayed/concurrent drain, fixed failure/
explicit retry, late factory/restore, retained router/form listener identities,
null account override, hidden/disabled/cleared fields and focus exclusion.
Two actual native CloseMainWindow phases verify an empty-vault staging owner's
awaited drain, cancellation/retry, real journal lease release and natural exit.
Windows fixed close marker, configured staging build and normal preview rebuild
passed. Raw exact-head/every-critical-step QA passed; following metadata successor
has separate CI. New cancelable-window-exit case brings inventory to 48.
All 14 live release groups remain pending; no hosted/logged-in learner or
uncancelable logoff/power-loss proof. This hook does not replace persistence.

## Reproducible native receipt rerun evidence — 2026-10-29 UTC

Source9c986e0401d37ee13cee139280ecd23b33ce077d CI40840683867 latestattempt2
passed all5 jobs/EVERYstep/no skips, including audit. Attempt1 failed the npm
advisory endpoint read ECONNRESET; its skipped AI steps are not passes. Save the
unmodified workflow-run and complete attempt2 jobs in
qa/evidence/20261029-native-receipts-9c986e0-attempt2.json. Reproduce using:

```bash
python3 scripts/verify_qa.py --evidence qa/evidence/20261029-native-receipts-9c986e0-attempt2.json --head 9c986e0401d37ee13cee139280ecd23b33ce077d
python3 -m unittest discover -s qa -p 'test_*.py' -v
```

The new QA regression accepts this actual API-shaped rerun snapshot and rejects
an attempt1 job substituted into each of its five job slots. Original synthetic
negative cases remain. New matrix group anchors the mandatory native all-operation
protected receipt status/binding/preservation/no-redispatch/stale-close checks.
Windows123349945245 logs contain both persistent vault/same SDK/profile/receipt
and new protected turn/finish markers. Snapshot validation checks correlation and
completeness, not cryptographic authenticity, marker contents or hosted acceptance.
Auth/JWT/profile/receipt HTTP remain TEST ONLY; payloads remain in memory. No
server receipt release, durable payload retention, hosted learner/provider/RLS or
all14 Personal Alpha acceptance follows. Saved evidence verifies its parent source
only; the new QA/docs successor needs its own exact-head/latest-attempt CI.


## Quiz source-order contract v2 — 2026-11-09

Three automated-baseline cases now cover the separate report-v2 schema,
deterministic active-content reconstruction and additive PostgreSQL source-order
constraints. Repo-sanity validates the strict four-version contract fixtures;
AI-boundary tests exact vocabulary/grammar choice order, first-occurrence labels,
target slots, stale distractor versions and malformed ordinals; database CI
applies the additive migration and tests uniqueness/nonnegative/active-row
constraints. These cases increase the inventory to165.

They are component gates only. The content importer has not populated source
ordinals for existing active curriculum, the v2 ledger/route and Dart adapter
remain unwired, and hosted signed-JWT/PostgREST/A-B learner acceptance is still
pending. No source content, N4 Pro scope, public grant, mastery or study credit
is activated.


## Read-only quiz source-order export — 2026-11-09 UTC

One new automated-baseline case brings the inventory to166. The exporter reads
the canonical manifest and vocabulary/grammar arrays and emits a deterministic
ID/level/source_ordinal/content-version/active projection with SHA-256 hashes
of the exact manifest and source files. Each ordinal is the original zero-based
array position, including inactive rows; ordinals restart independently for
each table and JLPT level. It rejects duplicate JSON keys/IDs, mismatched
manifest counts/levels, invalid metadata and pre-existing source_ordinal fields.

Ten standard-library regression tests use temporary synthetic N5/N4 datasets to
verify ordering, inactive-row gaps, per-table/per-level isolation, provenance,
CLI JSON and fail-closed malformed inputs. Repo-sanity runs the real N5 export
only. The generic N4 path is not run against Pro-owned curriculum in this core
increment; no N4 source/content test/document is modified.

This is a read-only import projection, not a database importer. It does not
populate existing active rows, issue SQL, use credentials, activate content or
change v2 validation. The v2 route/typed adapter and hosted signed-JWT learner
acceptance remain pending; all14 Personal Alpha release groups remain pending.

The new case stores its two commands in case-scoped `ci_steps`, checked against
the declared repo-sanity job block by `scripts/verify_qa.py`. The global
`ci_gates` list remains the stable historical evidence baseline, so older
unmodified Actions snapshots are not retroactively required to contain steps
added after their source commit. The case-specific commands are still required
to exist in the current workflow and cannot be moved to another job.


## Windows-native quiz history execution — 2026-11-11

The Windows-2022 CI job now runs both existing native quiz journal suites with
real temporary files. The vocabulary suite starts a separate Dart process to
verify flushed history survives process exit and the exclusive OS lease rejects
a second writer. The grammar suite exercises owner isolation, exact replay and
conflict, close/drain, incomplete-tail repair, complete-corruption preservation,
record/byte bounds and link rejection. The vocabulary suite also injects a partial write and a post-flush reported failure, proving fail-closed poisoning, incomplete-tail-only repair, exact-event replay and no duplicate record. The Windows gate is named
`Verify native quiz history journals on Windows`; its exact test anchors and reproduction command are tracked in
`qa/matrix.json`. This step is case-scoped in `ci_steps`, not added to the global
historical `ci_gates` list, so previously saved Actions snapshots are not
retroactively required to contain a later workflow step.

This adds one automated-baseline case (inventory: 174). The test files themselves
are unchanged; the new Windows job step is the execution coverage. The cloud
authoring runtime has no Windows OS or pinned Flutter SDK, so no local Windows
test pass is claimed. Exact-head Actions must complete the new step successfully.
This is component evidence only, not hosted Auth/JWT/RLS, backup, sync, hardware
power-loss or learner acceptance. The quiz journals remain opt-in and do not
activate default save, mastery or study credit.


## Undeployed nd-quiz-report-2 Supabase Edge binding — 2026-11-11

The QA inventory now contains 175 cases. A new automated-baseline case covers
the fixed server-only Edge binding, strict required environment names, exact
HTTPS/loopback origin allowlist, credential-free CORS preflight, rejection
before submitter dispatch, redacted failures, explicit gateway
`verify_jwt = true`, Deno type-check and a no-remote bundled function entrypoint.
Its function-specific CI step is case-scoped in `ci_steps`; the stable global
historical gate list is unchanged.

This verifies source/configuration structure and the Deno bundle only. It does
not execute a deployed Supabase Edge Runtime, configure the required protected
environment, prove gateway signature/expiry or PostgREST/TLS/RLS, or show a
hosted A/B learner save. The function is undeployed and the default quiz save,
mastery, SRS mutation and study credit remain disabled. All 14 Personal Alpha
release groups remain pending.


## Caller-owned quiz receipt close/drain — 2026-11-12 UTC

The Flutter baseline now covers transport-level abort/drain of an active replay-only
lookup and the owning Supabase runtime's shutdown ordering. Close rejects new calls,
aborts active requests, waits for accepted operations to settle, and keeps the
borrowed Auth observer alive until that drain completes. A late found response
after session/runtime revocation is rejected; an unresolved lookup still cannot
trigger submit/retry or release local history.

The transport test uses a held TEST ONLY HTTP client; the runtime test uses the
actual pinned Supabase SDK with fixture HTTP/OS. These checks establish component
lifecycle ordering only, not hosted signed-JWT learner A/B, deployed PostgREST/RLS,
remote receipt availability, multi-device sync or Personal Alpha acceptance.


## Explicit quiz-report action and receipt reconciliation — 2026-11-15

The QA inventory increases from 178 to 179 cases. The new
`quiz-report-v2-explicit-action` case anchors the completed vocabulary/grammar
UI, explicit submit action, exact-request receipt lookup, rate-limit-only manual
retry, and late account-change suppression.

The action is available only when a caller-owned ready runtime explicitly
provides the transport. The default preview source remains null. A local device
history write is still separate from a server report; a server receipt does not
establish mastery, SRS, study time or progress. Fake submitter widget tests are
component evidence only, not hosted JWT/Edge/PostgREST/RLS or multi-device
acceptance.


## Verified-owner v2 quiz history reader — 2026-11-16 UTC

The internal `quiz_report_v2_history.ts` reader returns only the verified
caller's immutable receipt history. It verifies Auth before PostgreSQL, binds
the verified owner to `auth.uid()`, checks the private table's SELECT
capability and enabled RLS, and executes in a read-only transaction. The only
filters are fixed N5/N4 and vocabulary/grammar enums; page size is 1–100 and
keyset order is server `received_at` plus event UUID. Stored request/response
JSONB is decoded and correlated before return. No owner-supplied query, SQL,
write capability, public route, migration, grant or default app binding exists.

The new Node test covers invalid/duplicate request keys, invalid Auth,
owner-supplied field rejection, parameterized filters/cursors, malformed
receipts, RLS/permission failure, identity mismatch and cancellation. The
native PostgreSQL A/B test uses synthetic TEST ONLY Auth identities and
disposable receipts; it is not hosted JWT/PostgREST/RLS or learner evidence.
Pagination bounds returned rows, but no dedicated history index was added, so
scan/sort cost can grow with an owner's receipt count. Issue #13 and Personal
Alpha remain open.


## Verified-owner v2 quiz history Edge route — 2026-11-16 UTC

The internal receipt reader is now composed into the dedicated
`quiz-report-v2-history` Supabase Edge Function. The function reuses the fixed
trusted server configuration and has an explicit `verify_jwt = true` gateway
setting; the existing Supabase Auth verifier still checks the bearer before
PostgreSQL is opened. The read-only transaction retains its verified
`auth.uid()` owner, RLS/SELECT checks, fixed N5/N4 and vocabulary/grammar filters,
and 1–100 keyset pagination.

The HTTP/Edge composition adds bounded raw-body and deadline handling,
no-store safe responses, exact-origin credential-free CORS, and a dedicated
Deno bundle/type-check target. Tests verify exact bearer/filter forwarding and
that an untrusted origin cannot reach the reader. No learner-supplied owner or
SQL is accepted; no write path, migration, grant, RLS, Auth strategy or provider
change is introduced.

This endpoint is authored and CI-verified only after its exact-head workflow
completes. It is not deployed and does not yet provide a Flutter history UI,
hosted signed-JWT/PostgREST/RLS learner A/B, durable cross-device history,
mastery, SRS or study credit. Issue #13 and Personal Alpha remain open.


## Server quiz weak-point projection — 2026-11-17

The explicit /overview receipt snapshot derives up to five review suggestions
only from the loaded page and current deterministic curriculum. Exact target
version, ordered choice IDs and all displayed versions must match;
vocabulary/N5/N4/grammar-primary/grammar-correction stay separate. Repeated
wrong answers are counted within the page; a later correct answer clears the
current suggestion; equal-time contradictory outcomes are omitted. Current
content read failure suppresses suggestions without hiding receipt totals.

The server-quiz-current-content-weak-points automated-baseline case adds pure
and widget regression anchors. TEST ONLY readers/content snapshots do not
complete quiz-progress/progress-overview release groups or prove hosted
Auth/JWT/RLS, deployment, mastery or sync.


## Flutter formatter diagnostic and fail-closed CI evidence

The Flutter job keeps `dart format --output=none --set-exit-if-changed .` as a
blocking gate. Its diff diagnostic now uses `if: always()` and checks the
formatter step outcome: it prints `git diff -- .` only when formatting fails,
and otherwise prints a fixed no-diff message. This prevents a clean format run
from containing an expected `skipped` step, which the fail-closed
`scripts/verify_qa.py` evidence verifier intentionally rejects. A formatter
failure still fails the job; the diagnostic does not use `continue-on-error`,
and analyzer/tests remain downstream of successful formatting.

`qa/test_ci_formatter_diagnostic.py` protects the workflow condition and the
strict formatter/analyzer/test gates. The `formatter-diagnostic-no-skip`
automated baseline is tracked in `qa/matrix.json`; it is not a hosted learner
or interactive browser/Windows release proof.


## Kanji guide timed playback — 2026-11-27

The existing attributed KanjiVG guide now has explicit sequential step playback
(approximately 650 ms per stroke), pause/resume, restart from the first stroke
when started at the end, and manual-step override. Collapse and character
replacement/disposal cancel the timer. Two widget tests anchor progression,
pause/resume, terminal stop, manual override and route disposal in
`kanji_stroke_guide_test.dart`. This is display-only guidance over the existing
8 N5 / 95 N4 subset; it is not stroke recognition, a real score, mastery or
study credit. The prior documentation header was stale (183 versus 191 actual
matrix cases); this checkpoint reconciles it to 192 after adding the new case.
The first exact-head run [45967192813](https://github.com/collab-TTAM/nihongo_daily/actions/runs/45967192813) exposed a stale case-specific step label; it was corrected to the actual formatter/analyzer/test steps in `.github/workflows/ci.yml`. Repo-sanity failed before Flutter ran, so no playback widget pass is claimed.
Exact-head Flutter CI is required; no hosted learner/teacher or real-grading
acceptance is inferred.


## Owned study-session SDK account switch — 2026-12-01

A new Flutter baseline anchors an actual pinned-Supabase-SDK A-to-B regression. Account A holds a durable study-session submit across logout; account B becomes ready but cannot recover A's pending event; A's late success is fenced; and a later explicit A login can recover and replay the same immutable event. The case is automated component coverage only: Auth/profile/HTTP are TEST ONLY, and it does not establish hosted signed-JWT/RLS or physical multi-device acceptance.
