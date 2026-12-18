with src as (
    select * from {{ source('spotify', 'raw_streams') }}
    where master_metadata_track_name is not null   -- music only, drops podcasts
),

renamed as (
    select
        md5(concat_ws('|', ts, spotify_track_uri, ms_played)) as stream_id,
        cast(ts as timestamp)                    as ended_at,   -- Spotify's ts is when the play ENDED, in UTC
        platform,
        ms_played,
        ms_played / 3600000.0                    as hours_played,
        master_metadata_track_name               as track_name,
        master_metadata_album_artist_name        as artist_name,
        master_metadata_album_album_name         as album_name,
        spotify_track_uri                        as track_uri,
        reason_start,
        reason_end,
        coalesce(shuffle, false)                 as is_shuffle,
        ms_played < 30000                        as is_short_play   -- under 30s, your own skip definition
    from src
)

select * from renamed
qualify row_number() over (partition by stream_id order by ended_at) = 1