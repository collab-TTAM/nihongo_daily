-- Real PostgreSQL role switching. Fixture Auth only; no hosted Supabase claim.
begin;
create schema test_support;
create function test_support.assert_true(condition boolean, label text) returns void
language plpgsql as $$ begin
  if condition is distinct from true then raise exception 'FAIL: %', label; end if;
  raise notice 'PASS: %', label;
end $$;
create function test_support.expect_error(statement text, expected_code text, label text) returns void
language plpgsql as $$
declare observed text;
begin
  begin execute statement;
  exception when others then get stacked diagnostics observed = returned_sqlstate; end;
  perform test_support.assert_true(observed = expected_code, label || ' expected ' || expected_code || ' got ' || coalesce(observed,'SUCCESS'));
end $$;
grant usage on schema test_support to anon, authenticated, service_role;
grant execute on all functions in schema test_support to anon, authenticated, service_role;
insert into auth.users values ('10000000-0000-4000-8000-000000000001'), ('10000000-0000-4000-8000-000000000002');
insert into public.profiles(id) select id from auth.users;
select test_support.assert_true((select bool_and(timezone = 'Asia/Ho_Chi_Minh') from public.profiles),'Vietnam default normalized to canonical IANA zone');
select test_support.assert_true(timezone('Asia/Ho_Chi_Minh', '2026-10-13T12:00:00Z'::timestamptz) = '2026-10-13 19:00:00'::timestamp,'Vietnam timezone conversion');
insert into public.vocabulary(id,jlpt_level,difficulty,content_version,is_active,expression,reading,meaning_vi,part_of_speech,usage_context_vi)
values ('20000000-0000-4000-8000-000000000001','N5',0.1,1,true,'水','みず','nước','noun','đồ uống'),
       ('20000000-0000-4000-8000-000000000002','N4',0.2,1,false,'森','もり','rừng','noun','thiên nhiên');
insert into public.vocabulary_examples(vocabulary_id,sentence_ja,reading_ja,translation_vi,sort_order)
select id,'水です。','みずです。','Là nước.',0 from public.vocabulary;
insert into public.kanji(id,jlpt_level,difficulty,content_version,is_active,character,meaning_vi,stroke_count)
values ('30000000-0000-4000-8000-000000000001','N5',0.1,1,true,'水','nước',4);
insert into public.grammar(id,jlpt_level,difficulty,content_version,is_active,title,pattern,meaning_vi,explanation_vi)
values ('40000000-0000-4000-8000-000000000001','N5',0.1,1,true,'です','Nです','là','Câu lịch sự');
insert into public.grammar_examples(grammar_id,sentence_ja,reading_ja,translation_vi,sort_order)
values ('40000000-0000-4000-8000-000000000001','水です。','みずです。','Là nước.',0);
insert into public.conversation_scenarios(id,jlpt_level,difficulty,content_version,is_active,title_vi,title_ja,description_vi,system_context)
values ('50000000-0000-4000-8000-000000000001','N5',0.1,1,true,'Chào','挨拶','Luyện chào','server-only context');

