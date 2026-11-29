-- TEST ONLY: owner-derived quiz receipts, replay and content validation.
begin;

create schema quiz_attempt_test;
create function quiz_attempt_test.assert_true(condition boolean, label text) returns void
language plpgsql as $$
begin
  if condition is distinct from true then
    raise exception 'FAIL: %', label;
  end if;
  raise notice 'PASS: %', label;
end
$$;
create function quiz_attempt_test.expect_error(statement text, expected_code text, label text) returns void
language plpgsql as $$
declare observed text;
begin
  begin
    execute statement;
  exception when others then
    get stacked diagnostics observed = returned_sqlstate;
  end;
  perform quiz_attempt_test.assert_true(
    observed = expected_code,
    label || ' expected ' || expected_code || ' got ' || coalesce(observed, 'SUCCESS')
  );
end
$$;
create table quiz_attempt_test.requests(label text primary key, request_json jsonb not null);
create table quiz_attempt_test.responses(label text primary key, response_json jsonb not null);
create table quiz_attempt_test.visible_counts(owner_label text primary key, visible_count integer not null);
revoke all on schema quiz_attempt_test from public, anon, authenticated, service_role;
grant usage on schema quiz_attempt_test to authenticated;
grant execute on function quiz_attempt_test.assert_true(boolean, text) to authenticated;
grant execute on function quiz_attempt_test.expect_error(text, text, text) to authenticated;
grant select on quiz_attempt_test.requests to authenticated;
grant insert, select on quiz_attempt_test.responses to authenticated;
grant insert on quiz_attempt_test.visible_counts to authenticated;

insert into auth.users values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000002'),
  ('a1000000-0000-4000-8000-000000000003');
insert into public.profiles(id) values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000002');
insert into public.vocabulary(
  id, jlpt_level, difficulty, content_version, is_active,
  expression, reading, meaning_vi, part_of_speech, usage_context_vi
) values
  ('a2000000-0000-4000-8000-000000000001','N5',0.1,1,true,'学生','がくせい','học sinh','noun','quiz fixture'),
  ('a2000000-0000-4000-8000-000000000002','N5',0.1,1,true,'先生','せんせい','giáo viên','noun','quiz fixture'),
  ('a2000000-0000-4000-8000-000000000003','N5',0.1,1,true,'友達','ともだち','bạn bè','noun','quiz fixture'),
  ('a2000000-0000-4000-8000-000000000004','N5',0.1,1,true,'学校','がっこう','trường học','noun','quiz fixture');

insert into quiz_attempt_test.requests(label, request_json)
values (
  'valid',
  jsonb_build_object(
    'format_version','nd-quiz-attempt-1',
    'event_id','a3000000-0000-4000-8000-000000000001',
    'level','N5',
    'completed_at','2026-11-29T05:00:00.000Z',
    'answers',jsonb_build_array(
      jsonb_build_object(
        'item_id','a2000000-0000-4000-8000-000000000001',
        'content_version',1,
        'choice_ids',jsonb_build_array('がくせい','せんせい','ともだち','がっこう'),
        'selected_option_id','がくせい'
      ),
      jsonb_build_object(
        'item_id','a2000000-0000-4000-8000-000000000002',
        'content_version',1,
        'choice_ids',jsonb_build_array('がくせい','せんせい','ともだち','がっこう'),
        'selected_option_id','がくせい'
      )
    )
  )
);
insert into quiz_attempt_test.requests
select 'changed-replay', jsonb_set(
  request_json, '{answers,0,selected_option_id}', '"せんせい"'::jsonb
) from quiz_attempt_test.requests where label='valid';

insert into quiz_attempt_test.requests
select 'extra-field', jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000002"'::jsonb)
  || '{"score":100}'::jsonb
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'nested-extra-field', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000011"'::jsonb),
  '{answers,0,extra}', '"not-accepted"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'wrong-version', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000003"'::jsonb),
  '{answers,0,content_version}', '2'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'fabricated-choice', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000004"'::jsonb),
  '{answers,0,choice_ids,3}', '"ぎょうざ"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'duplicate-choice', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000005"'::jsonb),
  '{answers,0,choice_ids,3}', '"がくせい"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'duplicate-item', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000006"'::jsonb),
  '{answers,1,item_id}', '"a2000000-0000-4000-8000-000000000001"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'future', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000007"'::jsonb),
  '{completed_at}', '"2099-01-01T00:00:00.000Z"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'empty', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000008"'::jsonb),
  '{answers}', '[]'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'wrong-format', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000009"'::jsonb),
  '{format_version}', '"nd-quiz-attempt-2"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'old-date', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000010"'::jsonb),
  '{completed_at}', '"1999-12-31T23:59:00.000Z"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'valid-tie', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000013"'::jsonb),
  '{completed_at}', '"2026-11-29T05:00:00.000Z"'::jsonb
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.requests
select 'valid-later', jsonb_set(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000014"'::jsonb),
  '{completed_at}', '"2026-11-29T05:01:00.000Z"'::jsonb
) from quiz_attempt_test.requests where label='valid';

