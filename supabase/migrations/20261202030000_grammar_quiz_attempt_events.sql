-- Additive owner-derived grammar quiz receipts; no SRS or study-credit writes.
begin;
create table public.grammar_quiz_attempt_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  client_event_id uuid not null,
  jlpt_level public.jlpt_level not null check (jlpt_level in ('N5', 'N4')),
  completed_at timestamptz not null check (isfinite(completed_at)),
  answer_count integer not null check (answer_count between 1 and 10),
  correct_count integer not null check (correct_count between 0 and answer_count),
  request_json jsonb not null check (jsonb_typeof(request_json) = 'object'),
  answer_results_json jsonb not null check (jsonb_typeof(answer_results_json) = 'array'
    and jsonb_array_length(answer_results_json) between 1 and 10
    and jsonb_array_length(answer_results_json) = answer_count),
  response_json jsonb not null check (jsonb_typeof(response_json) = 'object'),
  created_at timestamptz not null default statement_timestamp() check (isfinite(created_at)),
  unique (user_id, client_event_id)
);
create index grammar_quiz_attempt_events_owner_level_time
  on public.grammar_quiz_attempt_events(user_id, jlpt_level, completed_at, client_event_id);
alter table public.grammar_quiz_attempt_events enable row level security;
revoke all on table public.grammar_quiz_attempt_events from public, anon, authenticated, service_role;
grant select (client_event_id, jlpt_level, completed_at, answer_count, correct_count, created_at)
  on table public.grammar_quiz_attempt_events to authenticated;
create policy grammar_quiz_attempt_events_read on public.grammar_quiz_attempt_events
  for select to authenticated using ((select auth.uid()) = user_id);
create trigger grammar_quiz_attempt_events_append_only
  before update or delete on public.grammar_quiz_attempt_events
  for each row execute function private.reject_event_mutation();

create function public.submit_grammar_quiz_attempt(p_request jsonb)
returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_user_id uuid; v_event_id uuid; v_event_id_text text;
  v_level_text text; v_level public.jlpt_level;
  v_completed_text text; v_completed_at timestamptz;
  v_existing_request jsonb; v_existing_response jsonb;
  v_answer jsonb; v_choice_json jsonb; v_version_json jsonb;
  v_choice_index integer; v_item_id uuid; v_content_version integer;
  v_choice_id_text text; v_choice_version_text text; v_choice_id uuid;
  v_choice_ids uuid[]; v_choice_versions integer[];
  v_selected_option_text text; v_selected_option_id uuid;
  v_valid_choice_count integer; v_distinct_pattern_count integer; v_distinct_meaning_count integer;
  v_seen_items uuid[] := array[]::uuid[]; v_answer_count integer; v_correct_count integer := 0;
  v_answer_results jsonb := '[]'::jsonb; v_response jsonb; v_target_choice_index integer;
