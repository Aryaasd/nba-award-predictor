import pandas as pd
from sqlalchemy import create_engine

#connect to Postgre database and load model data

DATABASE_URL = "postgresql+psycopg2:///nba_awards"
engine = create_engine(DATABASE_URL)

#pulled from features view

def load_award_data(award):
    if award not in ("mvp", "dpoy"):
        raise ValueError("award must be 'mvp' or 'dpoy'")
    query = "SELECT * FROM " + award + "_features ORDER BY season, player_id"
    data = pd.read_sql(query, engine)
    data["x3p_percent"] = data["x3p_percent"].fillna(0)
    return data