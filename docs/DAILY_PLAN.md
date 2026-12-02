# Daily Plan server snapshot — Issue #11

The additive migrations implement `get_daily_plan` and an internal trusted
study-session/progress helper described in STUDY_SESSIONS.md. The separately
versioned submit RPC is reviewed in STUDY_SESSION_API.md; no owned SDK/UI save
transport, deployed service or authenticated learner acceptance is established.
The main Flutter home remains an explicitly labeled preview; no fake save or
completion is installed. Separate Auth/SRS #37 and reader #39 remain independent.

## Transport and identity

Call Supabase RPC `get_daily_plan` with `{"p_request":{"date":"2026-10-19"}}`.
The inner object is the unchanged frozen `get_daily_plan_request`. Success is the
unchanged named response; failures are the named `error`, never an error wrapped
inside success. An adapter must distinguish these variants. Anonymous execution
is denied; an authenticated call without identity returns UNAUTHORIZED and an
unprovisioned profile returns NOT_FOUND. Unknown fields, owner/target/progress
overrides, malformed/invalid calendar dates and null/non-object requests fail.

The existing Supabase gateway verifies the end-user JWT. SQL derives identity
only from `auth.uid()`; it accepts no user ID. Fixture role/claim tests do not
verify hosted JWT signatures, issuer, expiry, profile provisioning or Auth UI.
There is no change to Auth providers/strategy or request for live credentials.

The one exposed SECURITY DEFINER function has an empty search_path and qualified
table references, explicitly filters the derived owner for every private record
and grants EXECUTE only to authenticated. Private pure helpers have no client or
service-role execution grants. Existing table/RLS/column grants remain intact;
the client cannot insert plans or overwrite their blocks/completed minutes.
The initial schema's invoker-only helper description remains historical; this
is the separately reviewed, narrowly scoped authenticated transaction boundary.

## Snapshot and allocation policy nd-plan-1

An explicit request date denotes the stored profile's local calendar day, not the
database connection's date/timezone. The caller must obtain its profile-local
date. The caller can use `ProfileLocalPlanDate.resolve` with the verified own-profile IANA timezone and an absolute instant. `DailyPlanSessionFeature.fromReadyProfile` evaluates its timezone callback only inside the caller's ready-session adapter builder, after the vault-rotation and own-profile readiness barriers. The resolver uses bundled IANA rules, normalizes legacy `Asia/Saigon` to `Asia/Ho_Chi_Minh`, never reads or changes the device's local timezone, and fails closed for an unknown zone. The feature captures the date when it is created; the host must recreate/reload it on app resume and profile-local day rollover because no midnight timer is installed. The pinned Dart 3.9.2 toolchain uses `timezone 0.10.1` (IANA data 2025b); refresh the bundled database when the SDK baseline can move to a compatible newer package. SRS candidates are
own active, matching-level items due before the *exclusive* next local midnight,
including overdue/unscheduled items. DST days may have23 or25 hours; no24-hour
UTC arithmetic substitutes for calendar conversion. Content counts are captured
in one statement snapshot and the profile is shared-locked during creation.

The seven types/order remain the frozen contract. Targets7..1440 reserve one
minute per block and apportion remaining minutes by largest remainder, with
stable original-order ties and weights19/14/19/14/14/24/9 (sum113). This exactly
reproduces20/15/20/15/15/25/10 at120. Every target has seven positive integers
summing exactly to the profile target. This policy changes no wire definition.

SRS, vocabulary and grammar use owner/active/level-filtered candidate counts;
nonempty counts give READY and empty counts BLOCKED. These are plan material
candidates, not proof of a completed study session or working hosted UI.
Kanji, listening/reading, AI conversation and quiz stay BLOCKED/0 until vetted
resources and their trusted services are connected. A reference string or
scenario row alone does not prove availability. No paid service is called.

The first insert stores policy version, level, timezone and blocks internally.
Only the four frozen response fields are returned. User/date uniqueness plus
INSERT ON CONFLICT DO NOTHING preserve the winner in READ COMMITTED; a waiting
concurrent call re-reads the committed winner. Repeated reads, changed settings,
retired/new content, a new connection and progressed/over-target plans never
rewrite an existing snapshot, row identity or generation time. Reads do not
derive progress from unvalidated study_sessions rows. Progress event ingestion,
deduplication and aggregation now have the internal boundary described below;
the authenticated end-user mutation/runtime remains required under #11.

Stored block shape/types/uniqueness/positive-minute totals are checked before
publishing success. Corrupt trusted snapshots fail closed. Unexpected failures
roll back this function's writes and return fixed Vietnamese error text. Under
stronger transaction isolation, serialization/conflict outcomes may return an
error requiring a fresh explicit transaction; only READ COMMITTED race behavior
is covered here. No automatic retry or forced success is added.

