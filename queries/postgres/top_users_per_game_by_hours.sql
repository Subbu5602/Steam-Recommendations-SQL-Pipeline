-- PostgreSQL version: identical to the SQLite version.

-- Top 3 reviewers by hours played for each of the 100 most-reviewed games.
-- ROW_NUMBER() partitioned by game; ties are broken by review_id for reproducible results.
-- Hours are capped at 1,000 in the source data, so ties near the cap are common.
-- Returns 291 rows: a few games have fewer than 3 sampled reviews.

with table1 as (select * from games order by user_reviews desc, app_id limit 100),
table2 as (select r.app_id,r.user_id,r.hours,t1.title,t1.user_reviews,
row_number() over(partition by r.app_id order by r.hours desc, r.review_id) as user_rank from Recommendations r join table1 t1 on r.app_id = t1.app_id)
select * from table2 where user_rank<=3;