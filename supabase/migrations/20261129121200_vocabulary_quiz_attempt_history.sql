-- Read-only, owner-derived and keyset-paginated vocabulary quiz history.
-- Exposes only the server-validated answer-result projection; no writes or SRS credit.
begin;

create function public.get_vocabulary_quiz_attempt_history(
  p_level text,
  p_before_completed_at timestamptz default null,
  p_before_event_id uuid default null,
  p_limit integer default 50
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_items jsonb;
  v_has_more boolean;
  v_next_cursor jsonb;
begin
  v_user_id := auth.uid();
  if v_user_id is null
    or not exists (select 1 from public.profiles p where p.id = v_user_id) then
    return pg_catalog.jsonb_build_object(
      'code', 'UNAUTHORIZED',
      'message_vi', 'Phiên đăng nhập không hợp lệ.',
      'retryable', false
    );
  end if;

  if p_level is null
    or p_level not in ('N5', 'N4')
    or p_limit is null
    or p_limit < 1
    or p_limit > 100
    or ((p_before_completed_at is null) <> (p_before_event_id is null)) then
    return pg_catalog.jsonb_build_object(
      'code', 'VALIDATION_FAILURE',
      'message_vi', 'Tham số lịch sử kiểm tra không hợp lệ.',
      'retryable', false
    );
  end if;

  if p_before_completed_at is not null then
    if not pg_catalog.isfinite(p_before_completed_at)
      or extract(year from p_before_completed_at at time zone 'UTC') not between 2000 and 2100
      or not exists (
        select 1
        from public.vocabulary_quiz_attempt_events e
        where e.user_id = v_user_id
          and e.jlpt_level::text = p_level
          and e.completed_at = p_before_completed_at
          and e.client_event_id = p_before_event_id
      ) then
      return pg_catalog.jsonb_build_object(
        'code', 'VALIDATION_FAILURE',
        'message_vi', 'Con trỏ lịch sử không hợp lệ.',
        'retryable', false
      );
    end if;
  end if;

  with candidates as materialized (
    select
      e.client_event_id,
      e.jlpt_level,
      e.completed_at,
      e.answer_count,
      e.correct_count,
      e.answer_results_json
    from public.vocabulary_quiz_attempt_events e
    where e.user_id = v_user_id
      and e.jlpt_level::text = p_level
      and (
        p_before_completed_at is null
        or (e.completed_at, e.client_event_id) <
           (p_before_completed_at, p_before_event_id)
      )
    order by e.completed_at desc, e.client_event_id desc
    limit (p_limit + 1)
  ),
  page_rows as materialized (
    select *
    from candidates
    order by completed_at desc, client_event_id desc
    limit p_limit
  ),
  page_meta as (
    select pg_catalog.count(*) > p_limit as has_more
    from candidates
  ),
  last_row as (
    select completed_at, client_event_id
    from page_rows
    order by completed_at asc, client_event_id asc
    limit 1
  )
  select
    (
      select coalesce(
        pg_catalog.jsonb_agg(
          pg_catalog.jsonb_build_object(
            'event_id', page.client_event_id::text,
            'level', page.jlpt_level::text,
            'completed_at',
              pg_catalog.to_char(
                page.completed_at at time zone 'UTC',
                'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'
              ),
            'answer_count', page.answer_count,
            'correct_count', page.correct_count,
            'answer_results', page.answer_results_json
          )
          order by page.completed_at desc, page.client_event_id desc
        ),
        '[]'::jsonb
      )
      from page_rows page
    ),
    page_meta.has_more,
    case
      when page_meta.has_more then (
        select pg_catalog.jsonb_build_object(
          'completed_at',
            pg_catalog.to_char(
              last_row.completed_at at time zone 'UTC',
              'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'
            ),
          'event_id', last_row.client_event_id::text
        )
        from last_row
      )
      else null::jsonb
    end
  into v_items, v_has_more, v_next_cursor
  from page_meta;

  return pg_catalog.jsonb_build_object(
    'format_version', 'nd-quiz-attempt-history-1',
    'level', p_level,
    'items', v_items,
    'has_more', v_has_more,
    'next_cursor', v_next_cursor
  );
exception when others then
  return pg_catalog.jsonb_build_object(
    'code', 'INTERNAL_ERROR',
    'message_vi', 'Không thể tải lịch sử kiểm tra.',
    'retryable', false
  );
end;
$$;

revoke all on function public.get_vocabulary_quiz_attempt_history(text, timestamptz, uuid, integer)
  from public, anon, authenticated, service_role;
grant execute on function public.get_vocabulary_quiz_attempt_history(text, timestamptz, uuid, integer)
  to authenticated;

commit;