## Verification and remaining integration

`bash scripts/test_database.sh` against an empty disposable PostgreSQL17 database
retains all baseline/AI/RLS/race gates and adds `scripts/test_daily_plan.py`.
The database CI job installs the already-pinned contract validator. The script
executes native SQL role tests, validates seven actual SQL success payloads and
one redacted failure against frozen named contracts, and races two native
connections while the first insert is uncommitted, then reopens a third.

The SQL suite captures preexisting active N5/N4 content counts before adding its
own fixtures and requires exact baseline-plus-fixture totals. The earlier native
review race intentionally commits a published N5 row; it belongs in a generated
plan's global curriculum count. No prior fixture is deleted/retired to force an
empty database. Progress writes/identity and rollback probes target only this
suite's own user/date, and assertion failures include the fixed test plan payload.

SQL assertions cover all target allocations, default/min/max, anonymous/private
ACLs, missing identity/profile, strict requests, two owners/same date, active
level counts, Vietnam midnight, spring/fall DST cutoffs, leap dates/DateStyle,
started/over-target preservation, malformed storage and failure rollback. Test
fixtures only: the started145-minute result is deliberately seeded by trusted
SQL to prove preservation; it is not proof of validated session aggregation.

No local PostgreSQL is available in the authoring runtime. Native SQL, actual
wire output and race execution require exact-head CI before claiming success.
Do not reuse #37/#39's CI as evidence for this main-based branch. Keep #11 open:
authenticated session mutation/runtime, typed account-scoped app composition,
loading/error/offline/restart UI and hosted learner evidence remain outstanding.
All14 live Personal Alpha gates remain pending. No migration/deployment is
applied to a hosted database and no draft is merged by this increment.

## Typed client boundary — core-20261019T1513-plan-client

`features/daily_plan` provides immutable `DailyPlanDate`, `DailyPlan`, seven
block areas/statuses and an account-scoped `DailyPlanRepository`. Read-only
gateways remain supported; the optional submit capability is separately reviewed
in STUDY_SESSION_API.md. A real profile-local
calendar date must be supplied explicitly; no device-local date, timezone guess
or client allocation/progress write is introduced. The decoder enforces exact
fields, real Gregorian dates, seven distinct known areas, positive block minutes
summing to target, valid statuses and nonnegative integer counts. Counts outside
the exact VM/web integer range fail closed instead of rounding. Integer-valued
JSON numbers are accepted. Server over-target progress is preserved unchanged.

For reads, the repository sends only `{"p_request":{"date":"YYYY-MM-DD"}}` to its captured
session gateway. The gateway contract requires the existing owned Auth runtime
to bind a verified session/generation and a fixed `get_daily_plan` RPC, enforce
transport/size/deadline controls, and permanently revoke that lease on logout,
account/session replacement or disposal. An obsolete same-user login must not
reactivate an old gateway. The repository checks this lease before dispatch and
after both success and failure; late old-account data cannot be returned. It
keeps no cache, performs no background/automatic retries and accepts no user ID,
credentials, URL or arbitrary operation name.

Success and the frozen named error are decoded separately; malformed/unknown
fields, codes, types or mismatched response dates yield a fixed internal failure.
Raw server/transport messages are discarded. Only network/provider/limit errors
can carry retryable advice; retry always needs an explicit caller action.
Unknown transport failures are not incorrectly called offline. An adapter can
signal a known network failure using the safe typed exception.

This is an integration boundary, **not a concrete Supabase transport**. No gateway
is assembled/installed in the default app, no route/preview readiness changes,
and no account or study save is simulated. Composition with #37, authenticated
UI loading/error/offline/restart handling, real JWT/account isolation and hosted
learner acceptance remain to be integrated. Internal session ingestion is
documented in STUDY_SESSIONS.md; it is not an installed app save service.
A supplied gateway must uphold its documented lease guarantees;
the repository cannot verify Auth signatures itself.

Sixteen authored Flutter unit cases cover the canonical frozen fixture, JSON and
immutable snapshots, calendar/bounds/precision/fields/unique blocks, exact request
and fresh reload, revoked-before-dispatch, account replacement/late success,
logout/late transport failures, all safe error codes/retry policy, malformed
responses/date mismatch, explicit offline recovery and redaction. Local Dart
format and pure-source analysis passed; a standalone Dart smoke using the actual
frozen fixture/date/request/stale-session/over-target paths and all17 QA tests
passed. Full Flutter tests/analyze/build require new-head Actions: local Flutter
startup/dependency setup did not complete. Historical server head fdd5858 passed
allfive CI39275287778 jobs including native SQL/wire/concurrency/Web/Windows;
that result is not a test/build claim for this new client source.