set local role authenticated;
select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000001',true);
select quiz_attempt_test.assert_true(
  auth.uid() = 'a1000000-0000-4000-8000-000000000001'::uuid,
  'authenticated fixture resolves owner A before the first RPC'
);
insert into quiz_attempt_test.responses
select 'first', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
select 'replay', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
select label, public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label <> 'valid';

select quiz_attempt_test.assert_true(
  (select response_json->>'format_version' = 'nd-quiz-attempt-result-1'
   from quiz_attempt_test.responses where label='first'),
  'A first attempt returns a success receipt (code=' ||
    coalesce((select response_json->>'code' from quiz_attempt_test.responses where label='first'), 'none') ||
    ', message=' ||
    coalesce((select response_json->>'message_vi' from quiz_attempt_test.responses where label='first'), 'none') || ')'
);
select quiz_attempt_test.assert_true(
  (select count(client_event_id)=3 from public.vocabulary_quiz_attempt_events),
  'A sees only three own immutable events (visible=' ||
    (select count(client_event_id)::text from public.vocabulary_quiz_attempt_events) || ')'
);
insert into quiz_attempt_test.visible_counts
select 'A', count(client_event_id) from public.vocabulary_quiz_attempt_events;

insert into quiz_attempt_test.responses
values ('history-a-page-1',
  public.get_vocabulary_quiz_attempt_history('N5', null, null, 2));
insert into quiz_attempt_test.responses
select 'history-a-page-2',
  public.get_vocabulary_quiz_attempt_history(
    'N5',
    (response_json->'next_cursor'->>'completed_at')::timestamptz,
    (response_json->'next_cursor'->>'event_id')::uuid,
    2
  )
from quiz_attempt_test.responses where label='history-a-page-1';
insert into quiz_attempt_test.responses
values
  ('history-a-empty-n4', public.get_vocabulary_quiz_attempt_history('N4', null, null, 10)),
  ('history-invalid-level', public.get_vocabulary_quiz_attempt_history('N3', null, null, 10)),
  ('history-limit-zero', public.get_vocabulary_quiz_attempt_history('N5', null, null, 0)),
  ('history-limit-too-large', public.get_vocabulary_quiz_attempt_history('N5', null, null, 101)),
  ('history-limit-null', public.get_vocabulary_quiz_attempt_history('N5', null, null, null)),
  ('history-cursor-half', public.get_vocabulary_quiz_attempt_history(
    'N5', '2026-11-29T05:00:00Z'::timestamptz, null, 10)),
  ('history-cursor-infinite', public.get_vocabulary_quiz_attempt_history(
    'N5', '-infinity'::timestamptz, 'a3000000-0000-4000-8000-000000000001', 10)),
  ('history-cursor-unknown', public.get_vocabulary_quiz_attempt_history(
    'N5', '2026-11-29T05:00:00Z'::timestamptz, 'a3000000-0000-4000-8000-000000000099', 10));

select quiz_attempt_test.expect_error(
  'select request_json from public.vocabulary_quiz_attempt_events',
  '42501',
  'authenticated cannot read raw answer request'
);
select quiz_attempt_test.expect_error(
  'select answer_results_json from public.vocabulary_quiz_attempt_events',
  '42501',
  'authenticated cannot read raw answer results'
);

select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000002',true);
insert into quiz_attempt_test.responses
select 'owner-b', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
select quiz_attempt_test.assert_true(
  (select count(client_event_id)=1 from public.vocabulary_quiz_attempt_events),
  'B sees only B event even with the same event UUID'
);
insert into quiz_attempt_test.visible_counts
select 'B', count(client_event_id) from public.vocabulary_quiz_attempt_events;
insert into quiz_attempt_test.responses
values
  ('history-b-page-1', public.get_vocabulary_quiz_attempt_history('N5', null, null, 10)),
  ('history-b-empty-n4', public.get_vocabulary_quiz_attempt_history('N4', null, null, 10)),
  ('history-b-foreign-cursor', public.get_vocabulary_quiz_attempt_history(
    'N5',
    (select (response_json->'next_cursor'->>'completed_at')::timestamptz
     from quiz_attempt_test.responses where label='history-a-page-1'),
    (select (response_json->'next_cursor'->>'event_id')::uuid
     from quiz_attempt_test.responses where label='history-a-page-1'),
    10));

