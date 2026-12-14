"""Native PostgreSQL concurrency checks for vocabulary quiz attempt receipts.

Run only against the empty disposable database prepared by test_database.sh.
This verifies owner-scoped idempotency; it is not hosted Supabase/JWT evidence.
"""
import datetime as dt
import json
import os
import subprocess
import time
import uuid

COMMAND = ["psql", os.environ["TEST_DATABASE_URL"], "-X", "-v", "ON_ERROR_STOP=1", "-At"]
OWNER = "b1000000-0000-4000-8000-000000000001"
CONTENT_IDS = [
    "b2000000-0000-4000-8000-000000000001",
    "b2000000-0000-4000-8000-000000000002",
    "b2000000-0000-4000-8000-000000000003",
    "b2000000-0000-4000-8000-000000000004",
]
READINGS = ["しけん", "せんせい", "ともだち", "がっこう"]


def run(sql: str) -> str:
    result = subprocess.run(
        COMMAND,
        input=sql,
        text=True,
        capture_output=True,
        check=True,
        timeout=20,
    )
    return result.stdout.strip()


def response_lines(output: str) -> list[dict]:
    return [json.loads(line) for line in output.splitlines() if line.startswith("{")]


def request_for(event_id: str, selected: str) -> dict:
    completed = (dt.datetime.now(dt.timezone.utc) - dt.timedelta(seconds=1)).isoformat(
        timespec="microseconds"
    ).replace("+00:00", "Z")
    return {
        "format_version": "nd-quiz-attempt-1",
        "event_id": event_id,
        "level": "N5",
        "completed_at": completed,
        "answers": [
            {
                "item_id": CONTENT_IDS[0],
                "content_version": 1,
                "choice_ids": READINGS,
                "selected_option_id": selected,
            }
        ],
    }


def run_race(label: str, first_request: dict, second_request: dict, expected_code: str | None) -> None:
    owner_sql = (
        "set local role authenticated;"
        f"select set_config('request.jwt.claim.sub','{OWNER}',true);"
    )
    first_json = json.dumps(first_request, ensure_ascii=False).replace("'", "''")
    second_json = json.dumps(second_request, ensure_ascii=False).replace("'", "''")
    first = subprocess.Popen(
        COMMAND,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    second = None
    try:
        first.stdin.write(
            "begin;" + owner_sql
            + "select public.submit_vocabulary_quiz_attempt('"
            + first_json
            + "'::jsonb);"
            + "select 'QUIZ_LOCK_HELD';\n"
        )
        first.stdin.flush()
        observed = []
        for line in first.stdout:
            observed.append(line)
            if line.strip() == "QUIZ_LOCK_HELD":
                break
        else:
            raise AssertionError("First quiz attempt never reached the advisory lock")

        first_result = response_lines("".join(observed))
        assert len(first_result) == 1 and "code" not in first_result[0], first_result
        assert first.poll() is None, "First transaction ended before the race"

        application = f"nd_quiz_race_{label}"
        second = subprocess.Popen(
            COMMAND,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            env={**os.environ, "PGAPPNAME": application},
        )
        second.stdin.write(
            "begin;" + owner_sql
            + "select public.submit_vocabulary_quiz_attempt('"
            + second_json
            + "'::jsonb);"
            + "commit;\n"
        )
        second.stdin.close()

        deadline = time.monotonic() + 15
        while True:
            waiting = run(
                "select exists(select 1 from pg_stat_activity "
                f"where application_name='{application}' "
                "and wait_event_type='Lock' and wait_event='advisory');"
            ) == "t"
            if waiting:
                break
            assert second.poll() is None, "Second attempt ended without observed lock contention"
            assert time.monotonic() < deadline, "Second attempt never waited on the owner lock"
            time.sleep(0.02)

        first.stdin.write("commit;\n")
        first.stdin.close()
        first.wait(timeout=20)
        assert first.returncode == 0, first.stderr.read()
        second.wait(timeout=20)
        assert second.returncode == 0, second.stderr.read()

        second_result = response_lines(second.stdout.read())
        assert len(second_result) == 1, second_result
        if expected_code is None:
            assert second_result[0] == first_result[0], (first_result, second_result)
        else:
            assert second_result[0].get("code") == expected_code, second_result

        event_id = first_request["event_id"].replace("'", "''")
        count = run(
            "select count(*) from public.vocabulary_quiz_attempt_events "
            f"where user_id='{OWNER}' and client_event_id='{event_id}';"
        )
        assert count == "1", f"Expected one owner/event receipt, got {count}"
        print(f"PASS: quiz attempt {label} race is owner-scoped and idempotent")
    finally:
        if first.poll() is None:
            first.kill()
            first.wait()
        if second is not None and second.poll() is None:
            second.kill()
            second.wait()


setup = f"""
insert into auth.users values ('{OWNER}');
insert into public.profiles(id) values ('{OWNER}');
insert into public.vocabulary(
  id,jlpt_level,difficulty,content_version,is_active,
  expression,reading,meaning_vi,part_of_speech,usage_context_vi
) values
{', '.join(
    f"('{content}','N5',0.1,1,true,'試験','{reading}','quiz race','noun','TEST ONLY')"
    for content, reading in zip(CONTENT_IDS, READINGS)
)};
"""
run(setup)

same_event = str(uuid.uuid4())
same_request = request_for(same_event, READINGS[0])
run_race("same", same_request, same_request, None)

changed_event = str(uuid.uuid4())
first_request = request_for(changed_event, READINGS[0])
changed_request = request_for(changed_event, READINGS[1])
run_race("changed", first_request, changed_request, "SYNC_CONFLICT")

print("Local PostgreSQL quiz-attempt race checks passed. LOCAL ONLY.")