## Internal progress ingestion

See STUDY_SESSIONS.md for the narrow service-only command, nd-study-1 time/credit
policy, atomic session/receipt/plan writes, replay/overlap handling, native tests
and the remaining authenticated runtime gate. It adds no public v0.1 endpoint or
client authority. A UI must not announce saved progress before that actual
verified backend path is integrated and returns an authoritative receipt.


## Read-only Flutter plan screen — core-20261130T1526Z

Draft PR #40 adds a navigable `/plan` screen backed by the existing typed
`DailyPlanRepository`. The screen renders the server's seven blocks, profile
date, exact completed/target minutes and explicit BLOCKED states. Over-target
minutes remain visible; the progress bar is only a bounded visual ratio and
does not alter the server value.

The default `dailyPlanRepositoryProvider` and
`profileDailyPlanDateProvider` are both null. A caller must install a repository
whose gateway is bound to its verified captured session and supply the profile's
calendar date. Missing Auth or date shows an explicit unavailable state and
performs no RPC. The screen never reads the device clock, starts a timer, invokes
`submitStudySession`, or claims saved study credit.

Widget regressions cover unconfigured/no-fetch, missing profile date/no fallback,
loading, seven-block data, preserved over-target progress, BLOCKED states,
not-found empty state, redacted offline/manual retry, late response after session
replacement and 320px/200% text. These are component tests only; hosted JWT,
profile provisioning, real session recording, crash recovery and two-device
synchronization remain release gates.


## Caller-owned study-session timer — Draft PR #40

The /plan screen now offers one explicit timer for the plan's non-BLOCKED
areas only when its injected DailyPlanRepository is backed by a current
DailyPlanStudySessionGateway. The default app provider remains null; a
read-only gateway shows an unavailable notice and cannot start or submit a
session.

The timer uses a monotonic stopwatch for elapsed display and UTC wall-clock
instants for the immutable study-submit-v1 event. It permits one active area
at a time, requires at least 60 seconds, rejects intervals over 25 hours and
fails closed if wall-clock and monotonic duration differ by more than ten
seconds. The client sends only the existing five-field event; the server
continues to derive owner, validate the profile-local day/availability/overlap,
and calculate whole-minute credit.

The UI reports success only after DailyPlanRepository.submit validates the
authoritative server response, then invalidates and reloads the plan instead of
displaying a potentially stale replay snapshot. An uncertain/nonterminal result
keeps the exact same event ID and timestamps for an explicit manual retry.
There is no automatic retry and no local success state.

**Limit:** the active timer and pending retry are in memory only. Closing or
restarting the route/process before server confirmation loses that local
pending event; no durable study-session journal or offline restart recovery is
claimed. The time is authenticated self-report, not proof of attention,
curriculum completion or mastery. Hosted JWT, real learner gateway, restart and
two-device acceptance remain open.


## Caller-owned Supabase feature composition — Draft PR #40

`DailyPlanSessionFeature.fromReadySession` is the explicit composition boundary
for the Daily Plan gateway. Its factory accepts the generic ready-session
adapter factory exposed by PR #37; the production host passes
`PersistentAccountStartup.createReadySessionAdapter` (or a typed forwarding
closure). The owner factory must be called only after startup has completed
server refresh, persisted the rotated Windows refresh secret and passed the
own-profile readiness barrier. It rejects early construction and supplies the
captured session/generation fence used by `SupabaseDailyPlanSessionGateway`.

Example once both draft branches are integrated:

```dart
final feature = DailyPlanSessionFeature.fromReadySession(
  createReadySessionAdapter: <T>(builder) =>
      startup.createReadySessionAdapter<T>(builder),
  profileDate: verifiedProfileDailyPlanDate,
);
runApp(feature.wrap(const NihongoDailyApp()));

// Before closing the caller-owned startup/runtime:
feature.dispose();
await startup.close();
```

`verifiedProfileDailyPlanDate` must be derived from the ready own profile's
IANA timezone; it is never the device clock. The feature installs the repository
and date only inside the wrapped Riverpod subtree. It does not install a global
provider, create credentials, mutate Auth, sign in, close the borrowed SDK/HTTP
client, or report local save success. The default app providers remain null.
The caller owns both startup and feature disposal order.

TEST ONLY composition coverage verifies early factory rejection, profile-date
provider installation, fixed RPC routing, A-to-B replacement and logout
revocation, and that disposing the feature does not sign out the borrowed SDK
client. This is component/fixture evidence, not hosted learner Auth, Windows
Credential Manager restore, deployed RLS or multi-device acceptance.