select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000003',true);
insert into quiz_attempt_test.responses
select 'missing-profile', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
values ('history-missing-profile',
  public.get_vocabulary_quiz_attempt_history('N5', null, null, 10));
select set_config('request.jwt.claim.sub','',true);
insert into quiz_attempt_test.responses
select 'missing-auth', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
values ('history-missing-auth',
  public.get_vocabulary_quiz_attempt_history('N5', null, null, 10));
reset role;

select quiz_attempt_test.assert_true(
  (select response_json = (select response_json from quiz_attempt_test.responses where label='replay')
   from quiz_attempt_test.responses where label='first'),
  'identical replay returns the original response'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'correct_count'='1'
      and response_json->>'answer_count'='2'
      and response_json->>'format_version'='nd-quiz-attempt-result-1'
   from quiz_attempt_test.responses where label='first'),
  'server derives one correct answer out of two'
);
select quiz_attempt_test.assert_true(
  (select answer_results_json->0->>'is_correct'='true'
      and answer_results_json->1->>'is_correct'='false'
   from public.vocabulary_quiz_attempt_events
   where user_id='a1000000-0000-4000-8000-000000000001'
     and client_event_id='a3000000-0000-4000-8000-000000000001'),
  'per-answer correctness is derived from current published readings'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'code'='SYNC_CONFLICT'
   from quiz_attempt_test.responses where label='changed-replay'),
  'changed payload under the same owner event ID conflicts'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'code'='VALIDATION_FAILURE'
   from quiz_attempt_test.responses where label='extra-field'),
  'unknown top-level field rejected'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'code'='NOT_FOUND'
   from quiz_attempt_test.responses where label='wrong-version'),
  'stale content version rejected'
);
select quiz_attempt_test.assert_true(
  (select bool_and(response_json->>'code'='VALIDATION_FAILURE')
   from quiz_attempt_test.responses
   where label in ('fabricated-choice','duplicate-choice','duplicate-item','future','empty','wrong-format','old-date','nested-extra-field')),
  'invalid choices, duplicate items, empty/oversized shape and bad time rejected'
);
select quiz_attempt_test.assert_true(
  (select bool_and(response_json->>'code'='UNAUTHORIZED')
   from quiz_attempt_test.responses where label in ('missing-profile','missing-auth')),
  'missing Auth identity or owned profile rejected'
);
select quiz_attempt_test.assert_true(
  (select visible_count=3 from quiz_attempt_test.visible_counts where owner_label='A')
  and (select visible_count=1 from quiz_attempt_test.visible_counts where owner_label='B'),
  'RLS isolates each owner even when event IDs match'
);
select quiz_attempt_test.assert_true(
  (select count(*)=4 from public.vocabulary_quiz_attempt_events),
  'one event per owner/event ID with no duplicate retry rows'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'format_version'='nd-quiz-attempt-history-1'
      and jsonb_array_length(response_json->'items')=2
      and response_json->>'has_more'='true'
      and response_json->'items'->0->>'event_id'='a3000000-0000-4000-8000-000000000014'
      and response_json->'items'->1->>'event_id'='a3000000-0000-4000-8000-000000000013'
      and response_json->'next_cursor'->>'event_id'='a3000000-0000-4000-8000-000000000013'
   from quiz_attempt_test.responses where label='history-a-page-1'),
  'A history pages in stable descending timestamp/event order'
);
select quiz_attempt_test.assert_true(
  (select jsonb_array_length(response_json->'items')=1
      and response_json->>'has_more'='false'
      and response_json->'items'->0->>'event_id'='a3000000-0000-4000-8000-000000000001'
      and response_json->'next_cursor'='null'::jsonb
   from quiz_attempt_test.responses where label='history-a-page-2'),
  'A history cursor returns the remaining event exactly once'
);
select quiz_attempt_test.assert_true(
  (select jsonb_array_length(response_json->'items')=0
      and response_json->>'has_more'='false'
      and response_json->'next_cursor'='null'::jsonb
   from quiz_attempt_test.responses where label='history-a-empty-n4'),
  'empty level history is an explicit empty page'
);
select quiz_attempt_test.assert_true(
  (select jsonb_array_length(response_json->'items')=1
      and response_json->'items'->0->>'event_id'='a3000000-0000-4000-8000-000000000001'
      and response_json->>'has_more'='false'
   from quiz_attempt_test.responses where label='history-b-page-1'),
  'B history contains only B receipt despite matching A event UUID'
);
select quiz_attempt_test.assert_true(
  (select jsonb_array_length(response_json->'items')=0
      and response_json->>'has_more'='false'
   from quiz_attempt_test.responses where label='history-b-empty-n4'),
  'B empty level history does not expose A records'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'code'='VALIDATION_FAILURE'
   from quiz_attempt_test.responses where label='history-b-foreign-cursor'),
  'history rejects a cursor belonging to another owner'
);
select quiz_attempt_test.assert_true(
  (select bool_and(response_json->>'code'='VALIDATION_FAILURE')
   from quiz_attempt_test.responses
   where label in ('history-invalid-level','history-limit-zero','history-limit-too-large',
     'history-limit-null','history-cursor-half','history-cursor-infinite','history-cursor-unknown')),
  'history rejects invalid level, limits and malformed/unknown cursors'
);
select quiz_attempt_test.assert_true(
  (select bool_and(response_json->>'code'='UNAUTHORIZED')
   from quiz_attempt_test.responses
   where label in ('history-missing-profile','history-missing-auth')),
  'history requires an authenticated identity and owned profile'
);
select quiz_attempt_test.assert_true(
  (select not (response_json->'items'->0 ? 'user_id')
      and not (response_json->'items'->0 ? 'request_json')
      and not (response_json->'items'->0 ? 'response_json')
      and response_json->'items'->0 ? 'answer_results'
   from quiz_attempt_test.responses where label='history-a-page-1'),
  'history exposes only validated answer results and no owner/raw request fields'
);
select quiz_attempt_test.assert_true(
  not has_table_privilege('authenticated','public.vocabulary_quiz_attempt_events','INSERT')
  and not has_table_privilege('service_role','public.vocabulary_quiz_attempt_events','INSERT')
  and not has_column_privilege('authenticated','public.vocabulary_quiz_attempt_events','answer_results_json','SELECT')
  and not has_function_privilege('anon','public.submit_vocabulary_quiz_attempt(jsonb)','EXECUTE')
  and has_function_privilege('authenticated','public.get_vocabulary_quiz_attempt_history(text,timestamptz,uuid,integer)','EXECUTE')
  and not has_function_privilege('anon','public.get_vocabulary_quiz_attempt_history(text,timestamptz,uuid,integer)','EXECUTE')
  and not has_function_privilege('service_role','public.get_vocabulary_quiz_attempt_history(text,timestamptz,uuid,integer)','EXECUTE'),
  'clients cannot write/read raw ledger and only authenticated can execute owner history'
);
select quiz_attempt_test.assert_true(
  (select count(*)=0 from public.user_learning_items)
  and (select count(*)=0 from public.quiz_attempts),
  'quiz receipts never mutate SRS or legacy quiz counters'
);

