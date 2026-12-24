# Spotify Listening History Analytics

An analytics engineering project built on my own Spotify extended streaming history (about 293,000 music plays, 2014–2026, with regular listening from 2018). Raw JSON is loaded into DuckDB, transformed with dbt into tested and documented models, and explored in a Jupyter notebook.

> **Before publishing:** anything in `[brackets]` is something I could not confirm from the notebook output. Fill it in or delete it.

## Questions I wanted to answer

- Which artists and albums did I listen to most each year, and which albums did I keep coming back to year after year?
- When do I skip more?
- How do I discover new artists over time?
- Which artists do I start on purpose, and which does shuffle serve me?

## Stack

| Layer | Tool |
|---|---|
| Warehouse | DuckDB (single local file) |
| Loading | Python (`load_raw.py`) |
| Transformation, testing, docs | dbt Core with the `dbt-duckdb` adapter |
| Exploration and charts | Jupyter, pandas, matplotlib |
| Version control | Git and GitHub |

Everything runs locally at no cost.

## Data and privacy

The data is my own Spotify **extended streaming history**. The raw files and the database are not in this repo (see `.gitignore`). The loading script drops identifying columns (IP address, user agent, username) before any modeling, and the notebook only shows aggregated results.

To reproduce this with your own data, request your extended streaming history under Spotify's account privacy settings.

## Pipeline

```
data/raw/*.json
      |  load_raw.py
      v
raw_streams (DuckDB)
      |  dbt
      v
stg_streams  -->  int_streams_sessionized  -->  fct_marts            (one row per play)
                                            -->  fct_sessions         (one row per session)
                  stg_streams               -->  dim_artists          (one row per artist)
                  int_streams_sessionized   -->  mart_artist_pairs    (artist-to-artist transitions)
      |
      v
notebooks/spotify_analytics.ipynb
```

### Model layers

| Model | Layer | What it does |
|---|---|---|
| `stg_streams` | staging | Renames and types the raw columns, drops podcasts, creates a surrogate `stream_id`, removes duplicates, converts milliseconds to `hours_played`, flags short plays |
| `int_streams_sessionized` | intermediate | Computes each play's start time and assigns a `session_id` using a time-gap rule |
| `fct_marts` | mart | One row per play, with session id and time parts (hour, weekday, month) |
| `fct_sessions` | mart | One row per session: tracks, distinct artists, minutes listened |
| `dim_artists` | mart | One row per artist: first played date, streams, hours, short-play rate |
| `mart_artist_pairs` | mart | Artists played back to back within a session at least 3 times |

## Key modeling decisions

- **Skip definition.** A play under 30 seconds (`ms_played < 30000`) is a "short play". I defined this myself instead of using Spotify's `skipped` flag, which is inconsistently filled across exports.
- **Sessions.** A new session starts when the gap between the end of one play and the start of the next exceeds [30] minutes (`session_gap_minutes` variable in `dbt_project.yml`).
- **Start time.** Spotify's timestamp marks when a play *ended* (UTC), so a play's start is `ended_at - ms_played`.
- **Deduplication.** `stream_id` is a hash of timestamp, track and milliseconds played; duplicates are removed in staging and a `unique` test guards it.
- **Intent of a play.** `reason_start` values are grouped into "chosen on purpose" (`clickrow`, `playbtn`, `remote`), "skipped to / back to" (`fwdbtn`, `backbtn`), "auto-advance" (`trackdone`, split by whether shuffle was on), and "other" (`appload`, `trackerror`, `unknown` and similar).
- **Albums.** The export has no album track list, so an album counts as an album only if I played enough distinct tracks from it: at least 8 for the yearly top-albums chart and at least 5 for the streak analysis. This filters out singles and one-off plays.
- **Album streaks.** A year counts toward a streak only if I played the album for at least 1 hour that year. The longest run of consecutive qualifying years is the album's streak.
- **Time zone.** Timestamps are UTC, so hour-of-day charts are shifted from my local time.

## Testing and documentation

- `unique` and `not_null` tests on keys (`stream_id`, `session_id`, `artist_name`)
- A singular test that no play has negative playtime
- [Any other tests you added]
- Generated docs and lineage with `dbt docs generate`

![dbt lineage graph](docs/lineage.png)

## How to run

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install duckdb dbt-duckdb jupyterlab pandas matplotlib

# 1. Put Streaming_History_Audio_*.json files in data/raw/
python load_raw.py

# 2. Build, test and document the models
cd spotify_dbt
dbt build --profiles-dir .
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir .

