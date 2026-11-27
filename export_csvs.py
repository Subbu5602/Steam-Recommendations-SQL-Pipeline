import os
import re
import sqlite3
from contextlib import closing

import pandas as pd

os.makedirs("tableau",exist_ok=True)

with closing(sqlite3.connect("steam.db")) as connection:
    standout_query = open("queries/sqlite/helpful_ratio_by_game.sql",encoding="utf-8").read()
    standout_query = re.sub(r"limit\s+50\s*;?\s*$",";",standout_query,flags=re.I)
    pd.read_sql_query(standout_query,connection).to_csv("tableau/helpful_ratio_all_games.csv",index=False)

    helpful_game_query = open("queries/sqlite/most_helpful_games.sql",encoding="utf-8").read()
    pd.read_sql_query(helpful_game_query,connection).to_csv("tableau/most_helpful_games.csv",index=False)

    