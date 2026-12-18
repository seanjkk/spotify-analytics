with base as (
    select
        *,
        ended_at - to_milliseconds(ms_played) as started_at
    from {{ ref('stg_streams') }}
),

gaps as (
    select
        *,
        lag(ended_at) over (order by started_at, stream_id) as prev_ended_at
    from base
),

flagged as (
    select
        *,
        case
            when prev_ended_at is null then 1
            when started_at - prev_ended_at > interval '{{ var("session_gap_minutes") }} minutes' then 1
            else 0
        end as is_new_session
    from gaps
)

select
    *,
    sum(is_new_session) over (
        order by started_at, stream_id
        rows between unbounded preceding and current row
    ) as session_id
from flagged