insert into public.devices(user_id,device_name,platform) values ('10000000-0000-4000-8000-000000000001','test','WEB');
insert into public.user_learning_items(id,user_id,item_type,item_id) values ('60000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','VOCABULARY','20000000-0000-4000-8000-000000000001');
insert into public.review_events(user_id,learning_item_id,rating,response_ms,is_correct,occurred_at,client_event_id,request_json,result_json) values ('10000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000001',2,100,true,'2026-10-13T12:00:00Z','80000000-0000-4000-8000-000000000001',jsonb_build_object('client_event_id','80000000-0000-4000-8000-000000000001'::text,'rating',2),jsonb_build_object('original',true,'owner',1));
insert into public.study_sessions(user_id,session_type,started_at,planned_minutes,jlpt_level) values ('10000000-0000-4000-8000-000000000001','SRS','2026-10-13T12:00:00Z',20,'N5');
insert into public.daily_plans(user_id,plan_date,target_minutes,plan_json) values ('10000000-0000-4000-8000-000000000001','2026-10-13',120,'{}');
insert into public.quiz_attempts(user_id,item_type,item_id,quiz_type,question_json,answer_json,is_correct,score,duration_ms,occurred_at) values ('10000000-0000-4000-8000-000000000001','VOCABULARY','20000000-0000-4000-8000-000000000001','meaning','{}','{}',true,100,100,now());
insert into public.kanji_attempts(user_id,kanji_id,stroke_payload,score_total,score_shape,score_order,score_direction,score_balance) values ('10000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','[{}]',80,80,80,80,80);
insert into public.conversation_sessions(id,user_id,scenario_id,jlpt_level) values ('70000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000001','N5');
insert into public.conversation_messages(conversation_session_id,role,text_ja,sequence_no) values ('70000000-0000-4000-8000-000000000001','assistant','こんにちは',0);
insert into public.learning_errors(user_id,source_type,source_id,error_type,original_text,corrected_text,explanation_vi,severity) values ('10000000-0000-4000-8000-000000000001','quiz','60000000-0000-4000-8000-000000000001','grammar','x','y','test','LOW');
insert into public.user_progress_snapshots(user_id,snapshot_date,jlpt_level,vocabulary_mastery,kanji_mastery,grammar_mastery,study_minutes) values ('10000000-0000-4000-8000-000000000001','2026-10-13','N5',0,0,0,0);
insert into public.operation_receipts(user_id,operation,client_event_id,request_json) values ('10000000-0000-4000-8000-000000000001','start_conversation','80000000-0000-4000-8000-000000000001','{}');
insert into public.devices(user_id,device_name,platform) values ('10000000-0000-4000-8000-000000000002','test','WEB');
insert into public.user_learning_items(id,user_id,item_type,item_id) values ('60000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000002','VOCABULARY','20000000-0000-4000-8000-000000000001');
insert into public.review_events(user_id,learning_item_id,rating,response_ms,is_correct,occurred_at,client_event_id,request_json,result_json) values ('10000000-0000-4000-8000-000000000002','60000000-0000-4000-8000-000000000002',2,100,true,'2026-10-13T12:00:00Z','80000000-0000-4000-8000-000000000001',jsonb_build_object('client_event_id','80000000-0000-4000-8000-000000000001'::text,'rating',2),jsonb_build_object('original',true,'owner',2));
insert into public.study_sessions(user_id,session_type,started_at,planned_minutes,jlpt_level) values ('10000000-0000-4000-8000-000000000002','SRS','2026-10-13T12:00:00Z',20,'N5');
insert into public.daily_plans(user_id,plan_date,target_minutes,plan_json) values ('10000000-0000-4000-8000-000000000002','2026-10-13',120,'{}');
insert into public.quiz_attempts(user_id,item_type,item_id,quiz_type,question_json,answer_json,is_correct,score,duration_ms,occurred_at) values ('10000000-0000-4000-8000-000000000002','VOCABULARY','20000000-0000-4000-8000-000000000001','meaning','{}','{}',true,100,100,now());
insert into public.kanji_attempts(user_id,kanji_id,stroke_payload,score_total,score_shape,score_order,score_direction,score_balance) values ('10000000-0000-4000-8000-000000000002','30000000-0000-4000-8000-000000000001','[{}]',80,80,80,80,80);
insert into public.conversation_sessions(id,user_id,scenario_id,jlpt_level) values ('70000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000002','50000000-0000-4000-8000-000000000001','N5');
insert into public.conversation_messages(conversation_session_id,role,text_ja,sequence_no) values ('70000000-0000-4000-8000-000000000002','assistant','こんにちは',0);
insert into public.learning_errors(user_id,source_type,source_id,error_type,original_text,corrected_text,explanation_vi,severity) values ('10000000-0000-4000-8000-000000000002','quiz','60000000-0000-4000-8000-000000000002','grammar','x','y','test','LOW');
insert into public.user_progress_snapshots(user_id,snapshot_date,jlpt_level,vocabulary_mastery,kanji_mastery,grammar_mastery,study_minutes) values ('10000000-0000-4000-8000-000000000002','2026-10-13','N5',0,0,0,0);
insert into public.operation_receipts(user_id,operation,client_event_id,request_json) values ('10000000-0000-4000-8000-000000000002','start_conversation','80000000-0000-4000-8000-000000000001','{}');
select test_support.assert_true(
  (select count(*) = 24
   from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r')
  and not exists (
    select 1
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity
  ),
  'all 24 public baseline tables enable RLS'
);
set local role authenticated; select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select test_support.assert_true((select count(*) = 1 from public.profiles),'only own profile');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.devices),'User 1 isolation: devices');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.user_learning_items),'User 1 isolation: user_learning_items');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.review_events),'User 1 isolation: review_events');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.study_sessions),'User 1 isolation: study_sessions');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.daily_plans),'User 1 isolation: daily_plans');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.quiz_attempts),'User 1 isolation: quiz_attempts');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.kanji_attempts),'User 1 isolation: kanji_attempts');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.conversation_sessions),'User 1 isolation: conversation_sessions');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.learning_errors),'User 1 isolation: learning_errors');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.user_progress_snapshots),'User 1 isolation: user_progress_snapshots');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000001') from public.operation_receipts),'User 1 isolation: operation_receipts');
select test_support.assert_true((select count(*) = 1 and bool_and(conversation_session_id = '70000000-0000-4000-8000-000000000001') from public.conversation_messages),'User 1 parent message isolation');
select test_support.assert_true((select count(*) = 1 from public.vocabulary),'active curriculum only');
select test_support.assert_true((select count(*) = 1 from public.vocabulary_examples),'inactive parent examples hidden');
select test_support.assert_true((select count(*) = 1 from public.conversation_scenarios where is_active),'safe scenario read');
select test_support.expect_error('select system_context from public.conversation_scenarios','42501','scenario backend context not exposed');
select test_support.expect_error('insert into public.profiles(id) values (gen_random_uuid())','42501','User 1 insert denied: profiles');
select test_support.expect_error('delete from public.profiles where false','42501','User 1 delete denied: profiles');
select test_support.expect_error('insert into public.devices(id) values (gen_random_uuid())','42501','User 1 insert denied: devices');
select test_support.expect_error('delete from public.devices where false','42501','User 1 delete denied: devices');
select test_support.expect_error('update public.devices set id = id where false','42501','User 1 update denied: devices');
select test_support.expect_error('insert into public.user_learning_items(id) values (gen_random_uuid())','42501','User 1 insert denied: user_learning_items');
select test_support.expect_error('delete from public.user_learning_items where false','42501','User 1 delete denied: user_learning_items');
select test_support.expect_error('update public.user_learning_items set id = id where false','42501','User 1 update denied: user_learning_items');
select test_support.expect_error('insert into public.review_events(id) values (gen_random_uuid())','42501','User 1 insert denied: review_events');
select test_support.expect_error('delete from public.review_events where false','42501','User 1 delete denied: review_events');
select test_support.expect_error('update public.review_events set id = id where false','42501','User 1 update denied: review_events');
select test_support.expect_error('insert into public.study_sessions(id) values (gen_random_uuid())','42501','User 1 insert denied: study_sessions');
select test_support.expect_error('delete from public.study_sessions where false','42501','User 1 delete denied: study_sessions');
select test_support.expect_error('update public.study_sessions set id = id where false','42501','User 1 update denied: study_sessions');
select test_support.expect_error('insert into public.daily_plans(id) values (gen_random_uuid())','42501','User 1 insert denied: daily_plans');
select test_support.expect_error('delete from public.daily_plans where false','42501','User 1 delete denied: daily_plans');
select test_support.expect_error('update public.daily_plans set id = id where false','42501','User 1 update denied: daily_plans');
select test_support.expect_error('insert into public.quiz_attempts(id) values (gen_random_uuid())','42501','User 1 insert denied: quiz_attempts');
select test_support.expect_error('delete from public.quiz_attempts where false','42501','User 1 delete denied: quiz_attempts');
select test_support.expect_error('update public.quiz_attempts set id = id where false','42501','User 1 update denied: quiz_attempts');
select test_support.expect_error('insert into public.kanji_attempts(id) values (gen_random_uuid())','42501','User 1 insert denied: kanji_attempts');
select test_support.expect_error('delete from public.kanji_attempts where false','42501','User 1 delete denied: kanji_attempts');
select test_support.expect_error('update public.kanji_attempts set id = id where false','42501','User 1 update denied: kanji_attempts');
select test_support.expect_error('insert into public.conversation_sessions(id) values (gen_random_uuid())','42501','User 1 insert denied: conversation_sessions');
select test_support.expect_error('delete from public.conversation_sessions where false','42501','User 1 delete denied: conversation_sessions');
select test_support.expect_error('update public.conversation_sessions set id = id where false','42501','User 1 update denied: conversation_sessions');
select test_support.expect_error('insert into public.learning_errors(id) values (gen_random_uuid())','42501','User 1 insert denied: learning_errors');
select test_support.expect_error('delete from public.learning_errors where false','42501','User 1 delete denied: learning_errors');
select test_support.expect_error('update public.learning_errors set id = id where false','42501','User 1 update denied: learning_errors');
select test_support.expect_error('insert into public.user_progress_snapshots(id) values (gen_random_uuid())','42501','User 1 insert denied: user_progress_snapshots');
select test_support.expect_error('delete from public.user_progress_snapshots where false','42501','User 1 delete denied: user_progress_snapshots');
select test_support.expect_error('update public.user_progress_snapshots set id = id where false','42501','User 1 update denied: user_progress_snapshots');
select test_support.expect_error('insert into public.operation_receipts(id) values (gen_random_uuid())','42501','User 1 insert denied: operation_receipts');
select test_support.expect_error('delete from public.operation_receipts where false','42501','User 1 delete denied: operation_receipts');
select test_support.expect_error('update public.operation_receipts set id = id where false','42501','User 1 update denied: operation_receipts');
select test_support.expect_error('insert into public.conversation_messages(id) values (gen_random_uuid())','42501','User 1 insert denied: conversation_messages');
select test_support.expect_error('delete from public.conversation_messages where false','42501','User 1 delete denied: conversation_messages');
select test_support.expect_error('update public.conversation_messages set id = id where false','42501','User 1 update denied: conversation_messages');
select test_support.expect_error('insert into public.vocabulary(id) values (gen_random_uuid())','42501','User 1 insert denied: vocabulary');
select test_support.expect_error('delete from public.vocabulary where false','42501','User 1 delete denied: vocabulary');
select test_support.expect_error('update public.vocabulary set id = id where false','42501','User 1 update denied: vocabulary');
select test_support.expect_error('insert into public.vocabulary_examples(id) values (gen_random_uuid())','42501','User 1 insert denied: vocabulary_examples');
select test_support.expect_error('delete from public.vocabulary_examples where false','42501','User 1 delete denied: vocabulary_examples');
select test_support.expect_error('update public.vocabulary_examples set id = id where false','42501','User 1 update denied: vocabulary_examples');
select test_support.expect_error('insert into public.kanji(id) values (gen_random_uuid())','42501','User 1 insert denied: kanji');
select test_support.expect_error('delete from public.kanji where false','42501','User 1 delete denied: kanji');
select test_support.expect_error('update public.kanji set id = id where false','42501','User 1 update denied: kanji');
select test_support.expect_error('insert into public.grammar(id) values (gen_random_uuid())','42501','User 1 insert denied: grammar');
select test_support.expect_error('delete from public.grammar where false','42501','User 1 delete denied: grammar');
select test_support.expect_error('update public.grammar set id = id where false','42501','User 1 update denied: grammar');
select test_support.expect_error('insert into public.grammar_examples(id) values (gen_random_uuid())','42501','User 1 insert denied: grammar_examples');
select test_support.expect_error('delete from public.grammar_examples where false','42501','User 1 delete denied: grammar_examples');
select test_support.expect_error('update public.grammar_examples set id = id where false','42501','User 1 update denied: grammar_examples');
select test_support.expect_error('insert into public.conversation_scenarios(id) values (gen_random_uuid())','42501','User 1 insert denied: conversation_scenarios');
select test_support.expect_error('delete from public.conversation_scenarios where false','42501','User 1 delete denied: conversation_scenarios');
select test_support.expect_error('update public.conversation_scenarios set id = id where false','42501','User 1 update denied: conversation_scenarios');
select test_support.expect_error('insert into public.grammar_relations(id) values (gen_random_uuid())','42501','User 1 insert denied: grammar_relations');
select test_support.expect_error('delete from public.grammar_relations where false','42501','User 1 delete denied: grammar_relations');
select test_support.expect_error('update public.grammar_relations set id = id where false','42501','User 1 update denied: grammar_relations');
select test_support.expect_error('insert into public.scenario_grammar(id) values (gen_random_uuid())','42501','User 1 insert denied: scenario_grammar');
select test_support.expect_error('delete from public.scenario_grammar where false','42501','User 1 delete denied: scenario_grammar');
select test_support.expect_error('update public.scenario_grammar set id = id where false','42501','User 1 update denied: scenario_grammar');
select test_support.expect_error('insert into public.scenario_vocabulary(id) values (gen_random_uuid())','42501','User 1 insert denied: scenario_vocabulary');
select test_support.expect_error('delete from public.scenario_vocabulary where false','42501','User 1 delete denied: scenario_vocabulary');
select test_support.expect_error('update public.scenario_vocabulary set id = id where false','42501','User 1 update denied: scenario_vocabulary');
update public.profiles set display_name='User 1',preferred_jlpt='N4',daily_target_minutes=90,timezone='Asia/Tokyo' where id='10000000-0000-4000-8000-000000000001';
select test_support.assert_true((select display_name <> '' from public.profiles),'allowlisted settings update');
select test_support.expect_error('update public.profiles set id = gen_random_uuid()','42501','profile owner immutable to client');
update public.profiles set timezone='Asia/Saigon';
select test_support.assert_true((select timezone='Asia/Ho_Chi_Minh' from public.profiles),'Vietnam settings alias normalized');
select test_support.expect_error($s$update public.profiles set timezone = 'fake/timezone'$s$,'23514','invalid timezone rejected');
select test_support.expect_error('update public.profiles set daily_target_minutes = 6','23514','target range rejected');
select test_support.expect_error($s$select private.review_replay(null,'{}')$s$,'42501','internal function cannot be called');
update public.profiles set display_name='forged' where id='10000000-0000-4000-8000-000000000002';
reset role;
select test_support.assert_true((select display_name <> 'forged' from public.profiles where id='10000000-0000-4000-8000-000000000002'),'cross-owner settings update filtered');
set local role authenticated; select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
select test_support.assert_true((select count(*) = 1 from public.profiles),'only own profile');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.devices),'User 2 isolation: devices');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.user_learning_items),'User 2 isolation: user_learning_items');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.review_events),'User 2 isolation: review_events');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.study_sessions),'User 2 isolation: study_sessions');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.daily_plans),'User 2 isolation: daily_plans');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.quiz_attempts),'User 2 isolation: quiz_attempts');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.kanji_attempts),'User 2 isolation: kanji_attempts');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.conversation_sessions),'User 2 isolation: conversation_sessions');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.learning_errors),'User 2 isolation: learning_errors');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.user_progress_snapshots),'User 2 isolation: user_progress_snapshots');
select test_support.assert_true((select count(*) = 1 and bool_and(user_id = '10000000-0000-4000-8000-000000000002') from public.operation_receipts),'User 2 isolation: operation_receipts');
select test_support.assert_true((select count(*) = 1 and bool_and(conversation_session_id = '70000000-0000-4000-8000-000000000002') from public.conversation_messages),'User 2 parent message isolation');
select test_support.assert_true((select count(*) = 1 from public.vocabulary),'active curriculum only');
select test_support.assert_true((select count(*) = 1 from public.vocabulary_examples),'inactive parent examples hidden');
select test_support.assert_true((select count(*) = 1 from public.conversation_scenarios where is_active),'safe scenario read');
select test_support.expect_error('select system_context from public.conversation_scenarios','42501','scenario backend context not exposed');
select test_support.expect_error('insert into public.profiles(id) values (gen_random_uuid())','42501','User 2 insert denied: profiles');
select test_support.expect_error('delete from public.profiles where false','42501','User 2 delete denied: profiles');
select test_support.expect_error('insert into public.devices(id) values (gen_random_uuid())','42501','User 2 insert denied: devices');
select test_support.expect_error('delete from public.devices where false','42501','User 2 delete denied: devices');
select test_support.expect_error('update public.devices set id = id where false','42501','User 2 update denied: devices');
select test_support.expect_error('insert into public.user_learning_items(id) values (gen_random_uuid())','42501','User 2 insert denied: user_learning_items');
select test_support.expect_error('delete from public.user_learning_items where false','42501','User 2 delete denied: user_learning_items');
select test_support.expect_error('update public.user_learning_items set id = id where false','42501','User 2 update denied: user_learning_items');
select test_support.expect_error('insert into public.review_events(id) values (gen_random_uuid())','42501','User 2 insert denied: review_events');
select test_support.expect_error('delete from public.review_events where false','42501','User 2 delete denied: review_events');
select test_support.expect_error('update public.review_events set id = id where false','42501','User 2 update denied: review_events');
select test_support.expect_error('insert into public.study_sessions(id) values (gen_random_uuid())','42501','User 2 insert denied: study_sessions');
select test_support.expect_error('delete from public.study_sessions where false','42501','User 2 delete denied: study_sessions');
select test_support.expect_error('update public.study_sessions set id = id where false','42501','User 2 update denied: study_sessions');
select test_support.expect_error('insert into public.daily_plans(id) values (gen_random_uuid())','42501','User 2 insert denied: daily_plans');
select test_support.expect_error('delete from public.daily_plans where false','42501','User 2 delete denied: daily_plans');
select test_support.expect_error('update public.daily_plans set id = id where false','42501','User 2 update denied: daily_plans');
select test_support.expect_error('insert into public.quiz_attempts(id) values (gen_random_uuid())','42501','User 2 insert denied: quiz_attempts');
select test_support.expect_error('delete from public.quiz_attempts where false','42501','User 2 delete denied: quiz_attempts');
select test_support.expect_error('update public.quiz_attempts set id = id where false','42501','User 2 update denied: quiz_attempts');
select test_support.expect_error('insert into public.kanji_attempts(id) values (gen_random_uuid())','42501','User 2 insert denied: kanji_attempts');
select test_support.expect_error('delete from public.kanji_attempts where false','42501','User 2 delete denied: kanji_attempts');
select test_support.expect_error('update public.kanji_attempts set id = id where false','42501','User 2 update denied: kanji_attempts');
select test_support.expect_error('insert into public.conversation_sessions(id) values (gen_random_uuid())','42501','User 2 insert denied: conversation_sessions');
select test_support.expect_error('delete from public.conversation_sessions where false','42501','User 2 delete denied: conversation_sessions');
select test_support.expect_error('update public.conversation_sessions set id = id where false','42501','User 2 update denied: conversation_sessions');
select test_support.expect_error('insert into public.learning_errors(id) values (gen_random_uuid())','42501','User 2 insert denied: learning_errors');
select test_support.expect_error('delete from public.learning_errors where false','42501','User 2 delete denied: learning_errors');
select test_support.expect_error('update public.learning_errors set id = id where false','42501','User 2 update denied: learning_errors');
select test_support.expect_error('insert into public.user_progress_snapshots(id) values (gen_random_uuid())','42501','User 2 insert denied: user_progress_snapshots');
select test_support.expect_error('delete from public.user_progress_snapshots where false','42501','User 2 delete denied: user_progress_snapshots');
select test_support.expect_error('update public.user_progress_snapshots set id = id where false','42501','User 2 update denied: user_progress_snapshots');
select test_support.expect_error('insert into public.operation_receipts(id) values (gen_random_uuid())','42501','User 2 insert denied: operation_receipts');
select test_support.expect_error('delete from public.operation_receipts where false','42501','User 2 delete denied: operation_receipts');
select test_support.expect_error('update public.operation_receipts set id = id where false','42501','User 2 update denied: operation_receipts');
select test_support.expect_error('insert into public.conversation_messages(id) values (gen_random_uuid())','42501','User 2 insert denied: conversation_messages');
select test_support.expect_error('delete from public.conversation_messages where false','42501','User 2 delete denied: conversation_messages');
select test_support.expect_error('update public.conversation_messages set id = id where false','42501','User 2 update denied: conversation_messages');
select test_support.expect_error('insert into public.vocabulary(id) values (gen_random_uuid())','42501','User 2 insert denied: vocabulary');
select test_support.expect_error('delete from public.vocabulary where false','42501','User 2 delete denied: vocabulary');
select test_support.expect_error('update public.vocabulary set id = id where false','42501','User 2 update denied: vocabulary');
select test_support.expect_error('insert into public.vocabulary_examples(id) values (gen_random_uuid())','42501','User 2 insert denied: vocabulary_examples');
select test_support.expect_error('delete from public.vocabulary_examples where false','42501','User 2 delete denied: vocabulary_examples');
select test_support.expect_error('update public.vocabulary_examples set id = id where false','42501','User 2 update denied: vocabulary_examples');
select test_support.expect_error('insert into public.kanji(id) values (gen_random_uuid())','42501','User 2 insert denied: kanji');
select test_support.expect_error('delete from public.kanji where false','42501','User 2 delete denied: kanji');
select test_support.expect_error('update public.kanji set id = id where false','42501','User 2 update denied: kanji');
select test_support.expect_error('insert into public.grammar(id) values (gen_random_uuid())','42501','User 2 insert denied: grammar');
select test_support.expect_error('delete from public.grammar where false','42501','User 2 delete denied: grammar');
select test_support.expect_error('update public.grammar set id = id where false','42501','User 2 update denied: grammar');
select test_support.expect_error('insert into public.grammar_examples(id) values (gen_random_uuid())','42501','User 2 insert denied: grammar_examples');
select test_support.expect_error('delete from public.grammar_examples where false','42501','User 2 delete denied: grammar_examples');
select test_support.expect_error('update public.grammar_examples set id = id where false','42501','User 2 update denied: grammar_examples');
select test_support.expect_error('insert into public.conversation_scenarios(id) values (gen_random_uuid())','42501','User 2 insert denied: conversation_scenarios');
select test_support.expect_error('delete from public.conversation_scenarios where false','42501','User 2 delete denied: conversation_scenarios');
select test_support.expect_error('update public.conversation_scenarios set id = id where false','42501','User 2 update denied: conversation_scenarios');
select test_support.expect_error('insert into public.grammar_relations(id) values (gen_random_uuid())','42501','User 2 insert denied: grammar_relations');
select test_support.expect_error('delete from public.grammar_relations where false','42501','User 2 delete denied: grammar_relations');
select test_support.expect_error('update public.grammar_relations set id = id where false','42501','User 2 update denied: grammar_relations');
select test_support.expect_error('insert into public.scenario_grammar(id) values (gen_random_uuid())','42501','User 2 insert denied: scenario_grammar');
select test_support.expect_error('delete from public.scenario_grammar where false','42501','User 2 delete denied: scenario_grammar');
select test_support.expect_error('update public.scenario_grammar set id = id where false','42501','User 2 update denied: scenario_grammar');
select test_support.expect_error('insert into public.scenario_vocabulary(id) values (gen_random_uuid())','42501','User 2 insert denied: scenario_vocabulary');
select test_support.expect_error('delete from public.scenario_vocabulary where false','42501','User 2 delete denied: scenario_vocabulary');
select test_support.expect_error('update public.scenario_vocabulary set id = id where false','42501','User 2 update denied: scenario_vocabulary');
update public.profiles set display_name='User 2',preferred_jlpt='N4',daily_target_minutes=90,timezone='Asia/Tokyo' where id='10000000-0000-4000-8000-000000000002';
select test_support.assert_true((select display_name <> '' from public.profiles),'allowlisted settings update');
select test_support.expect_error('update public.profiles set id = gen_random_uuid()','42501','profile owner immutable to client');
update public.profiles set timezone='Asia/Saigon';
select test_support.assert_true((select timezone='Asia/Ho_Chi_Minh' from public.profiles),'Vietnam settings alias normalized');
select test_support.expect_error($s$update public.profiles set timezone = 'fake/timezone'$s$,'23514','invalid timezone rejected');
select test_support.expect_error('update public.profiles set daily_target_minutes = 6','23514','target range rejected');
select test_support.expect_error($s$select private.review_replay(null,'{}')$s$,'42501','internal function cannot be called');
update public.profiles set display_name='forged' where id='10000000-0000-4000-8000-000000000001';
reset role;
select test_support.assert_true((select display_name <> 'forged' from public.profiles where id='10000000-0000-4000-8000-000000000001'),'cross-owner settings update filtered');
set local role authenticated; select set_config('request.jwt.claim.sub','',true);
select test_support.assert_true((select count(*) = 0 from public.profiles),'no JWT owner: profiles');
select test_support.assert_true((select count(*) = 0 from public.devices),'no JWT owner: devices');
select test_support.assert_true((select count(*) = 0 from public.user_learning_items),'no JWT owner: user_learning_items');
select test_support.assert_true((select count(*) = 0 from public.review_events),'no JWT owner: review_events');
select test_support.assert_true((select count(*) = 0 from public.study_sessions),'no JWT owner: study_sessions');
select test_support.assert_true((select count(*) = 0 from public.daily_plans),'no JWT owner: daily_plans');
select test_support.assert_true((select count(*) = 0 from public.quiz_attempts),'no JWT owner: quiz_attempts');
select test_support.assert_true((select count(*) = 0 from public.kanji_attempts),'no JWT owner: kanji_attempts');
select test_support.assert_true((select count(*) = 0 from public.conversation_sessions),'no JWT owner: conversation_sessions');
select test_support.assert_true((select count(*) = 0 from public.learning_errors),'no JWT owner: learning_errors');
select test_support.assert_true((select count(*) = 0 from public.user_progress_snapshots),'no JWT owner: user_progress_snapshots');
select test_support.assert_true((select count(*) = 0 from public.operation_receipts),'no JWT owner: operation_receipts');
select test_support.assert_true((select count(*) = 0 from public.conversation_messages),'no JWT owner: conversation_messages');
reset role; set local role anon;
select test_support.expect_error('select id from public.profiles','42501','anonymous read denied: profiles');
select test_support.expect_error('select id from public.devices','42501','anonymous read denied: devices');
select test_support.expect_error('select id from public.user_learning_items','42501','anonymous read denied: user_learning_items');
select test_support.expect_error('select id from public.review_events','42501','anonymous read denied: review_events');
select test_support.expect_error('select id from public.study_sessions','42501','anonymous read denied: study_sessions');
select test_support.expect_error('select id from public.daily_plans','42501','anonymous read denied: daily_plans');
select test_support.expect_error('select id from public.quiz_attempts','42501','anonymous read denied: quiz_attempts');
select test_support.expect_error('select id from public.kanji_attempts','42501','anonymous read denied: kanji_attempts');
select test_support.expect_error('select id from public.conversation_sessions','42501','anonymous read denied: conversation_sessions');
select test_support.expect_error('select id from public.learning_errors','42501','anonymous read denied: learning_errors');
select test_support.expect_error('select id from public.user_progress_snapshots','42501','anonymous read denied: user_progress_snapshots');
select test_support.expect_error('select id from public.operation_receipts','42501','anonymous read denied: operation_receipts');
select test_support.expect_error('select id from public.conversation_messages','42501','anonymous read denied: conversation_messages');
select test_support.expect_error('select id from public.vocabulary','42501','anonymous read denied: vocabulary');
select test_support.expect_error('select id from public.vocabulary_examples','42501','anonymous read denied: vocabulary_examples');
select test_support.expect_error('select id from public.kanji','42501','anonymous read denied: kanji');
select test_support.expect_error('select id from public.grammar','42501','anonymous read denied: grammar');
select test_support.expect_error('select id from public.grammar_examples','42501','anonymous read denied: grammar_examples');
select test_support.expect_error('select id from public.conversation_scenarios','42501','anonymous read denied: conversation_scenarios');
select test_support.expect_error('select id from public.grammar_relations','42501','anonymous read denied: grammar_relations');
select test_support.expect_error('select id from public.scenario_grammar','42501','anonymous read denied: scenario_grammar');
select test_support.expect_error('select id from public.scenario_vocabulary','42501','anonymous read denied: scenario_vocabulary');
reset role;
select test_support.expect_error($s$insert into public.scenario_grammar(scenario_id,grammar_id) values ('50000000-0000-4000-8000-000000000001',gen_random_uuid())$s$,'23503','scenario target FK');
select test_support.expect_error($s$insert into public.quiz_attempts(user_id,item_type,item_id,quiz_type,question_json,answer_json,is_correct,score,duration_ms,occurred_at) values ('10000000-0000-4000-8000-000000000001','KANJI',gen_random_uuid(),'test','{}','{}',true,1,1,now())$s$,'23503','quiz polymorphic FK');
select test_support.expect_error($s$insert into public.review_events(user_id,learning_item_id,rating,response_ms,is_correct,occurred_at,client_event_id,request_json,result_json) values ('10000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000001',2,10,true,now(),'80000000-0000-4000-8000-000000000001','{}','{}')$s$,'23505','same owner event key with new primary ID rejected');
select test_support.expect_error($s$insert into public.user_learning_items(user_id,item_type,item_id) values ('10000000-0000-4000-8000-000000000001','KANJI','20000000-0000-4000-8000-000000000001')$s$,'23514','wrong polymorphic table');
select test_support.expect_error($s$insert into public.user_learning_items(user_id,item_type,item_id) values ('10000000-0000-4000-8000-000000000001','VOCABULARY','20000000-0000-4000-8000-000000000002')$s$,'23514','inactive curriculum rejected');
select test_support.expect_error($s$insert into public.user_learning_items(user_id,item_type,item_id) values ('10000000-0000-4000-8000-000000000001','VOCABULARY','20000000-0000-4000-8000-000000000001')$s$,'23505','unique learner item');
select test_support.expect_error($s$insert into public.review_events(user_id,learning_item_id,rating,response_ms,is_correct,occurred_at,client_event_id,request_json,result_json) values ('10000000-0000-4000-8000-000000000001','60000000-0000-4000-8000-000000000002',2,10,true,now(),gen_random_uuid(),'{}','{}')$s$,'23503','event same-owner composite FK');
select test_support.expect_error($s$insert into public.review_events select * from public.review_events limit 1$s$,'23505','duplicate immutable event');
select test_support.expect_error($s$update public.review_events set rating=3$s$,'23514','even trusted event mutation denied');
select test_support.expect_error($s$delete from public.review_events$s$,'23514','even trusted event deletion denied');
-- Native PG17 reports foreign_key_violation; local PG18/PGlite reports
-- restrict_violation. Require a referential rejection AND unchanged referenced data.
do $$
declare observed text;
begin
  begin delete from public.vocabulary where is_active;
  exception when others then get stacked diagnostics observed = returned_sqlstate; end;
  perform test_support.assert_true(observed in ('23001','23503'),'curriculum deletion has a referential-integrity rejection');
  perform test_support.assert_true((select count(*)=2 from public.vocabulary),'failed deletion preserves curriculum rows');
  perform test_support.assert_true((select count(*)=2 from public.user_learning_items),'failed deletion preserves learning history');
