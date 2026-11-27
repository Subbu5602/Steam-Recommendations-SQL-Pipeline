import os
from contextlib import closing

import matplotlib.pyplot as plt
import pandas as pd
import sqlite3


query = open("queries/sqlite/most_helpful_games.sql", encoding="utf-8").read()

with closing(sqlite3.connect("steam.db")) as connection:
    results = pd.read_sql_query(query, connection)

results = results.sort_values("helpful_count", ascending=False).reset_index(drop=True)

plt.figure(figsize=(10, 12))
plt.barh(results["title"],results["helpful_count"], color="skyblue")
plt.gca().invert_yaxis()  # Invert y-axis to have the highest values on top

plt.title("Top 40 games by Total Helpful Votes")
plt.suptitle("Counts are from a 2% review sample, not total Steam figures",y=1)
plt.xlabel("Total Helpful Votes")
plt.ylabel("Game Title")
plt.tight_layout()
os.makedirs("images", exist_ok=True)
plt.savefig("images/most_helpful_votes_in_games.png",bbox_inches='tight')
plt.show()

