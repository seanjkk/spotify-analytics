with ordered as (
    select
        session_id,
        artist_name,
        lead(artist_name) over (partition by session_id order by started_at, stream_id) as next_artist
    from {{ ref('int_streams_sessionized') }}
    where not is_short_play
)

select
    artist_name  as a,
    next_artist  as b,
    count(*)     as times_together
from ordered
where next_artist is not null and artist_name <> next_artist
group by 1, 2
having count(*) >= 3