-- PostgreSQL version: identical to the SQLite version.

-- Standout query: helpful-vote ratio per game, ranked overall and within rating category.
--
-- Question: Which games receive the most helpful votes per sampled review,
-- and how does each game rank within its rating category?
--
-- Structure (3 CTE layers, 2 window functions):
--   1. Join Games to Recommendations; aggregate per game (helpful_count, sampled_reviews).
--   2. Compute helpful_ratio for games with at least 50 sampled reviews.
--   3. rank() overall by helpful_ratio, and rank() partitioned by rating category.
--
-- Notes:
--   * sampled_reviews = COUNT(*) over the 2 percent review sample. Games.user_reviews is the
--     full Steam count and is not comparable to helpful votes summed over the sample.
--   * Threshold of 50: lower thresholds give unstable rankings (top-20 overlap of
--     4, 12 and 2 across the 10/30/50 comparisons).
--   * Result: 2,087 games qualify; 17 of the top 50 are rated Mixed (34 percent), vs 8.9 percent of
--     all qualifying games (8.3 percent of the 2,037 outside the top 50).
--   * Caveat: one Call of Duty: Modern Warfare Remastered (2017) review holds 91 percent of that
--     game's helpful votes (9,589 of 10,557), which puts it at rank 1.
--   * Caveat: all counts come from a 2 percent sample; rankings may shift with a different sample.


with table1 as (select g.*,sum(r.helpful) as helpful_count,count(*) as sampled_reviews from Recommendations r join Games g 
on r.app_id = g.app_id group by g.app_id), table2 as (select *, (helpful_count*1.0)/(sampled_reviews*1.0) as helpful_ratio from table1 where 
sampled_reviews>=50), table3 as (select *, rank() over(order by helpful_ratio desc) as helpful_ratio_rank, rank() over(partition by 
rating order by helpful_ratio desc) as rank_in_tier from table2) select app_id,
title, rating, user_reviews, helpful_count, sampled_reviews, helpful_ratio, helpful_ratio_rank, rank_in_tier 
from table3 order by helpful_ratio_rank limit 50;
