select date_trunc('month', first_played_at) as month, count(*) as new_artists
from {{ ref('dim_artists') }}
group by 1 order by 1