# 3. Explore
cd ..
jupyter lab        # open notebooks/spotify_analytics.ipynb
```

The raw data is not included, so you need your own export to reproduce the results.

## Findings

All results come from `notebooks/spotify_analytics.ipynb`.

### Top artists and how my taste moved

- Over the whole history, my most-played artists are Travis Scott (about 249 hours), Drake (242) and offonoff (232), followed by Sik-K (166), Frank Ocean (159), Playboi Carti (150) and Cult Member (148).
- The number-one artist changes every year: offonoff (2018), Travis Scott (2019), Drake (2020), Frank Ocean (2021), BEVY MACO (2022), ADTurnUp (2023), Baltra (2024), Cult Member (2025) and Acopia (2026).
- No artist holds a top-5 spot for more than three years. Drake, Travis Scott, Sik-K, offonoff, Frank Ocean, Cult Member and Vegyn each reached three.
- By my reading of the artist names (not computed from a genre field), the yearly top 5 moves from mostly hip-hop and R&B artists in 2018–2022 to mostly electronic and ambient artists in 2023–2026, with Aphex Twin, Andy Stott and Mount Kimbie in the 2026 top 5.

### Albums I keep coming back to

- The top album each year (8+ distinct tracks played) includes *boy.* by offonoff in 2018 and 2022, *ASTROWORLD* by Travis Scott in 2019 and 2020, *Blonde* by Frank Ocean in 2021, *Send Return* by 6ME in 2023, *2017 Archives* by Cult Member in 2025 and *Blush Response* by Acopia in 2026.
- Four albums have a 9-year streak, played at least an hour in every year from 2018 to 2026: *boy.* (offonoff), *Blonde* (Frank Ocean), *Die Lit* (Playboi Carti) and *AT.LONG.LAST.A$AP* (A$AP Rocky). Because my listening is regular only from 2018, that is the longest streak possible.
- Six more albums have 8-year streaks, including *ASTROWORLD*, *Birds in the Trap Sing McKnight*, *DAMN.* and *Drip Harder*.
- Restricted to 2020 onward, six albums were played at least an hour in all seven years (2020–2026): *boy.*, *Blonde*, *Die Lit*, *Playboi Carti*, *The Life of Pi'erre 4* and *AT.LONG.LAST.A$AP*. Newer favorites such as *Faith in Strangers* (Andy Stott), *Selected Ambient Works Volume II* (Aphex Twin) and *There Is No Right Time* (Youandewan) reach 6 years from 2021.
- The heatmaps show these are not steady listens: *boy.* peaked at roughly 80 hours in 2018 and has been a low-volume revisit since, while most of the streak albums are played for a few hours a year.

### Skipping and discovery

- The share of plays under 30 seconds ranges from about 33% (early morning UTC, around 08:00) to about 43% (around 16:00 UTC), so I skip noticeably more in the afternoon and evening than overnight.
- Most months I first play 10 to 90 new artists, with a handful of months above 100 (for example early 2024). The spike of about 350 in early 2018 is an artifact: that is when my regular history begins, so nearly every artist counts as new.

### How plays start

- Of about 292,700 plays, 36.8% were chosen on purpose, 35.5% were shuffle auto-advance, 16.0% were me skipping forward or back to the track, 8.4% were auto-advance with shuffle off, and 3.2% were other.
- Shuffle was on for about 75% of all plays, so shuffle is my default way of listening.
- For nearly every artist in my top 30 by hours, shuffle auto-advance is the largest segment. Acopia stands out with a large "auto-advance (not shuffle)" segment, which is consistent with playing their albums in order.
- Among artists with at least 200 plays, the highest share started on purpose is Pradabagshawty (75.4%), 2hollis (73.0%), A. G. Cook (72.5%), Pz' (71.6%) and jeebanoff (67.8%). Everything in the top 30 is above 52%, well above my overall 36.8%. By my reading, many of these are smaller electronic artists that I search for by name, in contrast to the big artists I let shuffle serve me.
- Among high-volume artists, ADTurnUp stands out at 62.5% chosen on purpose over 2,400 plays (79 hours).

## Limitations

- This is one person's data, so none of it generalizes.
- A play under 30 seconds is my own definition of a skip, not a fact from Spotify.
- 2014, 2016 and 2017 contain only a handful of plays (under 0.1 hours each), so those panels in the per-year charts are not meaningful. The latest year and month are also partial.
- Timestamps are UTC unless converted, so hour-of-day patterns are offset from my local time.
- The 9-year album streaks cannot be longer than the span of regular data.
- Album filtering counts the distinct tracks I played, not the album's real track list, so a full album I only sampled can be excluded.
- "Chosen on purpose" means a click, play button or remote start; it does not capture a track I queued and then let play.

## Project structure

```
spotify-analytics/
├── data/                  # raw export (not committed)
├── notebooks/
│   └── spotify_analytics.ipynb
├── spotify_dbt/
│   ├── models/
│   │   ├── staging/
│   │   ├── intermediate/
│   │   └── marts/
│   ├── tests/
│   ├── analyses/
│   ├── dbt_project.yml
│   └── profiles.yml
├── load_raw.py
└── README.md
```

## Possible next steps

- Enrich artists with genre data (for example from Last.fm tags) to measure taste shifts directly instead of reading artist names.
- Convert timestamps to my local time zone in a staging column.
- Add a `start_type` column in `stg_streams` so the intent grouping lives in one place.
- Turn the artist, album and streak rankings into dbt models.
- Use `mart_artist_pairs` as the seed data for a recommendation project.
