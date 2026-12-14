"""Native PostgreSQL concurrency checks for grammar quiz attempt receipts.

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
OWNER = "c1000000-0000-4000-8000-000000000001"
CONTENT_IDS = [
    "c2000000-0000-4000-8000-000000000001",
    "c2000000-0000-4000-8000-000000000002",
    "c2000000-0000-4000-8000-000000000003",
    "c2000000-0000-4000-8000-000000000004",
]
PATTERNS = ["N1 は N2 です", "N1 は N2 ではありません", "N1 は N2 ですか", "N1 の N2"]
MEANINGS = ["N1 là N2", "N1 không phải N2", "N1 có phải N2 không", "N2 của N1"]


def run(sql: str) -> str:
    result = subprocess.run(COMMAND, input=sql, text=True, capture_output=True, check=True, timeout=20)
    return result.stdout.strip()


def response_lines(output: str) -> list[dict]:
    return [json.loads(line) for line in output.splitlines() if line.startswith("{")]


def request_for(event_id: str, selected: str) -> dict:
    completed = (dt.datetime.now(dt.timezone.utc) - dt.timedelta(seconds=1)).isoformat(timespec="microseconds").replace("+00:00", "Z")
    return {
        "format_version": "nd-grammar-quiz-attempt-1",
        "event_id": event_id,
        "level": "N5",
        "completed_at": completed,
        "answers": [{
            "item_id": CONTENT_IDS[0],
            "content_version": 1,
            "choice_ids": CONTENT_IDS,
            "choice_versions": [1, 1, 1, 1],
            "selected_option_id": selected,
        }],
    }


def run_race(label: str, first_request: dict, second_request: dict, expected_code: str | None) -> None:
    owner_sql = "set local role authenticated;" + f"select set_config('request.jwt.claim.sub','{OWNER}',true);"
    first_json = json.dumps(first_request, ensure_ascii=False).replace("'", "''")
    second_json = json.dumps(second_request, ensure_ascii=False).replace("'", "''")
    first = subprocess.Popen(COMMAND, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    second = None
    try:
        first.stdin.write("begin;" + owner_sql + "select public.submit_grammar_quiz_attempt('" + first_json + "'::jsonb);" + "select 'GRAMMAR_QUIZ_LOCK_HELD';\n")
        first.stdin.flush()
        observed = []
        for line in first.stdout:
            observed.append(line)
            if line.strip() == "GRAMMAR_QUIZ_LOCK_HELD":
                break
        else:
            raise AssertionError("First grammar attempt never reached the advisory lock")
        first_result = response_lines("".join(observed))
        assert len(first_result) == 1 and "code" not in first_result[0], first_result
        assert first.poll() is None, "First grammar transaction ended before the race"

        application = f"nd_grammar_quiz_race_{label}"
        second = subprocess.Popen(COMMAND, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env={**os.environ, "PGAPPNAME": application})
        second.stdin.write("begin;" + owner_sql + "select public.submit_grammar_quiz_attempt('" + second_json + "'::jsonb);" + "commit;\n")
        second.stdin.close()

        deadline = time.monotonic() + 15
        while True:
            waiting = run("select exists(select 1 from pg_stat_activity " + f"where application_name='{application}' " + "and wait_event_type='Lock' and wait_event='advisory');") == "t"
            if waiting:
                break
            assert second.poll() is None, "Second grammar attempt ended without observed lock contention"
            assert time.monotonic() < deadline, "Second grammar attempt never waited on the owner lock"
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
        count = run("select count(client_event_id) from public.grammar_quiz_attempt_events " + f"where user_id='{OWNER}' and client_event_id='{event_id}';")
        assert count == "1", f"Expected one grammar owner/event receipt, got {count}"
        print(f"PASS: grammar quiz attempt {label} race is owner-scoped and idempotent")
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
insert into public.grammar(id,jlpt_level,difficulty,content_version,is_active,title,pattern,meaning_vi,explanation_vi)
values
{', '.join(
    f"('{content}','N5',0.1,1,true,'Fixture {index + 1}','{pattern}','{meaning}','TEST ONLY')"
    for index, (content, pattern, meaning) in enumerate(zip(CONTENT_IDS, PATTERNS, MEANINGS))
)};
"""
run(setup)
same_event = str(uuid.uuid4())
same_request = request_for(same_event, CONTENT_IDS[0])
run_race("same", same_request, same_request, None)
changed_event = str(uuid.uuid4())
first_request = request_for(changed_event, CONTENT_IDS[0])
changed_request = json.loads(json.dumps(first_request))
changed_request["answers"][0]["selected_option_id"] = CONTENT_IDS[1]
run_race("changed", first_request, changed_request, "SYNC_CONFLICT")
print("Local PostgreSQL grammar-quiz-attempt race checks passed. LOCAL ONLY.")
