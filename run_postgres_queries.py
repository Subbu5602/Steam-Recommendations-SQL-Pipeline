import glob
import os

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
engine = create_engine(os.environ["DATABASE_URL"])

for path in sorted(glob.glob("queries/postgres/*.sql")):
    query = open(path, encoding="utf-8").read()
    try:
        df = pd.read_sql_query(text(query), engine)
        print(f"OK {path}: {df.shape}")
    except Exception as e:
        root = e.__cause__ or e
        root = getattr(root, "orig", root)
        print(f"FAIL {path}: {str(root).splitlines()[0]}") 

