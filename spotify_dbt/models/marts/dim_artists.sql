select
    artist_name,
    min(ended_at)                                  as first_played_at,
    count(*)                                       as streams,
    round(sum(hours_played), 1)                    as hours_played,
    round(avg(case when is_short_play then 1.0 else 0.0 end), 3) as short_play_rate
from {{ ref('stg_streams') }}
group by 1