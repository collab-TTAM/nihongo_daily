-- Additive, owner-derived vocabulary quiz attempt ingress.
-- This stores immutable quiz receipts only; it never updates SRS/mastery/plan state.
begin;

create table public.vocabulary_quiz_attempt_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  client_event_id uuid not null,
  jlpt_level public.jlpt_level not null check (jlpt_level in ('N5', 'N4')),
  completed_at timestamptz not null check (isfinite(completed_at)),
  answer_count integer not null check (answer_count between 1 and 10),
  correct_count integer not null check (correct_count between 0 and answer_count),
  request_json jsonb not null check (jsonb_typeof(request_json) = 'object'),
  answer_results_json jsonb not null
    check (jsonb_typeof(answer_results_json) = 'array'
      and jsonb_array_length(answer_results_json) between 1 and 10
      and jsonb_array_length(answer_results_json) = answer_count),
  response_json jsonb not null check (jsonb_typeof(response_json) = 'object'),
  created_at timestamptz not null default statement_timestamp() check (isfinite(created_at)),
  unique (user_id, client_event_id)
);

create index vocabulary_quiz_attempt_events_owner_level_time
  on public.vocabulary_quiz_attempt_events
  (user_id, jlpt_level, completed_at, client_event_id);

alter table public.vocabulary_quiz_attempt_events enable row level security;
revoke all on table public.vocabulary_quiz_attempt_events
  from public, anon, authenticated, service_role;
-- Only the SECURITY DEFINER RPC owner can write validated quiz events.
-- service_role receives no direct table access; this ledger has no service-role bypass path.
grant select (client_event_id, jlpt_level, completed_at, answer_count, correct_count, created_at)
  on table public.vocabulary_quiz_attempt_events to authenticated;

create policy vocabulary_quiz_attempt_events_read
  on public.vocabulary_quiz_attempt_events
  for select to authenticated
  using ((select auth.uid()) = user_id);

create trigger vocabulary_quiz_attempt_events_append_only
  before update or delete on public.vocabulary_quiz_attempt_events
  for each row execute function private.reject_event_mutation();