update public.vocabulary set is_active=false
where id='a2000000-0000-4000-8000-000000000001';
set local role authenticated;
select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000001',true);
insert into quiz_attempt_test.responses
select 'retired-replay', public.submit_vocabulary_quiz_attempt(request_json)
from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
select 'retired-new-event', public.submit_vocabulary_quiz_attempt(
  jsonb_set(request_json, '{event_id}', '"a3000000-0000-4000-8000-000000000012"'::jsonb)
) from quiz_attempt_test.requests where label='valid';
insert into quiz_attempt_test.responses
values ('history-after-retirement',
  public.get_vocabulary_quiz_attempt_history('N5', null, null, 10));
reset role;
select quiz_attempt_test.assert_true(
  (select response_json = (select response_json from quiz_attempt_test.responses where label='first')
   from quiz_attempt_test.responses where label='retired-replay'),
  'historical replay returns its original receipt after content retirement'
);
select quiz_attempt_test.assert_true(
  (select response_json->>'code'='NOT_FOUND'
   from quiz_attempt_test.responses where label='retired-new-event'),
  'new attempts cannot target retired content'
);
select quiz_attempt_test.assert_true(
  (select jsonb_array_length(response_json->'items')=3
      and response_json->>'has_more'='false'
      and exists (
        select 1
        from jsonb_array_elements(response_json->'items') as items(value)
        where value->>'event_id'='a3000000-0000-4000-8000-000000000001'
          and value->'answer_results'->0->>'is_correct'='true'
      )
   from quiz_attempt_test.responses where label='history-after-retirement'),
  'history retains the original validated answer after content retirement'
);

rollback;
