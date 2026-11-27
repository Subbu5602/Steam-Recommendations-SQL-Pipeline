-- PostgreSQL version: the alias "Products Bought" is double-quoted; single quotes denote strings in Postgres.

-- Top 30 users by total review count (Users.reviews, full Steam count), with their
-- purchased products and every sampled review they wrote (game, hours, rating).

with top_active_users as 
(select user_id, products from users order by reviews desc,user_id limit 30) 
select t.user_id,t.products as "Products Bought", r.app_id,r.hours,g.title,
g.rating,g.positive_ratio from top_active_users t join recommendations r 
on t.user_id=r.user_id join games g on r.app_id = g.app_id order by t.user_id, r.hours desc, r.review_id;