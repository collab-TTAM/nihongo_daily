"""Native authenticated two-session study-submit races on disposable PostgreSQL only."""
import json
import os
import subprocess
import time
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from contracts.validate import validate_payload  # noqa: E402

CMD = ["psql", os.environ["TEST_DATABASE_URL"], "-X", "-v", "ON_ERROR_STOP=1", "-At"]
PLAN_DATE = "2026-10-18"


def run(sql, *, timeout=45):
    result = subprocess.run(
        CMD, input=sql, text=True, capture_output=True, timeout=timeout
    )
    if result.returncode:
        raise AssertionError(result.stderr)
    return result.stdout


def wire(output):
    return [
        json.loads(line[5:])
        for line in output.splitlines()
        if line.startswith("WIRE:")
    ]


def auth(owner):
    return (
        "set local role authenticated;"
        f"select set_config('request.jwt.claim.sub','{owner}',true);\n"
    )


def request(event_id, start, end):
    return {
        "client_event_id": event_id,
        "plan_date": PLAN_DATE,
        "session_type": "VOCABULARY",
        "started_at": f"{PLAN_DATE}T{start}:00.000Z",
        "ended_at": f"{PLAN_DATE}T{end}:00.000Z",
    }


def command(payload):
    encoded = json.dumps(payload, separators=(",", ":")).replace("'", "''")
    return (
        "select 'WIRE:'||public.submit_study_session("
        f"'{encoded}'::jsonb)::text;\n"
    )


def create_owner(owner):
    run(
        f"insert into auth.users(id) values ('{owner}');"
        f"insert into public.profiles(id) values ('{owner}');"
    )
    output = run(
        "begin;\n"
        + auth(owner)
        + "select public.get_daily_plan("
        f"'{{\"date\":\"{PLAN_DATE}\"}}'::jsonb"
        ")->'blocks'->1->>'status';\ncommit;\n"
    )
    if "READY" not in output.splitlines():
        raise AssertionError(f"Vocabulary block was not READY: {output}")


def wait_for_lock(application_name, process):
    deadline = time.monotonic() + 12
    while time.monotonic() < deadline:
        waiting = run(
            "select exists(select 1 from pg_stat_activity "
            f"where application_name='{application_name}' "
            "and wait_event_type='Lock');",
            timeout=5,
        ).strip()
        if waiting == "t":
            return
        if process.poll() is not None:
            break
        time.sleep(0.02)
    raise AssertionError(
        f"Second authenticated client did not reach an observable PostgreSQL lock wait: {application_name}"
    )


def concurrent_submit(owner, first_event, second_event, *, finish_first="commit"):
    first_app = "nd_study_first_" + owner[-4:]
    second_app = "nd_study_second_" + owner[-4:]
    first = subprocess.Popen(
        CMD,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        env={**os.environ, "PGAPPNAME": first_app},
    )
    second = None
    try:
        first.stdin.write(
            "begin;\n"
            + auth(owner)
            + command(first_event)
            + "select 'FIRST_TRANSACTION_OPEN';\n"
        )
        first.stdin.flush()
        first_lines = []
        for line in first.stdout:
            first_lines.append(line)
            if line.strip() == "FIRST_TRANSACTION_OPEN":
                break
        else:
            raise AssertionError("First authenticated transaction did not stay open")
        first_responses = wire("".join(first_lines))
        if len(first_responses) != 1:
            raise AssertionError(f"Expected one first response, got {first_lines}")
        first_response = first_responses[0]
        validate_payload("get_daily_plan_response", first_response)

        second = subprocess.Popen(
            CMD,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            env={**os.environ, "PGAPPNAME": second_app},
        )
        second.stdin.write(
            "begin;\n"
            + auth(owner)
            + command(second_event)
            + "commit;\n"
        )
        second.stdin.close()

        # A fixed sleep is not accepted as race evidence: observe the second
        # independent connection waiting on the profile row lock before release.
        wait_for_lock(second_app, second)

        first.stdin.write(f"{finish_first};\n")
        first.stdin.close()
        first.wait(timeout=15)
        second.wait(timeout=15)
        first_tail = first.stdout.read()
        second_output = second.stdout.read()
        first_error = first.stderr.read()
        second_error = second.stderr.read()
        if first.returncode != 0:
            raise AssertionError(first_error or first_tail)
        if second.returncode != 0:
            raise AssertionError(second_error or second_output)
        second_responses = wire(second_output)
        if len(second_responses) != 1:
            raise AssertionError(f"Expected one second response, got {second_output}")
        return first_response, second_responses[0]
    finally:
        for process in (first, second):
            if process is not None and process.poll() is None:
                process.kill()
                process.wait()


