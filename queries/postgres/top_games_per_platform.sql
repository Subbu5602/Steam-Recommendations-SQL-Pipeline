-- PostgreSQL version: identical to the SQLite version.

-- this query ranks games by their platform (Windows, Mac, Linux) and selects the top 5 games within each platform based on user reviews.

with table1 as (select user_reviews,title,win,mac,linux,app_id,row_number() over(partition by win,mac,linux order by user_reviews desc)as
reviews_rank from games)
select * from table1 where reviews_rank<=5;