begin
  v_user_id := auth.uid();
  if v_user_id is null or not exists(select 1 from public.profiles where id=v_user_id) then
    return jsonb_build_object('code','UNAUTHORIZED','message_vi','Phiên đăng nhập không hợp lệ.','retryable',false);
  end if;
  if p_request is null or jsonb_typeof(p_request) is distinct from 'object'
    or jsonb_typeof(p_request->'event_id') is distinct from 'string' then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Dữ liệu bài kiểm tra ngữ pháp không hợp lệ.','retryable',false);
  end if;
  v_event_id_text := p_request->>'event_id';
  if v_event_id_text is null or v_event_id_text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Định danh lượt kiểm tra không hợp lệ.','retryable',false);
  end if;
  v_event_id := v_event_id_text::uuid;
  perform pg_advisory_xact_lock(hashtextextended(v_user_id::text || '/grammar/' || v_event_id::text,0));
  select request_json,response_json into v_existing_request,v_existing_response
    from public.grammar_quiz_attempt_events where user_id=v_user_id and client_event_id=v_event_id;
  if found then
    if v_existing_request is distinct from p_request then
      return jsonb_build_object('code','SYNC_CONFLICT','message_vi','Lượt kiểm tra ngữ pháp đã được gửi với dữ liệu khác.','retryable',false);
    end if;
    return v_existing_response;
  end if;
  if (select count(*) from pg_catalog.jsonb_object_keys(p_request)) <> 5
    or not (p_request ?& array['format_version','event_id','level','completed_at','answers'])
    or jsonb_typeof(p_request->'format_version') is distinct from 'string'
    or p_request->>'format_version' <> 'nd-grammar-quiz-attempt-1'
    or jsonb_typeof(p_request->'level') is distinct from 'string'
    or jsonb_typeof(p_request->'completed_at') is distinct from 'string'
    or jsonb_typeof(p_request->'answers') is distinct from 'array' then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Dữ liệu bài kiểm tra ngữ pháp không hợp lệ.','retryable',false);
  end if;
  v_level_text := p_request->>'level';
  if v_level_text is null or v_level_text not in ('N5','N4') then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Cấp độ bài kiểm tra không hợp lệ.','retryable',false);
  end if;
  v_level := v_level_text::public.jlpt_level;
  v_completed_text := p_request->>'completed_at';
  if v_completed_text is null or v_completed_text !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,6})?Z$' then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Thời điểm hoàn thành không hợp lệ.','retryable',false);
  end if;
  begin v_completed_at := v_completed_text::timestamptz;
  exception when others then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Thời điểm hoàn thành không hợp lệ.','retryable',false);
  end;
  if extract(year from v_completed_at at time zone 'UTC') not between 2000 and 2100
    or v_completed_at > statement_timestamp()+interval '5 minutes' then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Thời điểm hoàn thành không hợp lệ.','retryable',false);
  end if;
  v_answer_count := jsonb_array_length(p_request->'answers');
  if v_answer_count < 1 or v_answer_count > 10 then
    return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Số câu trả lời không hợp lệ.','retryable',false);
  end if;
  for v_answer in select value from jsonb_array_elements(p_request->'answers') as answers(value) loop
    if jsonb_typeof(v_answer) is distinct from 'object'
      or (select count(*) from pg_catalog.jsonb_object_keys(v_answer)) <> 5
      or not (v_answer ?& array['item_id','content_version','choice_ids','choice_versions','selected_option_id'])
      or jsonb_typeof(v_answer->'item_id') is distinct from 'string'
      or jsonb_typeof(v_answer->'content_version') is distinct from 'number'
      or jsonb_typeof(v_answer->'choice_ids') is distinct from 'array'
      or jsonb_typeof(v_answer->'choice_versions') is distinct from 'array'
      or jsonb_typeof(v_answer->'selected_option_id') is distinct from 'string' then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Câu trả lời ngữ pháp không hợp lệ.','retryable',false);
    end if;
    if (v_answer->>'item_id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      or (v_answer->>'content_version') !~ '^[1-9][0-9]{0,8}$' then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Định danh câu trả lời không hợp lệ.','retryable',false);
    end if;
    v_item_id := (v_answer->>'item_id')::uuid;
    v_content_version := (v_answer->>'content_version')::integer;
    if v_item_id=any(v_seen_items) then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Câu hỏi bị lặp trong lượt kiểm tra.','retryable',false);
    end if;
    v_seen_items := array_append(v_seen_items,v_item_id);
    if jsonb_array_length(v_answer->'choice_ids')<>4 or jsonb_array_length(v_answer->'choice_versions')<>4 then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Mỗi câu hỏi cần bốn lựa chọn có phiên bản.','retryable',false);
    end if;
    v_choice_ids := array[]::uuid[]; v_choice_versions := array[]::integer[];
    for v_choice_index in 0..3 loop
      v_choice_json := (v_answer->'choice_ids')->v_choice_index;
      v_version_json := (v_answer->'choice_versions')->v_choice_index;
      if jsonb_typeof(v_choice_json) is distinct from 'string' or jsonb_typeof(v_version_json) is distinct from 'number' then
        return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Lựa chọn ngữ pháp không hợp lệ.','retryable',false);
      end if;
      v_choice_id_text := v_choice_json #>> '{}'; v_choice_version_text := v_version_json #>> '{}';
      if v_choice_id_text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        or v_choice_version_text !~ '^[1-9][0-9]{0,8}$' then
        return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Lựa chọn ngữ pháp không hợp lệ.','retryable',false);
      end if;
      v_choice_id := v_choice_id_text::uuid;
      if v_choice_id=any(v_choice_ids) then
        return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Lựa chọn ngữ pháp bị lặp.','retryable',false);
      end if;
      v_choice_ids := array_append(v_choice_ids,v_choice_id);
      v_choice_versions := array_append(v_choice_versions,v_choice_version_text::integer);
    end loop;
    v_selected_option_text := v_answer->>'selected_option_id';
    if v_selected_option_text is null or v_selected_option_text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Lựa chọn đã chọn không hợp lệ.','retryable',false);
    end if;
    v_selected_option_id := v_selected_option_text::uuid;
    if not (v_selected_option_id=any(v_choice_ids)) then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Lựa chọn đã chọn không hợp lệ.','retryable',false);
    end if;
    v_target_choice_index := array_position(v_choice_ids,v_item_id);
    if v_target_choice_index is null or v_choice_versions[v_target_choice_index]<>v_content_version then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Phiên bản câu hỏi không khớp lựa chọn.','retryable',false);
    end if;
    perform 1 from public.grammar where id=v_item_id and jlpt_level=v_level and content_version=v_content_version and is_active for share;
    if not found then
      return jsonb_build_object('code','NOT_FOUND','message_vi','Mẫu câu không còn khả dụng.','retryable',false);
    end if;
    perform 1 from public.grammar g
      where g.id=any(v_choice_ids) and g.jlpt_level=v_level and g.is_active
        and g.content_version=v_choice_versions[array_position(v_choice_ids,g.id)]
      for share;
    select count(distinct g.id),count(distinct g.pattern),count(distinct g.meaning_vi)
      into v_valid_choice_count,v_distinct_pattern_count,v_distinct_meaning_count
      from public.grammar g
      where g.id=any(v_choice_ids) and g.jlpt_level=v_level and g.is_active
        and g.content_version=v_choice_versions[array_position(v_choice_ids,g.id)]
        and g.pattern=btrim(g.pattern) and g.meaning_vi=btrim(g.meaning_vi)
        and g.pattern<>'' and g.meaning_vi<>'';
    if v_valid_choice_count<>4 or v_distinct_pattern_count<>4 or v_distinct_meaning_count<>4 then
      return jsonb_build_object('code','VALIDATION_FAILURE','message_vi','Các mẫu câu không khớp nội dung đang phát hành.','retryable',false);
    end if;
    if v_selected_option_id=v_item_id then v_correct_count:=v_correct_count+1; end if;
    v_answer_results := v_answer_results || jsonb_build_array(jsonb_build_object(
      'item_id',v_item_id::text,'content_version',v_content_version,
      'choice_ids',to_jsonb(v_choice_ids),'choice_versions',to_jsonb(v_choice_versions),
      'selected_option_id',v_selected_option_id::text,'correct_option_id',v_item_id::text,
      'is_correct',v_selected_option_id=v_item_id));
  end loop;
  v_response := jsonb_build_object('format_version','nd-grammar-quiz-attempt-result-1',
    'event_id',v_event_id::text,'level',v_level_text,'completed_at',v_completed_text,
    'answer_count',v_answer_count,'correct_count',v_correct_count);
  insert into public.grammar_quiz_attempt_events(user_id,client_event_id,jlpt_level,completed_at,
    answer_count,correct_count,request_json,answer_results_json,response_json)
  values(v_user_id,v_event_id,v_level,v_completed_at,v_answer_count,v_correct_count,p_request,v_answer_results,v_response)
  on conflict(user_id,client_event_id) do nothing;
  if not found then
    select request_json,response_json into v_existing_request,v_existing_response
      from public.grammar_quiz_attempt_events where user_id=v_user_id and client_event_id=v_event_id;
    if not found then return jsonb_build_object('code','INTERNAL_ERROR','message_vi','Không thể lưu kết quả kiểm tra ngữ pháp.','retryable',false); end if;
    if v_existing_request is distinct from p_request then
      return jsonb_build_object('code','SYNC_CONFLICT','message_vi','Lượt kiểm tra ngữ pháp đã được gửi với dữ liệu khác.','retryable',false);
    end if;
    return v_existing_response;
  end if;
  return v_response;
exception when others then
  return jsonb_build_object('code','INTERNAL_ERROR','message_vi','Không thể lưu kết quả kiểm tra ngữ pháp.','retryable',false);
end;
$$;
revoke all on function public.submit_grammar_quiz_attempt(jsonb) from public,anon,authenticated,service_role;
grant execute on function public.submit_grammar_quiz_attempt(jsonb) to authenticated;
commit;