end $$;
select test_support.expect_error($s$update public.user_learning_items set user_id='10000000-0000-4000-8000-000000000002' where user_id='10000000-0000-4000-8000-000000000001'$s$,'23514','trusted owner change denied');
select test_support.expect_error($s$update public.user_learning_items set difficulty='NaN'$s$,'23514','NaN difficulty rejected');
select test_support.expect_error($s$update public.user_learning_items set stability='Infinity'$s$,'23514','infinite stability rejected');
select test_support.expect_error($s$update public.kanji_attempts set score_total=101$s$,'23514','score range rejected');
select test_support.expect_error($s$insert into public.conversation_messages(conversation_session_id,role,text_ja,sequence_no) values ('70000000-0000-4000-8000-000000000001','assistant','x',0)$s$,'23505','message sequence unique');
select test_support.expect_error($s$update public.profiles set timezone='missing'$s$,'23514','timezone checked for trusted writes');
select test_support.expect_error($s$update public.operation_receipts set status='COMPLETED'$s$,'23514','completed receipt requires result');
-- Broad platform defaults must not silently retain trusted TRUNCATE privileges.
select test_support.assert_true(not exists (select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and has_table_privilege('service_role',c.oid,'TRUNCATE')),'service role cannot truncate project tables');
-- Relation visibility must check both active parent and active target.
insert into public.scenario_grammar(scenario_id,grammar_id) values ('50000000-0000-4000-8000-000000000001','40000000-0000-4000-8000-000000000001');
insert into public.scenario_vocabulary(scenario_id,vocabulary_id) select '50000000-0000-4000-8000-000000000001',id from public.vocabulary;
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select test_support.assert_true((select count(*)=1 from public.scenario_grammar),'active scenario grammar visible');
select test_support.assert_true((select count(*)=1 from public.scenario_vocabulary),'inactive scenario vocabulary hidden');
reset role;
update public.conversation_scenarios set is_active=false;
set local role authenticated;
select test_support.assert_true((select count(*)=0 from public.scenario_grammar),'retired scenario hides grammar targets');
select test_support.assert_true((select count(*)=0 from public.scenario_vocabulary),'retired scenario hides vocabulary targets');
reset role;
-- Replay identical request returns the original result, changed request conflicts.
set local role service_role;
select test_support.assert_true(private.review_replay('10000000-0000-4000-8000-000000000001',
 '{"client_event_id":"80000000-0000-4000-8000-000000000001","rating":2}') = '{"original":true,"owner":1}'::jsonb,'original review response replay');
