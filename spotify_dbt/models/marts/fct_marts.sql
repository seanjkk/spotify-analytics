select
    stream_id, session_id, started_at, ended_at,
    artist_name, track_name, album_name, platform,
    ms_played, hours_played, is_short_play, is_shuffle, reason_start, reason_end,
    hour(ended_at)        as hour_of_day,   -- UTC; convert to your timezone before charting
    dayname(ended_at)     as day_of_week,
    date_trunc('month', ended_at) as month
from {{ ref('int_streams_sessionized') }}