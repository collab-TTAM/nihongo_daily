# Scoped interface review — study-submit-v1

The private completed-session ledger passed native SQL/ACL/wire/replay/overlap/
rollback/races at02e9ee0, CI39307231511 allfive jobs. The next integration step
needs a learner mutation without a service credential or caller-supplied owner.
This addition has a separately versioned contract at `contracts/study/v1`;
all frozen `contracts/v0.1` files and existing endpoint semantics are unchanged.

## Ownership and compatibility review

`public.submit_study_session(p_request jsonb)` grants EXECUTE only to
authenticated. It derives the owner exclusively from the existing `auth.uid()`
boundary and invokes the private atomic ledger. It is a narrow definer with an
empty search_path/qualified calls; anonymous and identity-free service-role
execution is denied. Private-helper/table grants and all existing client table
RLS/grants remain unchanged. Auth providers, lifecycle and strategy are unchanged.
No new personal-data fields, scores or paid calls are introduced.

The Supabase gateway must validate the actual signed JWT before this role is
entered. Native claim fixtures do not establish signature/issuer/expiry/revocation
or genuine A/B learner identity. No hosted configuration/migration is applied.

The operation records **authenticated self-reported elapsed study time**. It
does not prove attention, successful recall, completion of curriculum or mastery,
and it never creates scores/SRS learning results. This is the explicit policy
choice for personal study minutes; only independent validated review/quiz/grading
events can establish learning outcomes. Current BLOCKED resources still cannot
accrue time. All existing interval/day/availability/replay/overlap rules remain.

## Request, response and retry policy

Send exactly five strings as `p_request`: client_event_id, plan_date, session_type,
started_at, ended_at. No owner, actual/planned/completed minutes, metadata or score
is accepted. This public version requires explicit UTC uppercase Z and at most
six fractional digits; the internal service helper retains offset support.
The schema asserts UUID/real dates/UTC forms. The server additionally validates
duration, future skew, the snapshot-local day, availability and overlap.

Success and failure reuse the frozen named daily-plan and error responses.
Exact retries must retain the entire original event, including ID and timestamp
spelling. Original replay can contain an older progress snapshot; after an
acknowledgment, load `get_daily_plan` for the latest dashboard state. Do not
replace a newer visible total with an older receipt. No implicit retry is added.
An interrupted response may follow a committed write: preserve the immutable
event for reconciliation, never assume failure means it was not saved.

`CompletedStudySession` encodes canonical UTC and no owner/derived fields.
`DailyPlanRepository.submit` requires the optional `DailyPlanStudySessionGateway`
capability bound to the same owned/captured Auth session as reads. Revoked leases
cannot dispatch, and late old-owner success/failure is discarded. Shared strict
response/date/error validation is retained for reads and writes. Missing writer
fails explicitly; there is no local success, caching or automatic replay loop.

No concrete SDK gateway, durable pending-session queue, timer/completion UI or
configured route is installed by this increment. These remain mandatory before
claiming saves work through the learner app, restart/offline recovery or sync.
The future owned gateway must bound transport/rate/body/deadline controls and use
only the learner session, never service credentials or an arbitrary RPC name.

## Verification

Five Python contract cases run with the retained contract-discovery gate. Eight
Dart unit cases cover fixture encoding/invalid events, exact submit, explicit
immutable retry, missing/revoked capability, late write success/failure, malformed
response/date and safe conflict. Existing16 read cases remain intact. Native role
tests verify anonymous/service denial, absent identity/profile, derived A/B
ownership, forbidden overrides/private access, UTC version, replay, own RLS and
latest authoritative read. Four actual versioned request/response pairs are
validated against the new request and frozen response/error definitions.

Local Dart format/pure-source analysis, standalone typed-submit fixture/stale
smoke, Python compilation, JSON/UTC-regex spot-check, shell syntax, whitespace
and17 QA regressions passed. No local PostgreSQL/jsonschema/full Flutter test:
these and the new-source builds require exact-head CI. Historical02e9ee0 green
CI is not execution evidence for this increment. Keep #11/#40 and all14 hosted
Personal Alpha gates open; no merge/deployment/schedule/security reduction.


## Caller-owned timer/completion UI — Draft PR #40

The Flutter /plan route now includes an opt-in timer only when the caller
injects a current DailyPlanStudySessionGateway capability through the existing
repository. Read-only gateways and the default null provider cannot start a
timer or claim completion. The recorder exposes only non-BLOCKED plan areas
and allows one active session at a time.

The client uses a monotonic stopwatch for elapsed display, creates one
cryptographically random UUIDv4 at completion, and sends the existing immutable
five-field UTC event. It requires 60 seconds to 25 hours and rejects a wall-clock
drift greater than ten seconds from the monotonic duration. The server remains
authoritative for profile-local day, availability, overlap, replay and credited
whole minutes. The UI refreshes get_daily_plan after a validated submit
response; it does not use an old replay response as the latest total.

Network/provider/rate/unknown outcomes retain the exact event in memory and
offer only an explicit manual retry with the same event ID and timestamps.
Definitive validation/ownership/conflict errors do not offer retry. No automatic
dispatch, local saved state, durable queue, process-restart recovery or
multi-device synchronization is introduced by this increment. Pending state is
lost if the route/process closes before confirmation; a durable study-session
journal and caller-owned Supabase gateway remain separate required work.


## Concrete captured Supabase SDK gateway — Draft PR #40

`SupabaseDailyPlanSessionGateway` is the concrete PostgREST adapter for the
existing `DailyPlanSessionGateway` / `DailyPlanStudySessionGateway` ports.
It accepts a caller-owned configured `SupabaseClient`, a captured owner
generation and a generation reader; it does not create Auth, choose a project,
or dispose the SDK client.

Construction validates the SDK's HTTPS `/rest/v1` origin, accepts only a
publishable key or legacy anon JWT, and captures only user ID, JWT session ID,
access token and expiry. It retains no refresh token. Before dispatch, after
headers/body, and after the RPC it rechecks the exact token/session/expiry and
caller generation. A refresh rotation, logout, account replacement, expiry or
generation change permanently invalidates that gateway; the caller creates a
new one only after its persistence/profile readiness barrier.

Only `get_daily_plan` and `submit_study_session` are callable. Request shapes
are checked against their fixed date/five-field contracts; owner IDs, arbitrary
RPC names and extra fields are rejected. Each request uses an explicit captured
Bearer header with SDK retries disabled, same-origin/path/header checks, no
redirects, a 15-second maximum deadline, a 16 KiB request bound and a 1 MiB
response bound. HTTP status/transport failures map to fixed typed errors; raw
server text is never surfaced. A supplied HTTP client remains caller-owned.

The new pinned-SDK TEST ONLY cases cover captured bearer/owner-free requests,
same-user refresh rotation, A-to-B replacement, generation revocation before
dispatch, late response rejection, service-role key rejection, status mapping,
redirect refusal and borrowed-client ownership. The JWTs/Auth HTTP are fixtures;
this is not hosted JWT/PostgREST, Windows Credential Manager or learner evidence.

**Composition remains a separate next step:** PR #37's
`PersistentSupabaseRuntime` still keeps its SDK client private. Its caller-owned
factory must create this gateway only after vault persistence and own-profile
readiness, bind the current generation, and publish it into the Daily Plan
provider. The default provider remains null; no fake Auth or save success is
enabled, and pending study events are still memory-only until a durable queue is
integrated.
