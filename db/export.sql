-- Export one CSV per award for data cleaning and modeling (run from the repo folder)
\copy (SELECT * FROM mvp_population ORDER BY season, vote_share DESC) TO 'data/processed/mvp_data.csv' WITH (FORMAT csv, HEADER true)
\copy (SELECT * FROM dpoy_population ORDER BY season, vote_share DESC) TO 'data/processed/dpoy_data.csv' WITH (FORMAT csv, HEADER true)