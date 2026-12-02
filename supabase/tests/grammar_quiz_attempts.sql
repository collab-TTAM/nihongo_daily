-- TEST ONLY: owner-derived grammar quiz receipts, replay and content validation.
begin;
create schema grammar_quiz_test;
create function grammar_quiz_test.assert_true(condition boolean,label text) returns void language plpgsql as $$
begin if condition is distinct from true then raise exception 'FAIL: %',label; end if; raise notice 'PASS: %',label; end $$;
create function grammar_quiz_test.expect_error(statement text,expected_code text,label text) returns void language plpgsql as $$
declare observed text;
begin begin execute statement; exception when others then get stacked diagnostics observed=returned_sqlstate; end;
perform grammar_quiz_test.assert_true(observed=expected_code,label||' expected '||expected_code||' got '||coalesce(observed,'SUCCESS')); end $$;
create table grammar_quiz_test.requests(label text primary key,request_json jsonb not null);
create table grammar_quiz_test.responses(label text primary key,response_json jsonb not null);
revoke all on schema grammar_quiz_test from public,anon,authenticated,service_role;
grant usage on schema grammar_quiz_test to authenticated;
grant execute on function grammar_quiz_test.assert_true(boolean,text) to authenticated;
grant execute on function grammar_quiz_test.expect_error(text,text,text) to authenticated;
grant select on grammar_quiz_test.requests to authenticated;
grant insert,select on grammar_quiz_test.responses to authenticated;
insert into auth.users values
('a1000000-0000-4000-8000-000000000001'),('a1000000-0000-4000-8000-000000000002'),('a1000000-0000-4000-8000-000000000003');
insert into public.profiles(id) values('a1000000-0000-4000-8000-000000000001'),('a1000000-0000-4000-8000-000000000002');
insert into public.grammar(id,jlpt_level,difficulty,content_version,is_active,title,pattern,meaning_vi,explanation_vi) values
('a2000000-0000-4000-8000-000000000001','N5',0.1,1,true,'N1 は N2 です','N1 は N2 です','N1 là N2','fixture'),
('a2000000-0000-4000-8000-000000000002','N5',0.1,1,true,'N1 は N2 ではありません','N1 は N2 ではありません','N1 không phải N2','fixture'),
('a2000000-0000-4000-8000-000000000003','N5',0.1,1,true,'N1 は N2 ですか','N1 は N2 ですか','N1 có phải N2 không','fixture'),
('a2000000-0000-4000-8000-000000000004','N5',0.1,1,true,'N1 の N2','N1 の N2','N2 của N1','fixture'),
('a2000000-0000-4000-8000-000000000005','N5',0.1,1,false,'N を Vます','N を Vます','làm hành động với N','inactive');
insert into public.user_learning_items(id,user_id,item_type,item_id) values
('a4000000-0000-4000-8000-000000000001','a1000000-0000-4000-8000-000000000001','GRAMMAR','a2000000-0000-4000-8000-000000000001');
insert into grammar_quiz_test.requests(label,request_json) values('valid',jsonb_build_object(
'format_version','nd-grammar-quiz-attempt-1','event_id','a3000000-0000-4000-8000-000000000001','level','N5','completed_at','2026-12-01T05:00:00.000Z',
'answers',jsonb_build_array(
jsonb_build_object('item_id','a2000000-0000-4000-8000-000000000001','content_version',1,'choice_ids',jsonb_build_array('a2000000-0000-4000-8000-000000000001','a2000000-0000-4000-8000-000000000002','a2000000-0000-4000-8000-000000000003','a2000000-0000-4000-8000-000000000004'),'choice_versions',jsonb_build_array(1,1,1,1),'selected_option_id','a2000000-0000-4000-8000-000000000001'),
jsonb_build_object('item_id','a2000000-0000-4000-8000-000000000002','content_version',1,'choice_ids',jsonb_build_array('a2000000-0000-4000-8000-000000000001','a2000000-0000-4000-8000-000000000002','a2000000-0000-4000-8000-000000000003','a2000000-0000-4000-8000-000000000004'),'choice_versions',jsonb_build_array(1,1,1,1),'selected_option_id','a2000000-0000-4000-8000-000000000001'))));
insert into grammar_quiz_test.requests select 'changed-replay',jsonb_set(request_json,'{answers,0,selected_option_id}','"a2000000-0000-4000-8000-000000000002"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'extra-field',jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000002"'::jsonb)||'{"score":100}'::jsonb from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'nested-extra-field',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000003"'::jsonb),'{answers,0,extra}','"no"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'wrong-version',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000004"'::jsonb),'{answers,0,content_version}','2'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'wrong-choice-version',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000005"'::jsonb),'{answers,0,choice_versions,3}','2'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'fabricated-choice',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000006"'::jsonb),'{answers,0,choice_ids,3}','"a2000000-0000-4000-8000-000000000099"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'inactive-choice',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000007"'::jsonb),'{answers,0,choice_ids,3}','"a2000000-0000-4000-8000-000000000005"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'duplicate-choice',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000008"'::jsonb),'{answers,0,choice_ids,3}','"a2000000-0000-4000-8000-000000000001"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'duplicate-item',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000009"'::jsonb),'{answers,1,item_id}','"a2000000-0000-4000-8000-000000000001"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'future',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000010"'::jsonb),'{completed_at}','"2099-01-01T00:00:00.000Z"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'old-date',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000011"'::jsonb),'{completed_at}','"1999-12-31T23:59:00.000Z"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'empty',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000012"'::jsonb),'{answers}','[]'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'wrong-format',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000013"'::jsonb),'{format_version}','"nd-grammar-quiz-attempt-2"'::jsonb) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.requests select 'wrong-level',jsonb_set(jsonb_set(request_json,'{event_id}','"a3000000-0000-4000-8000-000000000014"'::jsonb),'{level}','"N3"'::jsonb) from grammar_quiz_test.requests where label='valid';

