import os
from dotenv import load_dotenv
from sqlalchemy import create_engine,text

load_dotenv()
engine = create_engine(os.environ["DATABASE_URL"])

with engine.begin() as connection:
    connection.execute(text(open("schema_postgres.sql", encoding="utf-8").read()))
    tables = connection.execute(text(
        "select table_name from information_schema.tables WHERE table_schema='public' order by 1")).scalars().all()

    print(tables)

    