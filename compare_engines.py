import glob
import os
import sqlite3
from contextlib import closing

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
pg = create_engine(os.environ["DATABASE_URL"])

def normalize(df):
    df = df.copy()
    for col in df.columns:
        if df[col].dtype == object:
            try:
                df[col] = pd.to_numeric(df[col])
            except (ValueError, TypeError):
                pass    
    return df.sort_values(list(df.columns)).reset_index(drop=True)  


with closing(sqlite3.connect("steam.db")) as lite:
    for pg_path in sorted(glob.glob("queries/postgres/*.sql")):
        name = os.path.basename(pg_path)
        lite_df = pd.read_sql_query(open(f"queries/sqlite/{name}", encoding="utf-8").read(), lite)
        pg_df = pd.read_sql_query(text(open(pg_path, encoding="utf-8").read()), pg)
        if lite_df.shape != pg_df.shape:
            print(f"DIFF shape {name}: sqlite {lite_df.shape} vs postgres {pg_df.shape}")
            continue
        pg_df.columns = lite_df.columns
        try:
            pd.testing.assert_frame_equal(
                normalize(lite_df), normalize(pg_df), 
                check_dtype=False, check_exact=True, rtol=1e-6,
            )
            print(f"MATCH     {name}")
        except AssertionError as e:
            print(f"DIFF values {name}: {str(e).splitlines()[0]}")
