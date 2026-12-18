select round(quantile_cont(minutes_listened, 0.5), 1) as median_minutes,
       round(quantile_cont(minutes_listened, 0.9), 1) as p90_minutes,
       count(*) as sessions
from {{ ref('fct_sessions') }}