set local role authenticated;
select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000001',true);
select grammar_quiz_test.assert_true(auth.uid()='a1000000-0000-4000-8000-000000000001'::uuid,'authenticated fixture resolves owner A before first RPC');
insert into grammar_quiz_test.responses select 'first',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.responses select 'replay',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='valid';
insert into grammar_quiz_test.responses select label,public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label not in ('valid','changed-replay');
insert into grammar_quiz_test.responses select 'changed-replay',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='changed-replay';
select grammar_quiz_test.assert_true((select response_json->>'format_version'='nd-grammar-quiz-attempt-result-1' from grammar_quiz_test.responses where label='first'),'A first grammar attempt returns a server receipt');
select grammar_quiz_test.assert_true((select count(client_event_id)=1 from public.grammar_quiz_attempt_events),'A sees one own immutable grammar event after replay and invalid inputs');
select grammar_quiz_test.expect_error('select request_json from public.grammar_quiz_attempt_events','42501','authenticated cannot read raw grammar attempt requests');
select grammar_quiz_test.expect_error('select answer_results_json from public.grammar_quiz_attempt_events','42501','authenticated cannot read raw grammar answer results');
select grammar_quiz_test.expect_error('insert into public.grammar_quiz_attempt_events(user_id,client_event_id) values (''a1000000-0000-4000-8000-000000000001'',''a3000000-0000-4000-8000-000000000099'')','42501','authenticated cannot insert grammar events directly');
select grammar_quiz_test.expect_error('update public.grammar_quiz_attempt_events set correct_count=0','42501','authenticated cannot update grammar events directly');
select grammar_quiz_test.expect_error('delete from public.grammar_quiz_attempt_events','42501','authenticated cannot delete grammar events directly');
select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000002',true);
insert into grammar_quiz_test.responses select 'owner-b',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='valid';
select grammar_quiz_test.assert_true((select count(client_event_id)=1 from public.grammar_quiz_attempt_events),'B sees only B event even when reusing A event UUID');
select set_config('request.jwt.claim.sub','a1000000-0000-4000-8000-000000000003',true);
insert into grammar_quiz_test.responses select 'missing-profile',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='valid';
select set_config('request.jwt.claim.sub','',true);
insert into grammar_quiz_test.responses select 'missing-auth',public.submit_grammar_quiz_attempt(request_json) from grammar_quiz_test.requests where label='valid';
reset role;

select grammar_quiz_test.assert_true((select response_json=(select response_json from grammar_quiz_test.responses where label='replay') from grammar_quiz_test.responses where label='first'),'A exact replay returns the original receipt');
select grammar_quiz_test.assert_true((select response_json->>'correct_count'='1' and response_json->>'answer_count'='2' from grammar_quiz_test.responses where label='first'),'server derives one correct grammar answer out of two');
select grammar_quiz_test.assert_true((select response_json->>'code'='SYNC_CONFLICT' from grammar_quiz_test.responses where label='changed-replay'),'A changed payload under the same event ID conflicts');
select grammar_quiz_test.assert_true((select response_json->>'code'='VALIDATION_FAILURE' from grammar_quiz_test.responses where label='extra-field'),'unknown top-level field rejected');
select grammar_quiz_test.assert_true((select response_json->>'code'='VALIDATION_FAILURE' from grammar_quiz_test.responses where label='nested-extra-field'),'unknown answer field rejected');
select grammar_quiz_test.assert_true(
  (select count(*) = 11
      and bool_and(response_json->>'code' = 'VALIDATION_FAILURE')
   from grammar_quiz_test.responses
   where label in ('wrong-version','wrong-choice-version','fabricated-choice','inactive-choice','duplicate-choice','duplicate-item','future','old-date','empty','wrong-format','wrong-level')),
  'all eleven invalid content, shape, date, level and duplicate inputs are rejected'
);
select grammar_quiz_test.assert_true((select response_json->>'code'='UNAUTHORIZED' from grammar_quiz_test.responses where label='missing-profile'),'missing profile cannot submit grammar attempts');
select grammar_quiz_test.assert_true((select response_json->>'code'='UNAUTHORIZED' from grammar_quiz_test.responses where label='missing-auth'),'missing Auth cannot submit grammar attempts');
select grammar_quiz_test.assert_true((select count(*)=2 from public.grammar_quiz_attempt_events),'A and B have two isolated event receipts');
select grammar_quiz_test.assert_true((select review_count=0 and correct_count=0 and incorrect_count=0 from public.user_learning_items where id='a4000000-0000-4000-8000-000000000001'),'grammar quiz receipts do not mutate SRS counters');
rollback;
