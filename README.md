# Steam Game Recommendations: SQL + Python Pipeline

SQL analysis of a 2% sample of Steam game reviews. A Python script builds the database, SQL queries answer business questions, Python pulls results into DataFrames and charts, and a Tableau dashboard summarizes the findings. The queries were also ported and verified on PostgreSQL via Supabase.

**Interactive dashboard:** [Tableau Public](https://public.tableau.com/app/profile/subhanjan.dutta/viz/SteamGameRecommendationsHelpfulReviewsDashboard/Dashboard1)

![Dashboard](images/tableau_dashboard.png)

## Data
- Source: Kaggle, [Game Recommendations on Steam](https://www.kaggle.com/datasets/antonkozyriev/game-recommendations-on-steam).
- Sample loaded: 823,096 reviews, 731,788 users, 50,872 games.
- `recommendations.csv` is sampled at 2% in chunks (`random_state=0`, reproducible). Users are filtered to those who wrote a sampled review, so every foreign key resolves. `games.csv` is loaded in full.
- Because of the sampling, counts and ratios describe the sample, not all of Steam.
- `hours` is capped at `1000` in the source data.

## Schema
```
Users                        Recommendations                    Games
-----                        ---------------                    -----
user_id (PK)<----+           review_id (PK)             +------>app_id (PK)
products         +-----------user_id (FK)               |       title
reviews                      app_id (FK) ---------------+       date_release
                             helpful, funny                     win, mac, linux
                             date                               rating, positive_ratio
                             is_recommended                     user_reviews
                             hours                              price_final, price_original
                                                                discount, steam_deck
```

## Setup
1. Clone the repo and run `pip install -r requirements.txt`.
2. Download the dataset from Kaggle and extract it into `data/` (`games.csv`, `users.csv`, `recommendations.csv`).
3. Run `python load_data.py`. It builds `steam.db` (about 49 MB).
4. Run queries from `queries/sqlite/`, or `python analysis.py` for the chart. The PostgreSQL queries versions are in `queries/postgres/`
5. Optional PostgreSQL: copy `.env.example` to `.env` and fill in your connection string, then run `python load_postgres.py`.

## Project Structure

```
load_data.py             builds steam.db from the Kaggle CSVs
analysis.py              SQL -> DataFrame -> chart
load_postgres.py         loads the same sample into Supabase PostgreSQL
schema_postgres.sql      PostgreSQL schema
run_postgres_queries.py  runs the ported queries
compare_engines.py       checks SQLite and PostgreSQL results match
export_csvs.py           CSV exports for Tableau
DataLoading.ipynb        sampling and schema walkthrough
Queries.ipynb            query exploration and validation
queries/sqlite/          SQL queries (SQLite)
queries/postgres/        ported queries (PostgreSQL)
images/                  charts and dashboard screenshot
tableau/                 CSV exports used by the dashboard
```

## Key queries

### 1. Most active users
**File :** [`queries/sqlite/top_active_users.sql`](queries/sqlite/top_active_users.sql)

**Business question :** Who are the 30 most active users who wrote the most reviews, what products have they purchased, and what games have they reviewed?

**Techniques Used :** CTE, Column Aliasing, Join, Order By

**Result :** The 30 most active reviewers wrote 1,350 sampled reviews. 73% are for games rated Mostly Positive or better, 22% for Mixed games, and 4% for games rated Mostly Negative or worse.

<details>
<summary>Show SQL</summary>

```sql
with top_active_users as 
(select user_id, products from users order by reviews desc,user_id limit 30) 
select t.user_id,t.products as 'Products Bought', r.app_id,r.hours,g.title,
g.rating,g.positive_ratio from top_active_users t join recommendations r 
on t.user_id=r.user_id join games g on r.app_id = g.app_id order by t.user_id, r.hours desc, r.review_id;
```

</details>

### 2. Playtime distribution
**File :** [`queries/sqlite/playtime_distribution.sql`](queries/sqlite/playtime_distribution.sql)

**Business question :** Are reviews written after more than 200 hours of playtime more likely to recommend the game?

**Techniques Used :** CASE, Aggregate Columns with Group By

**Result :** Slightly. 88.4% of reviews with over 200 hours are recommendations, vs 85.3% for reviews with 200 hours or fewer (121,507 vs 701,589 reviews), a gap of about 3 points.

<details>
<summary>Show SQL</summary>

```sql
select case when hours > 200 then 'yes' else 'no' end as played_over_200,
       count(*) as num_reviews,
       round(100.0 * avg(is_recommended), 1) as recommendation_rate_pct
from recommendations
group by played_over_200;
```

</details>

### 3. Top Games and Cross Platform Score
**File :** [`queries/sqlite/top_games_cross_platform.sql`](queries/sqlite/top_games_cross_platform.sql)

**Business question :** How Cross-Platform friendly are the top 50 most reviewed games?

**Techniques Used :** Computing Score, Order By, Limit to 50 records.

**Result :** Of the 50 most-reviewed games, 15 (30%) run on all three platforms (Windows, Mac and Linux), 12 (24%) on two, and 23 (46%) on one. The average score is 1.84 out of 3.

<details>
<summary>Show SQL</summary>

```sql
select app_id,title,rating,user_reviews,win+mac+linux as cross_platform_score
from games order by user_reviews desc
limit 50;
```

</details>

### 4. Top Users per Game
**File :** [`queries/sqlite/top_users_per_game_by_hours.sql`](queries/sqlite/top_users_per_game_by_hours.sql)

**Business question :** Who are the top 3 reviewers (based on hours) for the 100 most reviewed games?

**Techniques Used :** CTE, Window Functions, Joins

**Result :** Returns 291 rows: the 3 highest-playtime reviewers for each of the 100 most-reviewed games, ranked within each game. Hours are capped at 1,000 in the dataset.

<details>
<summary>Show SQL</summary>

```sql
with table1 as (select * from games order by user_reviews desc, app_id limit 100),
table2 as (select r.app_id,r.user_id,r.hours,t1.title,t1.user_reviews,
row_number() over(partition by r.app_id order by r.hours desc, r.review_id) as user_rank from Recommendations r join table1 t1 on r.app_id = t1.app_id)
select * from table2 where user_rank<=3;
```

</details>

### 5. Highest Helpful Ratios among Games
**File :** [`queries/sqlite/helpful_ratio_by_game.sql`](queries/sqlite/helpful_ratio_by_game.sql)

**Business question :** Which games earn the most helpful votes per review, ranked overall and within rating tier? 

**Techniques Used :** 3 CTEs, 2 window functions, Aggregate, Group By, Order By

**Result :** Mixed games are 34% of the top 50 vs 8.3% of the rest.

**Notes :** Games need at least 50 sampled reviews (2,087 qualify). The top-ranked game, Call of Duty: Modern Warfare Remastered (2017), gets 91% of its helpful votes from a single review, so extreme ratios deserve caution.

<details>
<summary>Show SQL</summary>

```sql
with table1 as (select g.*,sum(r.helpful) as helpful_count,count(*) as sampled_reviews from Recommendations r join Games g 
on r.app_id = g.app_id group by g.app_id), table2 as (select *, (helpful_count*1.0)/(sampled_reviews*1.0) as helpful_ratio from table1 where 
sampled_reviews>=50), table3 as (select *, rank() over(order by helpful_ratio desc) as helpful_ratio_rank, rank() over(partition by 
rating order by helpful_ratio desc) as rank_in_tier from table2) select app_id,
title, rating, user_reviews, helpful_count, sampled_reviews, helpful_ratio, helpful_ratio_rank, rank_in_tier 
from table3 order by helpful_ratio_rank limit 50;
```

</details>

## Python → SQL bridge
```python
import sqlite3
import pandas as pd
from contextlib import closing

query = open("queries/sqlite/most_helpful_games.sql", encoding="utf-8").read()

with closing(sqlite3.connect("steam.db")) as connection:
    results = pd.read_sql_query(query, connection)

results = results.sort_values("helpful_count", ascending=False).reset_index(drop=True)
```

![Most helpful games](images/most_helpful_votes_in_games.png)

## PostgreSQL port
All queries run on Supabase PostgreSQL and return the same results as SQLite (checked with `compare_engines.py`). Differences:
| Issue | SQLite | PostgreSQL |
| --- | --- | --- |
| Driver URL | n/a | `postgresql+psycopg2://` (SQLAlchemy 2.1) |
| Literal `%` in query text | fine | breaks psycopg2, so wrap queries in `text()` |
| Float type | `DOUBLE` | `DOUBLE PRECISION` |
| Booleans in math | treated as 0/1 | `::int` cast for `avg()` and `+` |
| Year from date | `strftime('%Y',date)` | `extract(year from date)` |
| Strings and aliases | double-quoted strings accepted | single quotes for strings, double quotes for aliases |
| `VARCHAR(n)` | length not enforced | enforced |
| Ties with `LIMIT`/`ROW_NUMBER` | arbitrary order | different tied rows, so added unique tiebreakers(`review_id`,`user_id`) |


## Tools
Python (pandas, matplotlib, SQLAlchemy, psycopg2), SQLite, PostgreSQL (Supabase), Tableau Public, Jupyter, Git.