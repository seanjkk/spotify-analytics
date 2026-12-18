select hour_of_day, platform,
       round(avg(case when is_short_play then 1.0 else 0.0 end), 3) as short_play_rate,
       count(*) as streams
from {{ ref('fct_marts') }}
group by 1, 2
having count(*) > 200
order by 1, 2