def assert_state(owner, sessions, minutes):
    row = run(
        "select json_build_object("
        f"'sessions',(select count(*) from public.study_sessions where user_id='{owner}'),"
        f"'receipts',(select count(*) from private.study_session_receipts where user_id='{owner}'),"
        f"'minutes',(select coalesce(sum(actual_minutes),0) from public.study_sessions where user_id='{owner}'),"
        f"'plan_minutes',(select completed_minutes from public.daily_plans "
        f"where user_id='{owner}' and plan_date='{PLAN_DATE}')"
        ")::text;"
    ).strip()
    state = json.loads(row)
    expected = {
        "sessions": sessions,
        "receipts": sessions,
        "minutes": minutes,
        "plan_minutes": minutes,
    }
    if state != expected:
        raise AssertionError(f"Authoritative state mismatch: {state} != {expected}")


def owner_for(index):
    return f"e2800000-0000-4000-8000-{index:012d}"


def event_for(index, start, end):
    return request(
        f"e2910000-0000-4000-8000-{index:012d}", start, end
    )


# This is a TEST ONLY active item so the authenticated plan exposes vocabulary.
run(
    "insert into public.vocabulary("
    "id,jlpt_level,difficulty,content_version,is_active,expression,reading,"
    "meaning_vi,part_of_speech,usage_context_vi,source_ordinal) "
    "select 'e2900000-0000-4000-8000-000000000001','N5',0.1,1,true,"
    "'試験','しけん','bài kiểm tra','noun','TEST ONLY',"
    "coalesce(max(source_ordinal),-1)+1 "
    "from public.vocabulary where jlpt_level='N5';"
)

# Same owner/event/payload from two authenticated connections returns the
# original receipt and increments progress once.
owner = owner_for(1)
create_owner(owner)
same = event_for(1, "08:00", "08:05")
first, second = concurrent_submit(owner, same, same)
if first != second or second.get("completed_minutes") != 5:
    raise AssertionError(f"Identical retry changed its receipt: {first}, {second}")
assert_state(owner, 1, 5)

# Reusing an event ID with changed timestamps is a terminal conflict.
owner = owner_for(2)
create_owner(owner)
original = event_for(2, "08:10", "08:15")
changed = event_for(2, "08:10", "08:16")
first, second = concurrent_submit(owner, original, changed)
validate_payload("error", second)
if second.get("code") != "SYNC_CONFLICT":
    raise AssertionError(f"Changed event did not conflict: {second}")
assert_state(owner, 1, 5)

# Adjacent half-open intervals are accepted exactly once on the same owner.
owner = owner_for(3)
create_owner(owner)
first_event = event_for(3, "08:20", "08:25")
second_event = event_for(4, "08:25", "08:30")
first, second = concurrent_submit(owner, first_event, second_event)
if first.get("completed_minutes") != 5 or second.get("completed_minutes") != 10:
    raise AssertionError(f"Adjacent events lost authoritative progress: {first}, {second}")
assert_state(owner, 2, 10)

# Different event IDs cannot credit overlapping intervals.
owner = owner_for(4)
create_owner(owner)
first_event = event_for(5, "08:35", "08:40")
overlap = event_for(6, "08:39", "08:41")
first, second = concurrent_submit(owner, first_event, overlap)
validate_payload("error", second)
if second.get("code") != "SYNC_CONFLICT":
    raise AssertionError(f"Overlapping event did not conflict: {second}")
assert_state(owner, 1, 5)

# If the first transaction reports success but rolls back, the waiting second
# client can commit the same immutable event without leaving a duplicate.
owner = owner_for(5)
create_owner(owner)
same = event_for(7, "08:45", "08:50")
first, second = concurrent_submit(owner, same, same, finish_first="rollback")
if first != second or second.get("completed_minutes") != 5:
    raise AssertionError(f"Rollback retry did not commit one original receipt: {first}, {second}")
assert_state(owner, 1, 5)

print(
    "PASS: two authenticated PostgreSQL clients observed a real lock wait; "
    "identical replay, changed conflict, adjacent acceptance, overlap conflict "
    "and rollback retry preserve authoritative progress"
)
