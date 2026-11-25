import os
from dotenv import load_dotenv
from sqlalchemy import create_engine,text

from load_data import load_recommendations, load_users, load_games

load_dotenv()
engine = create_engine(os.environ["DATABASE_URL"])

def build_postgres():
    #Reusing the same random state logic used in load_data.py
    print("Sampling CSVs")
    recommendations_df, unique_ids = load_recommendations()
    users_df = load_users(unique_ids)
    games_df = load_games()

    with engine.begin() as connection:
        connection.execute(text(open("schema_postgres.sql", encoding="utf-8").read()))

    for name,df in [("users",users_df),("games",games_df),("recommendations",recommendations_df)]:
        print(f"Loading {name} ({len(df)} rows)...")
        df.to_sql(name,engine,if_exists="append",index=False,method="multi",chunksize=5000)

    with engine.connect() as connection:
        for table in ["users", "games", "recommendations"]:
            print(table, connection.execute(text(f"select count(*) from {table}")).scalar())



if __name__ == "__main__":
    build_postgres()

