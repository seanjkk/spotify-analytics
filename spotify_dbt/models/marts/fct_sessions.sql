select
    session_id,
    min(started_at)                         as session_start,
    max(ended_at)                           as session_end,
    count(*)                                as tracks,
    count(distinct artist_name)             as distinct_artists,
    round(sum(ms_played) / 60000.0, 1)      as minutes_listened
from {{ ref('int_streams_sessionized') }}
group by 1