select test_support.expect_error($s$select private.review_replay('10000000-0000-4000-8000-000000000001',
 '{"client_event_id":"80000000-0000-4000-8000-000000000001","rating":1}')$s$,'P0001','changed replay conflicts');
select test_support.assert_true(private.review_replay('10000000-0000-4000-8000-000000000002',
 '{"client_event_id":"80000000-0000-4000-8000-000000000001","rating":2}') = '{"original":true,"owner":2}'::jsonb,'replay response is scoped to second owner');
select test_support.assert_true(private.review_replay('10000000-0000-4000-8000-000000000001',
 '{"client_event_id":"80000000-0000-4000-8000-000000000002"}') is null,'unknown receipt returns no replay');
reset role;
select test_support.assert_true((select count(*)=2 from public.review_events),'same event UUID is valid across users');
update public.operation_receipts set status='COMPLETED',response_json='{"saved":true}';
select test_support.expect_error($s$update public.operation_receipts set response_json='{}'$s$,'23514','completed receipts immutable');
select test_support.expect_error($s$delete from public.operation_receipts$s$,'23514','receipt deletion denied');
-- Retirement preserves history and hides examples immediately.
update public.vocabulary set is_active=false;
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select test_support.assert_true((select count(*)=0 from public.vocabulary_examples),'retired examples hidden');
select test_support.assert_true((select count(*)=1 from public.user_learning_items),'retired content keeps learning history');
reset role;
rollback;

