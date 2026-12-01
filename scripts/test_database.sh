#!/usr/bin/env bash
set -euo pipefail
# Requires an empty, disposable PostgreSQL database owned by the migration role.
: "${TEST_DATABASE_URL:?Set TEST_DATABASE_URL to an empty disposable PostgreSQL database}"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/bootstrap.sql"
for migration in "$repo_root"/supabase/migrations/*.sql; do
  psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$migration"
done
psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/baseline.sql"
python3 "$repo_root/scripts/test_review_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_receipts.sql"
python3 "$repo_root/scripts/test_ai_claim_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_rate_limits.sql"
python3 "$repo_root/scripts/test_ai_quota_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_text_context.sql"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_conversation_reservations.sql"
python3 "$repo_root/scripts/test_ai_conversation_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_conversation_completion.sql"
python3 "$repo_root/scripts/test_ai_completion_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/ai_conversation_reconciliation.sql"
python3 "$repo_root/scripts/test_ai_reconciliation_concurrency.py"

psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/review_rpc.sql"
python3 "$repo_root/scripts/verify_review_parity.py"
python3 "$repo_root/scripts/test_submit_review_concurrency.py"
python3 "$repo_root/scripts/export_review_queue.py" "$repo_root/build/review-queue-sql.json"

python3 "$repo_root/scripts/test_daily_plan.py"
python3 "$repo_root/scripts/test_study_sessions.py"
python3 "$repo_root/scripts/test_study_submit.py"
python3 "$repo_root/scripts/test_study_submit_concurrency.py"

python3 "$repo_root/scripts/test_study_day.py"

# Private quiz ledger foundation; no hosted/public RPC claim.
psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/quiz_report_ledger.sql"
psql "$TEST_DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$repo_root/supabase/tests/quiz_source_order.sql"
python3 "$repo_root/scripts/test_quiz_ledger_concurrency.py"