create function public.submit_vocabulary_quiz_attempt(p_request jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_event_id uuid;
  v_event_id_text text;
  v_level_text text;
  v_level public.jlpt_level;
  v_completed_text text;
  v_completed_at timestamptz;
  v_existing_request jsonb;
  v_existing_response jsonb;
  v_answer jsonb;
  v_choice_json jsonb;
  v_item_id uuid;
  v_content_version integer;
  v_correct_reading text;
  v_expression text;
  v_selected_option_id text;
  v_choice_ids text[];
  v_choice text;
  v_valid_choice_count integer;
  v_seen_items uuid[] := array[]::uuid[];
  v_answer_count integer;
  v_correct_count integer := 0;
  v_answer_results jsonb := '[]'::jsonb;
  v_response jsonb;
begin
  v_user_id := auth.uid();
  if v_user_id is null
    or not exists (select 1 from public.profiles where id = v_user_id) then
    return jsonb_build_object(
      'code', 'UNAUTHORIZED',
      'message_vi', 'Phiên đăng nhập không hợp lệ.',
      'retryable', false
    );
  end if;

  if p_request is null
    or jsonb_typeof(p_request) is distinct from 'object'
    or jsonb_typeof(p_request->'event_id') is distinct from 'string' then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Dữ liệu bài kiểm tra không hợp lệ.',
      'retryable', false
    );
  end if;

  v_event_id_text := p_request->>'event_id';
  if v_event_id_text !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Dữ liệu bài kiểm tra không hợp lệ.',
      'retryable', false
    );
  end if;
  v_event_id := v_event_id_text::uuid;

  -- Serialize one owner's event identity before replay or content validation.
  perform pg_advisory_xact_lock(
    hashtextextended(v_user_id::text || '/' || v_event_id::text, 0)
  );

  select request_json, response_json
    into v_existing_request, v_existing_response
  from public.vocabulary_quiz_attempt_events
  where user_id = v_user_id and client_event_id = v_event_id;

  if found then
    if v_existing_request is distinct from p_request then
      return jsonb_build_object(
        'code', 'SYNC_CONFLICT',
        'message_vi', 'Lượt kiểm tra đã được gửi với dữ liệu khác.',
        'retryable', false
      );
    end if;
    return v_existing_response;
  end if;

  if (select count(*) from pg_catalog.jsonb_object_keys(p_request)) <> 5
    or not (p_request ?& array['format_version', 'event_id', 'level', 'completed_at', 'answers'])
    or jsonb_typeof(p_request->'format_version') is distinct from 'string'
    or p_request->>'format_version' <> 'nd-quiz-attempt-1'
    or jsonb_typeof(p_request->'level') is distinct from 'string'
    or jsonb_typeof(p_request->'completed_at') is distinct from 'string'
    or jsonb_typeof(p_request->'answers') is distinct from 'array' then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Dữ liệu bài kiểm tra không hợp lệ.',
      'retryable', false
    );
  end if;

  v_level_text := p_request->>'level';
  if v_level_text not in ('N5', 'N4') then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Cấp độ bài kiểm tra không hợp lệ.',
      'retryable', false
    );
  end if;
  v_level := v_level_text::public.jlpt_level;

  v_completed_text := p_request->>'completed_at';
  if v_completed_text !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,6})?Z$' then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Thời điểm hoàn thành không hợp lệ.',
      'retryable', false
    );
  end if;
  begin
    v_completed_at := v_completed_text::timestamptz;
  exception when others then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Thời điểm hoàn thành không hợp lệ.',
      'retryable', false
    );
  end;
  if extract(year from v_completed_at at time zone 'UTC') not between 2000 and 2100
    or v_completed_at > statement_timestamp() + interval '5 minutes' then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Thời điểm hoàn thành không hợp lệ.',
      'retryable', false
    );
  end if;

  v_answer_count := jsonb_array_length(p_request->'answers');
  if v_answer_count < 1 or v_answer_count > 10 then
    return jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Số câu trả lời không hợp lệ.',
      'retryable', false
    );
  end if;

  for v_answer in
    select value from jsonb_array_elements(p_request->'answers') as answers(value)
  loop
    if jsonb_typeof(v_answer) is distinct from 'object'
      or (select count(*) from pg_catalog.jsonb_object_keys(v_answer)) <> 4
      or not (v_answer ?& array['item_id', 'content_version', 'choice_ids', 'selected_option_id'])
      or jsonb_typeof(v_answer->'item_id') is distinct from 'string'
      or jsonb_typeof(v_answer->'content_version') is distinct from 'number'
      or jsonb_typeof(v_answer->'choice_ids') is distinct from 'array'
      or jsonb_typeof(v_answer->'selected_option_id') is distinct from 'string' then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Câu trả lời không hợp lệ.',
        'retryable', false
      );
    end if;

    if (v_answer->>'item_id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      or (v_answer->>'content_version') !~ '^[1-9][0-9]{0,8}$' then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Định danh câu trả lời không hợp lệ.',
        'retryable', false
      );
    end if;
    v_item_id := (v_answer->>'item_id')::uuid;
    v_content_version := (v_answer->>'content_version')::integer;
    if v_item_id = any(v_seen_items) then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Câu hỏi bị lặp trong lượt kiểm tra.',
        'retryable', false
      );
    end if;
    v_seen_items := array_append(v_seen_items, v_item_id);

    if jsonb_array_length(v_answer->'choice_ids') <> 4 then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Mỗi câu hỏi cần bốn lựa chọn khác nhau.',
        'retryable', false
      );
    end if;
    v_choice_ids := array[]::text[];
    for v_choice_json in
      select value from jsonb_array_elements(v_answer->'choice_ids') as choices(value)
    loop
      if jsonb_typeof(v_choice_json) is distinct from 'string' then
        return jsonb_build_object(
          'code', 'VALIDATION_FAILURE',
          'message_vi', 'Lựa chọn không hợp lệ.',
          'retryable', false
        );
      end if;
      v_choice := v_choice_json #>> '{}';
      if v_choice is null
        or v_choice = ''
        or v_choice <> btrim(v_choice)
        or char_length(v_choice) > 200
        or array_position(v_choice_ids, v_choice) is not null then
        return jsonb_build_object(
          'code', 'VALIDATION_FAILURE',
          'message_vi', 'Lựa chọn không hợp lệ.',
          'retryable', false
        );
      end if;
      v_choice_ids := array_append(v_choice_ids, v_choice);
    end loop;

    v_selected_option_id := v_answer->>'selected_option_id';
    if v_selected_option_id = ''
      or v_selected_option_id <> btrim(v_selected_option_id)
      or char_length(v_selected_option_id) > 200
      or not (v_selected_option_id = any(v_choice_ids)) then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Lựa chọn đã chọn không hợp lệ.',
        'retryable', false
      );
    end if;

    select reading, expression
      into v_correct_reading, v_expression
    from public.vocabulary
    where id = v_item_id
      and jlpt_level = v_level
      and content_version = v_content_version
      and is_active
    for share;

    if not found then
      return jsonb_build_object(
        'code', 'NOT_FOUND',
        'message_vi', 'Nội dung câu hỏi không còn khả dụng.',
        'retryable', false
      );
    end if;
    if v_expression !~ '[一-鿿々]'
      or v_correct_reading is null
      or v_correct_reading <> btrim(v_correct_reading) then
      return jsonb_build_object(
        'code', 'NOT_FOUND',
        'message_vi', 'Nội dung câu hỏi không còn phù hợp.',
        'retryable', false
      );
    end if;

    select count(distinct reading)
      into v_valid_choice_count
    from public.vocabulary
    where jlpt_level = v_level
      and is_active
      and expression ~ '[一-鿿々]'
      and reading = any(v_choice_ids);

    if v_valid_choice_count <> 4
      or not (v_correct_reading = any(v_choice_ids)) then
      return jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Các lựa chọn không khớp nội dung đang phát hành.',
        'retryable', false
      );
    end if;

    if v_selected_option_id = v_correct_reading then
      v_correct_count := v_correct_count + 1;
    end if;
    v_answer_results := v_answer_results || jsonb_build_array(
      jsonb_build_object(
        'item_id', v_item_id::text,
        'content_version', v_content_version,
        'choice_ids', to_jsonb(v_choice_ids),
        'selected_option_id', v_selected_option_id,
        'correct_option_id', v_correct_reading,
        'is_correct', v_selected_option_id = v_correct_reading
      )
    );
  end loop;

  v_response := jsonb_build_object(
    'format_version', 'nd-quiz-attempt-result-1',
    'event_id', v_event_id::text,
    'level', v_level_text,
    'completed_at', v_completed_text,
    'answer_count', v_answer_count,
    'correct_count', v_correct_count
  );

  insert into public.vocabulary_quiz_attempt_events (
    user_id, client_event_id, jlpt_level, completed_at,
    answer_count, correct_count, request_json, answer_results_json, response_json
  ) values (
    v_user_id, v_event_id, v_level, v_completed_at,
    v_answer_count, v_correct_count, p_request, v_answer_results, v_response
  )
  on conflict (user_id, client_event_id) do nothing;

  if not found then
    select request_json, response_json
      into v_existing_request, v_existing_response
    from public.vocabulary_quiz_attempt_events
    where user_id = v_user_id and client_event_id = v_event_id;
    if not found then
      return jsonb_build_object(
        'code', 'INTERNAL_ERROR',
        'message_vi', 'Không thể lưu kết quả kiểm tra.',
        'retryable', false
      );
    end if;
    if v_existing_request is distinct from p_request then
      return jsonb_build_object(
        'code', 'SYNC_CONFLICT',
        'message_vi', 'Lượt kiểm tra đã được gửi với dữ liệu khác.',
        'retryable', false
      );
    end if;
    return v_existing_response;
  end if;

  return v_response;
exception when others then
  return jsonb_build_object(
    'code', 'INTERNAL_ERROR',
    'message_vi', 'Không thể lưu kết quả kiểm tra.',
    'retryable', false
  );
end;
$$;

revoke all on function public.submit_vocabulary_quiz_attempt(jsonb)
  from public, anon, authenticated, service_role;
grant execute on function public.submit_vocabulary_quiz_attempt(jsonb) to authenticated;

commit;
