-- PostgreSQL version: avg(is_recommended) becomes avg(is_recommended::int); Postgres cannot average a boolean.

-- Recommendation rate (percentage of reviews marked recommended) for reviews with over 200 hours played vs 200 hours or fewer.

select case when hours > 200 then 'yes' else 'no' end as played_over_200,
       count(*) as num_reviews,
       round(100.0 * avg(is_recommended::int), 1) as recommendation_rate_pct
from recommendations
group by played_over_200;