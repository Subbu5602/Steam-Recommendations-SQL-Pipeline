-- PostgreSQL version: identical to the SQLite version.

-- this query ranks games by their rating category and selects the top 5 games within each rating category based on positive ratio and user reviews.

with table1 as (select title,rating,dense_rank() over(partition by rating order by positive_ratio desc, user_reviews desc) 
                    as game_rank from Games)
                    select * from table1 where game_rank<=5;